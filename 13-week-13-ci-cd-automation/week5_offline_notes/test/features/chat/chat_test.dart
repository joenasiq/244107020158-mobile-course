// Test untuk fitur Chat AI (Week 10 - AI Feature Integration).
//
// Test ini menguji:
// 1. ChatMessage model (const constructor + kesetaraan nilai)
// 2. ChatNotifier state management
// 3. Fallback saat permintaan AI gagal (retry tanpa menulis ulang
//    pesan pengguna)

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/ai/ai_service.dart';
import 'package:week5_offline_notes/ai/providers/ai_providers.dart';
import 'package:week5_offline_notes/features/chat/models/chat_message.dart';
import 'package:week5_offline_notes/features/chat/providers/chat_providers.dart';

/// Waktu tetap agar test deterministik.
final _t0 = DateTime(2026, 11, 29, 9, 41);

/// AiService palsu: tidak memanggil jaringan dan bisa dibuat gagal.
class _FakeAiService extends AiService {
  _FakeAiService({this.fail = false, this.unexpected = false});

  final bool fail;
  final bool unexpected;

  @override
  Future<String> ask(
    String prompt, {
    String? systemPrompt,
    double temperature = 0.7,
    int? maxTokens,
    String model = kDefaultAiModel,
  }) async {
    if (unexpected) throw StateError('boom');
    if (fail) throw const AiException('Kuota AI habis.');
    return 'Jawaban: $prompt';
  }
}

