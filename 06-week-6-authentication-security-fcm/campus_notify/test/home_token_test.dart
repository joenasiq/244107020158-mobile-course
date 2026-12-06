// Test widget halaman Home — fokus ke kartu Debug token FCM.
//
// Ini bukti mesin atas klaim README "token terpotong di UI". Widget test
// tidak menyentuh Firebase: token disuntik lewat override fcmTokenProvider,
// meniru apa yang dilakukan listener onRegistered di main.dart.
import 'package:campus_notify/messaging/token_mask.dart';
import 'package:campus_notify/pages/home_page.dart';
import 'package:campus_notify/providers/push_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Bungkus HomePage dengan ProviderScope + override token.
Widget harness({String? token}) => ProviderScope(
  overrides: [fcmTokenProvider.overrideWith(() => FcmTokenNotifier(token))],
  child: const MaterialApp(home: HomePage()),
);

void main() {
  const fullToken = 'dQw4w9WgXcQ:APA91bFlmZ9TKHdUqPq0xY_SECRET_JANGAN_BOCOR';

  testWidgets('token tampil terpotong 12 karakter pertama', (tester) async {
    await tester.pumpWidget(harness(token: fullToken));
    await tester.pumpAndSettle();

    // Diturunkan dari konstanta aturan, bukan diketik manual — supaya test
    // ini tidak bisa "lulus" pada angka yang salah seperti versi pertama.
    final expected = '${fullToken.substring(0, kFcmTokenVisibleChars)}…';
    expect(find.text(expected), findsOneWidget);
  });

  testWidgets('token PENUH tidak pernah ada di tree (anti-kebocoran)', (
    tester,
  ) async {
    await tester.pumpWidget(harness(token: fullToken));
    await tester.pumpAndSettle();

    // Sapu SELURUH teks yang ter-render, bukan hanya satu widget:
    // kebocoran paling mudah terjadi di tempat yang tidak kita duga.
    final semuaTeks = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .join('\n');

    expect(semuaTeks, isNot(contains(fullToken)));
    expect(semuaTeks, isNot(contains('SECRET_JANGAN_BOCOR')));
    expect(semuaTeks, isNot(contains('APA91bFlmZ9TKHdUqPq0xY')));
  });

  testWidgets('token belum diterima → UI menyatakan belum ada', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    expect(find.textContaining('belum'), findsWidgets);
  });

  testWidgets('kartu debug tetap menampilkan judul Token FCM', (tester) async {
    await tester.pumpWidget(harness(token: fullToken));
    await tester.pumpAndSettle();

    expect(find.text('Debug · Token FCM'), findsOneWidget);
  });
}
