// Widget test untuk ChatPage (Week 10).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:week5_offline_notes/ai/ai_service.dart';
import 'package:week5_offline_notes/ai/providers/ai_providers.dart';
import 'package:week5_offline_notes/features/chat/pages/chat_page.dart';

/// AiService palsu: jawaban instan atau error tanpa jaringan.
class _FakeAiService extends AiService {
  _FakeAiService({this.fail = false});

  final bool fail;

  @override
  Future<String> ask(
    String prompt, {
    String? systemPrompt,
    double temperature = 0.7,
    int? maxTokens,
    String model = kDefaultAiModel,
  }) async {
    if (fail) throw const AiException('Kuota AI habis.');
    return 'Jawaban: $prompt';
  }
}

/// AiService yang kondisi gagalnya bisa diubah saat test berjalan,
/// untuk membuktikan fallback "Coba lagi" benar-benar memulihkan sesi.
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

Widget _buildApp({required bool hasApiKey, AiService? aiService}) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const ChatPage()),
      GoRoute(
        path: '/settings',
        builder: (context, state) =>
            const Scaffold(body: Text('Halaman Pengaturan')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      hasApiKeyProvider.overrideWith((ref) async => hasApiKey),
      aiServiceProvider.overrideWithValue(aiService ?? _FakeAiService()),
    ],
    child: MaterialApp.router(
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      routerConfig: router,
    ),
  );
}

void main() {
  testWidgets('tanpa API key → tampil ajakan membuka Pengaturan', (
    tester,
  ) async {
    await tester.pumpWidget(_buildApp(hasApiKey: false));
    await tester.pumpAndSettle();

    expect(find.text('API key belum diatur'), findsOneWidget);
    expect(find.text('Buka Pengaturan'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.text('Buka Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Halaman Pengaturan'), findsOneWidget);
  });

  testWidgets('API key ada, chat kosong → empty state + input', (tester) async {
    await tester.pumpWidget(_buildApp(hasApiKey: true));
    await tester.pumpAndSettle();

    expect(find.text('Mulai percakapan'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('kirim pesan → bubble user + jawaban AI', (tester) async {
    await tester.pumpWidget(_buildApp(hasApiKey: true));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Halo');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();

    expect(find.text('Halo'), findsOneWidget);
    expect(find.text('Jawaban: Halo'), findsOneWidget);
  });

  testWidgets('gagal kirim → pesan error tampil', (tester) async {
    await tester.pumpWidget(
      _buildApp(hasApiKey: true, aiService: _FakeAiService(fail: true)),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Halo');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();

    expect(find.text('Kuota AI habis.'), findsOneWidget);
  });

  testWidgets('fallback: tombol "Coba lagi" tampil hanya pada error', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildApp(hasApiKey: true, aiService: _FakeAiService(fail: true)),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Halo');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextButton, 'Coba lagi'), findsOneWidget);
  });

  testWidgets('fallback: retry tidak menduplikasi bubble user', (tester) async {
    await tester.pumpWidget(
      _buildApp(hasApiKey: true, aiService: _FakeAiService(fail: true)),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Halo');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'Coba lagi'));
    await tester.pumpAndSettle();

    // Bubble "Halo" tetap satu, bukan dua.
    expect(find.text('Halo'), findsOneWidget);
    expect(find.text('Kuota AI habis.'), findsOneWidget);
  });

  testWidgets('retry pulih saat AI normal', (tester) async {
    var failing = true;
    await tester.pumpWidget(
      _buildApp(hasApiKey: true, aiService: _ToggleAiService(() => failing)),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Halo');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(find.text('Kuota AI habis.'), findsOneWidget);

    failing = false;
    await tester.tap(find.widgetWithText(TextButton, 'Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Kuota AI habis.'), findsNothing);
    expect(find.text('Jawaban: Halo'), findsOneWidget);
    expect(find.text('Halo'), findsOneWidget);
  });
}
