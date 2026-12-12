// Chat Providers untuk fitur chat AI.
//
// Provider ini mengelola state percakapan dengan AI:
// - Daftar pesan (ChatMessage)
// - State loading
// - Fallback saat permintaan AI gagal (retry + pesan sistem)
//
// Layer: presentation. Bergantung ke `lib/ai/` (modul inti bersama)
// lewat abstraksi AiService — bukan langsung ke http/secure storage.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../ai/ai_service.dart';
import '../../../ai/providers/ai_providers.dart';
import '../models/chat_message.dart';

/// System prompt default untuk AI assistant.
///
/// Persona: asisten kampus yang ramah, menjawab dalam Bahasa Indonesia,
/// jawaban singkat (maksimal 2-3 kalimat), dan TIDAK pernah meminta
/// atau membocorkan data pribadi.
const _kSystemPrompt = '''
Kamu adalah asisten kampus yang ramah dan membantu.
Jawab semua pertanyaan dalam Bahasa Indonesia.
Berikan jawaban yang singkat, maksimal 2-3 kalimat.
Jika tidak tahu jawabannya, katakan "Maaf, saya tidak tahu".
Jangan pernah meminta atau menampilkan data pribadi (NIK, alamat,
nomor telepon, password, atau token).
''';

/// Batas jumlah pesan terakhir yang dikirim sebagai konteks.
const _kMaxHistory = 10;

/// Notifier untuk mengelola state chat.
class ChatNotifier extends Notifier<List<ChatMessage>> {
  @override
  List<ChatMessage> build() => const [];

  /// Tambah pesan baru ke daftar pesan.
  void addMessage(ChatMessage message) {
    state = [...state, message];
  }

  /// Tambah pesan dari pengguna.
  void addUserMessage(String content) {
    addMessage(
      ChatMessage(
        role: MessageRole.user,
        content: content,
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Tambah bubble AI (placeholder loading).
  void addAssistantMessage({String? content, bool isLoading = true}) {
    addMessage(
      ChatMessage(
        role: MessageRole.assistant,
        content: content ?? '',
        timestamp: DateTime.now(),
        isLoading: isLoading,
      ),
    );
  }

  /// Update konten pesan AI terakhir (untuk streaming).
  void updateLastAssistantMessage(String content) {
    if (state.isEmpty) return;

    final lastIndex = state.length - 1;
    final lastMessage = state[lastIndex];

    if (lastMessage.isAssistant && lastMessage.isLoading) {
      state = [
        ...state.sublist(0, lastIndex),
        lastMessage.copyWith(content: content),
      ];
    }
  }

  /// Selesaikan pesan AI terakhir (hentikan loading).
  void completeLastAssistantMessage() {
    if (state.isEmpty) return;

    final lastIndex = state.length - 1;
    final lastMessage = state[lastIndex];

    if (lastMessage.isAssistant && lastMessage.isLoading) {
      state = [
        ...state.sublist(0, lastIndex),
        lastMessage.copyWith(isLoading: false),
      ];
    }
  }

  /// Tambah pesan error (fallback yang bisa di-retry).
  void addErrorMessage(String error) {
    addMessage(
      ChatMessage(
        role: MessageRole.system,
        content: error,
        timestamp: DateTime.now(),
        error: error,
      ),
    );
  }

  /// Tambah pesan sistem informatif.
  void addSystemMessage(String content) {
    addMessage(
      ChatMessage(
        role: MessageRole.system,
        content: content,
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Hapus semua pesan (reset chat).
  void clearMessages() {
    state = const [];
  }

  /// Kirim pesan ke AI dan terima response.
  Future<void> sendMessage(String content) async {
    final message = content.trim();
    if (message.isEmpty) return;

    addUserMessage(message);
    await _requestReply(message);
  }

  /// Fallback: ulangi permintaan AI terakhir tanpa menulis ulang
  /// pesan pengguna (bubble user tetap di tempat, bubble error dibuang).
  Future<void> retryLastMessage() async {
    if (state.isEmpty) return;

    final lastMessage = state.last;
    if (!lastMessage.hasError) return;

    // Cari pesan pengguna terakhir sebagai prompt yang akan diulang.
    // `lastIndexWhere` pada List mengembalikan int (bukan int?):
    // -1 berarti tidak ditemukan, bukan null — cek null di sini dead
    // code dan justru menutupi bug.
    final lastUserIndex = state.lastIndexWhere((m) => m.isUser);
    if (lastUserIndex < 0) return;

    final prompt = state[lastUserIndex].content;

    // Buang bubble error, lalu minta jawaban baru.
    state = state.sublist(0, state.length - 1);
    await _requestReply(prompt);
  }

  /// Minta jawaban AI untuk [prompt] dan update state.
  Future<void> _requestReply(String prompt) async {
    // Bubble placeholder loading.
    addAssistantMessage(content: '', isLoading: true);

    try {
      final aiService = ref.read(aiServiceProvider);

      final response = await aiService.ask(
        prompt,
        systemPrompt: _kSystemPrompt,
        temperature: 0.7,
      );

      updateLastAssistantMessage(response);
      completeLastAssistantMessage();
    } on AiException catch (e) {
      // Error yang sudah dikenal dari service: buang placeholder,
      // tampilkan pesan ramah.
      _removeLoadingMessage();
      addErrorMessage(e.message);
    } catch (_) {
      // Error tak terduga: jangan bocorkan detail internal ke pengguna.
      _removeLoadingMessage();
      addErrorMessage(
        'Maaf, terjadi kesalahan tak terduga. Coba lagi sebentar lagi.',
      );
    }
  }

  /// Hapus bubble loading terakhir bila request gagal.
  void _removeLoadingMessage() {
    if (state.isNotEmpty && state.last.isAssistant && state.last.isLoading) {
      state = state.sublist(0, state.length - 1);
    }
  }

  /// Riwayat percakapan untuk konteks (maks [_kMaxHistory] pesan).
  List<ChatMessage> get conversationHistory {
    final history = state.length > _kMaxHistory
        ? state.sublist(state.length - _kMaxHistory)
        : state;

    // Hanya pesan user dan assistant (bukan sistem/error).
    return history.where((m) => m.isUser || m.isAssistant).toList();
  }
}

/// Provider untuk [ChatNotifier].
final chatProvider = NotifierProvider<ChatNotifier, List<ChatMessage>>(
  ChatNotifier.new,
);

/// Provider state loading chat.
///
/// `true` bila sedang menunggu response dari AI.
final chatLoadingProvider = Provider<bool>((ref) {
  final messages = ref.watch(chatProvider);
  return messages.isNotEmpty && messages.last.isLoading;
});

/// Provider penanda chat kosong.
final chatEmptyProvider = Provider<bool>((ref) {
  final messages = ref.watch(chatProvider);
  return messages.isEmpty || messages.every((m) => m.isSystem || m.hasError);
});
