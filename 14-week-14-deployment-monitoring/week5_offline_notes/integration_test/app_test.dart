// Integration test alur utama (Minggu 12).
//
// Berbeda dari `integration_test/perf_test.dart` (yang mengukur performa),
// file ini memeriksa PERILAKU aplikasi sungguhan di emulator/perangkat:
// database SQLite asli, router asli, dan widget asli.
//
// Alur yang diuji (sesuai codelab):
//   1. Database dikosongkan → empty state tampil.
//   2. Tambah catatan lewat dialog → catatan muncul di daftar.
//   3. Buka detail catatan → kembali.
//   4. Cari catatan → hasil ditemukan.
//   5. Cari kata yang tidak ada → empty state pencarian.
//
// Jalankan (emulator harus aktif):
//   flutter test integration_test/app_test.dart -d emulator-5554
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:week5_offline_notes/main.dart';
import 'package:week5_offline_notes/router.dart';

/// Nama database aplikasi (lihat `lib/features/notes/data/db.dart`).
const String _kDbFileName = 'offline_notes.db';

/// Menghapus database agar test selalu mulai dari keadaan kosong.
Future<void> _resetDatabase() async {
  final dir = await getDatabasesPath();
  await deleteDatabase('$dir/$_kDbFileName');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('alur utama: tambah → detail → cari catatan', (tester) async {
    await _resetDatabase();

    await tester.pumpWidget(
      ProviderScope(child: MyApp(router: createAppRouter())),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // 1. Database kosong → empty state.
    expect(find.text('Belum ada catatan'), findsOneWidget);

    // 2. Tambah catatan lewat dialog.
    await tester.tap(find.byTooltip('Tambah Catatan'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('note-title-field')),
      'Catatan integrasi',
    );
    await tester.enterText(
      find.byKey(const Key('note-body-field')),
      'Dibuat oleh integration test.',
    );
    await tester.tap(find.byKey(const Key('save-note-button')));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Catatan baru'), findsNothing);
    expect(find.text('Catatan integrasi'), findsOneWidget);
    expect(find.text('Dibuat oleh integration test.'), findsOneWidget);

    // 3. Buka detail lalu kembali.
    await tester.tap(find.text('Catatan integrasi'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.textContaining('Catatan #'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Catatan integrasi'), findsOneWidget);

    // 4. Cari catatan yang ada.
    await tester.enterText(
      find.byKey(const Key('search-note-field')),
      'integrasi',
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Catatan integrasi'), findsOneWidget);

    // 5. Cari kata yang tidak ada → empty state pencarian.
    await tester.enterText(
      find.byKey(const Key('search-note-field')),
      'tidak-ada-yang-cocok',
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Tidak ada catatan yang cocok'), findsOneWidget);
    expect(find.text('Catatan integrasi'), findsNothing);
  });
}