void main() {
  group('ChatMessage', () {
    test('ChatMessage user memiliki role user', () {
      final message = ChatMessage(
        role: MessageRole.user,
        content: 'Halo',
        timestamp: _t0,
      );

      expect(message.isUser, true);
      expect(message.isAssistant, false);
      expect(message.isSystem, false);
    });

    test('ChatMessage assistant memiliki role assistant', () {
      final message = ChatMessage(
        role: MessageRole.assistant,
        content: 'Halo',
        timestamp: _t0,
      );

      expect(message.isUser, false);
      expect(message.isAssistant, true);
      expect(message.isSystem, false);
    });

    test('ChatMessage system memiliki role system', () {
      final message = ChatMessage(
        role: MessageRole.system,
        content: 'Error',
        timestamp: _t0,
        error: 'Terjadi kesalahan',
      );

      expect(message.isUser, false);
      expect(message.isAssistant, false);
      expect(message.isSystem, true);
      expect(message.hasError, true);
    });

    test('ChatMessage copyWith mengubah content', () {
      final message = ChatMessage(
        role: MessageRole.assistant,
        content: 'Halo',
        timestamp: _t0,
        isLoading: true,
      );

      final updated = message.copyWith(content: 'Halo juga', isLoading: false);

      expect(updated.content, 'Halo juga');
      expect(updated.isLoading, false);
      expect(updated.role, MessageRole.assistant);
      // Timestamp dipertahankan.
      expect(updated.timestamp, _t0);
    });

    test('timestamp WAJIB diisi (tidak ada default DateTime.now() '
        'di dalam konstruktor)', () {
      // Regresi yang dicegah: versi lama memakai
      // `timestamp = timestamp ?? DateTime.now()` di initializer list,
      // yang membuat konstruktor mustahil const dan membuat setiap
      // salinan pesan punya waktu berbeda tanpa kendali pemanggil.
      // Sekarang pemanggil (ChatNotifier) yang menentukan waktu.
      final message = ChatMessage(
        role: MessageRole.user,
        content: 'Halo',
        timestamp: _t0,
      );

      expect(message.timestamp, _t0);
    });
  });

  group('ChatNotifier', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('state awal kosong', () {
      expect(container.read(chatProvider), isEmpty);
    });

    test('addUserMessage menambahkan pesan user', () {
      container.read(chatProvider.notifier).addUserMessage('Halo');

      final state = container.read(chatProvider);
      expect(state.length, 1);
      expect(state.first.isUser, true);
      expect(state.first.content, 'Halo');
    });

    test('addAssistantMessage menambahkan pesan assistant', () {
      container
          .read(chatProvider.notifier)
          .addAssistantMessage(content: 'Halo dari AI');

      final state = container.read(chatProvider);
      expect(state.length, 1);
      expect(state.first.isAssistant, true);
      expect(state.first.content, 'Halo dari AI');
      expect(state.first.isLoading, true);
    });

    test('completeLastAssistantMessage menyelesaikan pesan loading', () {
      final notifier = container.read(chatProvider.notifier);
      notifier.addAssistantMessage(content: '', isLoading: true);
      notifier.completeLastAssistantMessage();

      expect(container.read(chatProvider).single.isLoading, false);
    });

    test('updateLastAssistantMessage update content pesan loading', () {
      final notifier = container.read(chatProvider.notifier);
      notifier.addAssistantMessage(content: '', isLoading: true);
      notifier.updateLastAssistantMessage('Halo');

      final state = container.read(chatProvider);
      expect(state.single.content, 'Halo');
      expect(state.single.isLoading, true);
    });

    test('addErrorMessage menambahkan pesan error', () {
      container.read(chatProvider.notifier).addErrorMessage('Gagal');

      final state = container.read(chatProvider);
      expect(state.single.isSystem, true);
      expect(state.single.hasError, true);
      expect(state.single.error, 'Gagal');
    });

    test('clearMessages menghapus semua pesan', () {
      final notifier = container.read(chatProvider.notifier);
      notifier.addUserMessage('Pesan 1');
      notifier.addUserMessage('Pesan 2');
      notifier.clearMessages();

      expect(container.read(chatProvider), isEmpty);
    });

    test('conversationHistory menyisakan pesan user dan assistant', () {
      final notifier = container.read(chatProvider.notifier);
      notifier.addUserMessage('User 1');
      notifier.addAssistantMessage(content: 'Assistant 1', isLoading: false);
      notifier.addSystemMessage('System message');
      notifier.addErrorMessage('Error');
      notifier.addUserMessage('User 2');

      final history = notifier.conversationHistory;

      expect(history.length, 3);
      expect(history.every((m) => m.isUser || m.isAssistant), true);
    });

    test('conversationHistory membatasi 10 pesan terakhir', () {
      final notifier = container.read(chatProvider.notifier);
      for (var i = 0; i < 15; i++) {
        notifier.addUserMessage('Pesan $i');
      }

      expect(notifier.conversationHistory.length, 10);
    });
  });

  group('ChatNotifier.sendMessage + fallback', () {
    test('sukses: user + jawaban AI, tanpa bubble loading tersisa', () async {
      final container = ProviderContainer(
        overrides: [aiServiceProvider.overrideWithValue(_FakeAiService())],
      );
      addTearDown(container.dispose);

      await container.read(chatProvider.notifier).sendMessage('Halo');

      final state = container.read(chatProvider);
      expect(state.length, 2);
      expect(state[0].isUser, isTrue);
      expect(state[1].isAssistant, isTrue);
      expect(state[1].content, 'Jawaban: Halo');
      expect(state[1].isLoading, isFalse);
      expect(container.read(chatLoadingProvider), isFalse);
    });

    test('AiException: bubble loading dibuang, error ramah tampil', () async {
      final container = ProviderContainer(
        overrides: [
          aiServiceProvider.overrideWithValue(_FakeAiService(fail: true)),
        ],
      );
      addTearDown(container.dispose);

      await container.read(chatProvider.notifier).sendMessage('Halo');

      final state = container.read(chatProvider);
      expect(state.length, 2);
      expect(state[0].isUser, isTrue);
      expect(state[1].isSystem, isTrue);
      expect(state[1].hasError, isTrue);
      // Pesan teknis/API tidak dibocorkan, hanya pesan ramah.
      expect(state[1].error, 'Kuota AI habis.');
      expect(container.read(chatLoadingProvider), isFalse);
    });

    test('error tak terduga tidak membocorkan detail internal', () async {
      final container = ProviderContainer(
        overrides: [
          aiServiceProvider.overrideWithValue(_FakeAiService(unexpected: true)),
        ],
      );
      addTearDown(container.dispose);

      await container.read(chatProvider.notifier).sendMessage('Halo');

      final error = container.read(chatProvider).last.error!;
      expect(error, isNot(contains('boom')));
      expect(error, contains('kesalahan tak terduga'));
    });

    test('pesan kosong diabaikan', () async {
      final container = ProviderContainer(
        overrides: [aiServiceProvider.overrideWithValue(_FakeAiService())],
      );
      addTearDown(container.dispose);

      await container.read(chatProvider.notifier).sendMessage('   ');

      expect(container.read(chatProvider), isEmpty);
    });

    test('retryLastMessage: ulang tanpa duplikasi bubble user', () async {
      final container = ProviderContainer(
        overrides: [
          aiServiceProvider.overrideWithValue(_FakeAiService(fail: true)),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(chatProvider.notifier);
      await notifier.sendMessage('Halo');

      // Setelah gagal: user + error.
      expect(container.read(chatProvider).length, 2);
      expect(container.read(chatProvider).last.hasError, isTrue);

      // Fallback retry: bubble error hilang, bubble user TIDAK ganda.
      await notifier.retryLastMessage();

      final state = container.read(chatProvider);
      expect(
        state.where((m) => m.isUser).length,
        1,
        reason: 'bubble user tidak boleh diduplikasi saat retry',
      );
      expect(state.last.hasError, isTrue);
      expect(state.last.error, 'Kuota AI habis.');
    });

    test('retryLastMessage pulih saat AI sudah normal', () async {
      var failing = true;
      final container = ProviderContainer(
        overrides: [
          aiServiceProvider.overrideWithValue(_ToggleAiService(() => failing)),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(chatProvider.notifier);
      await notifier.sendMessage('Halo');
      expect(container.read(chatProvider).last.hasError, isTrue);

      // "Perbaikan" sementara: AI kembali normal, lalu retry.
      failing = false;
      await notifier.retryLastMessage();

      final state = container.read(chatProvider);
      expect(state.length, 2);
      expect(state.last.isAssistant, isTrue);
      expect(state.last.content, 'Jawaban: Halo');
      expect(state.last.hasError, isFalse);
    });

    test('retryLastMessage diam bila tidak ada error', () async {
      final container = ProviderContainer(
        overrides: [aiServiceProvider.overrideWithValue(_FakeAiService())],
      );
      addTearDown(container.dispose);

      final notifier = container.read(chatProvider.notifier);
      await notifier.sendMessage('Halo');
      await notifier.retryLastMessage();

      // Tidak ada efek: tetap 2 pesan (user + assistant).
      expect(container.read(chatProvider).length, 2);
    });
  });

  group('ChatMessage kesetaraan nilai', () {
    test('field sama -> equal, hashCode sama', () {
      final a = ChatMessage(
        role: MessageRole.user,
        content: 'Halo',
        timestamp: _t0,
      );
      final b = ChatMessage(
        role: MessageRole.user,
        content: 'Halo',
        timestamp: _t0,
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('content beda -> tidak equal', () {
      final a = ChatMessage(
        role: MessageRole.user,
        content: 'Halo',
        timestamp: _t0,
      );
      final b = ChatMessage(
        role: MessageRole.user,
        content: 'Hai',
        timestamp: _t0,
      );

      expect(a, isNot(b));
    });

    test('isLoading beda -> tidak equal', () {
      final a = ChatMessage(
        role: MessageRole.user,
        content: 'Halo',
        timestamp: _t0,
      );
      final b = ChatMessage(
        role: MessageRole.user,
        content: 'Halo',
        timestamp: _t0,
        isLoading: true,
      );

      expect(a, isNot(b));
    });
  });
}

/// AiService yang bisa di-toggle gagalnya lewat closure [shouldFail].
class _ToggleAiService extends AiService {
  _ToggleAiService(this.shouldFail);

  final bool Function() shouldFail;

  @override
  Future<String> ask(
    String prompt, {
    String? systemPrompt,
    double temperature = 0.7,
    int? maxTokens,
    String model = kDefaultAiModel,
  }) async {
    if (shouldFail()) throw const AiException('Kuota AI habis.');
    return 'Jawaban: $prompt';
  }
}
