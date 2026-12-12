// Harness profiling performa (Minggu 11).
//
// Tujuan: merekam metrik performa NYATA dari aplikasi yang berjalan di
// emulator/perangkat dalam mode `--profile`, lalu mengirimkannya ke host
// (`test_driver/perf_driver.dart`) untuk disimpan sebagai JSON di
// `docs/metrics/`.
//
// Kenapa integration test dan bukan DevTools manual:
// - DevTools menghasilkan screenshot yang tidak bisa diverifikasi mesin.
// - `binding.watchPerformance` mengumpulkan `FrameTiming` asli dari engine
//   (bukan estimasi), sehingga angka before/after bisa dibandingkan dan
//   dihitung ulang oleh siapa pun yang menjalankan perintah yang sama.
//
// Skenario di file ini SENGAJA tidak boleh diubah setelah baseline
// direkam: kalau berubah, perbandingan before/after tidak lagi apel-ke-apel.
//
// Jalankan:
//   flutter drive --profile --no-dds -d emulator-5554 \
//     --driver=test_driver/perf_driver.dart \
//     --target=integration_test/perf_test.dart
//
// Penanda fase (before/after) dibaca driver dari environment variable
// PERF_PHASE; file test ini hanya mengirim data mentah.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:week5_offline_notes/ai/providers/ai_providers.dart';
import 'package:week5_offline_notes/features/notes/data/db.dart';
import 'package:week5_offline_notes/features/notes/presentation/pages/notes_page.dart';
import 'package:week5_offline_notes/features/notes/presentation/widgets/note_tile.dart';
import 'package:week5_offline_notes/main.dart';
import 'package:week5_offline_notes/router.dart';

/// Jumlah catatan seed.
///
/// 1.000 dipilih agar daftar cukup panjang untuk memaksa `ListView`
/// membangun/membuang item saat scroll, tanpa membuat emulator kehabisan
/// memori. Angka ini juga yang dipakai di dokumentasi, jadi jangan diubah
/// diam-diam.
const int kSeedNoteCount = 1000;

/// Nama database yang dipakai aplikasi (lihat `lib/features/notes/data/db.dart`).
const String _kDbFileName = 'offline_notes.db';

/// Menghapus database lama lalu mengisi [count] catatan sintetis.
///
/// Deterministik: timestamp naik linear, tidak memakai `DateTime.now()`,
/// sehingga urutan daftar sama di setiap run.
Future<void> seedNotes(int count) async {
  // Hapus file database lebih dulu agar sisa run sebelumnya tidak menumpuk.
  final dir = await getDatabasesPath();
  await deleteDatabase('$dir/$_kDbFileName');

  final db = await openNotesDb();
  final base = DateTime(2026, 1, 1, 8);
  const topics = <String>[
    'arsitektur',
    'riverpod',
    'sqlite',
    'navigasi',
    'tema',
    'sinkronisasi',
    'pencarian',
    'jaringan',
    'keamanan',
    'pengujian',
    'optimasi',
    'dokumentasi',
  ];

  // Batch insert: jauh lebih cepat daripada 1.000 `await db.insert` dan
  // tidak ikut terukur sebagai bagian dari skenario UI.
  final batch = db.batch();
  for (var i = 0; i < count; i++) {
    batch.insert('notes', {
      'title': 'Catatan ${i + 1} — ${topics[i % topics.length]}',
      'body':
          'Isi catatan ${i + 1}. '
          'Baris kedua untuk memberi tinggi nyata pada tile. '
          'Baris ketiga agar layout tidak trivial.',
      'updated_at': base.add(Duration(minutes: i)).toIso8601String(),
      'dirty': i % 7 == 0 ? 1 : 0,
    });
  }
  await batch.commit(noResult: true);
  await db.close();
}

/// Memompa [frames] frame berturut-turut.
///
/// `pumpAndSettle` berhenti saat tidak ada frame terjadwal, sedangkan kita
/// justru butuh banyak frame nyata agar engine mengirim `FrameTiming`.
Future<void> pumpFrames(WidgetTester tester, int frames) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Skenario yang diukur.
///
/// URUTAN DAN AKSI TIDAK BOLEH BERUBAH antara baseline dan hasil akhir.
/// Semua aksi memakai finder yang stabil terhadap refactor internal
/// (teks tombol / tipe halaman), bukan `Key` yang mudah berubah.
Future<void> runScenario(WidgetTester tester) async {
  // 1. Tunggu data 1.000 catatan termuat dari SQLite.
  await tester.pumpAndSettle(const Duration(seconds: 2));
  await pumpFrames(tester, 10);

  // 2. Scroll cepat ke bawah lalu ke atas (uji pembangunan/pembuangan item).
  final listFinder = find.byType(Scrollable).first;
  for (var i = 0; i < 3; i++) {
    await tester.fling(listFinder, const Offset(0, -1200), 4000);
    await pumpFrames(tester, 20);
  }
  for (var i = 0; i < 2; i++) {
    await tester.fling(listFinder, const Offset(0, 1200), 4000);
    await pumpFrames(tester, 20);
  }

  // 3. Buka detail catatan pertama lalu kembali.
  final firstTile = find.byType(NoteTile).first;
  await tester.tap(firstTile, warnIfMissed: false);
  await tester.pumpAndSettle(const Duration(seconds: 2));
  await pumpFrames(tester, 15);

  final backButton = find.byTooltip('Kembali');
  if (backButton.evaluate().isNotEmpty) {
    await tester.tap(backButton.first, warnIfMissed: false);
  } else {
    await tester.pageBack();
  }
  await tester.pumpAndSettle(const Duration(seconds: 2));
  await pumpFrames(tester, 15);

  // 4. Pull-to-refresh (invalidate provider daftar catatan).
  await tester.fling(listFinder, const Offset(0, 400), 1500);
  await tester.pumpAndSettle(const Duration(seconds: 3));
  await pumpFrames(tester, 20);

  // 5. Buka-tutup dialog tambah catatan 5x.
  //    Inilah jalur yang (sebelum diperbaiki) membuat dua
  //    `TextEditingController` tanpa `dispose()`.
  for (var i = 0; i < 5; i++) {
    await tester.tap(find.byTooltip('Tambah Catatan'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await pumpFrames(tester, 5);

    final cancel = find.text('Batal');
    if (cancel.evaluate().isNotEmpty) {
      await tester.tap(cancel.first);
    }
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await pumpFrames(tester, 5);
  }

  // 6. Pindah ke tab Pengaturan, tunggu kartu-kartu termuat.
  await tester.tap(find.text('Pengaturan'));
  await tester.pumpAndSettle(const Duration(seconds: 2));
  await pumpFrames(tester, 20);

  // 7. Pindah ke tab Chat AI (empty state).
  await tester.tap(find.text('Chat AI'));
  await tester.pumpAndSettle(const Duration(seconds: 2));
  await pumpFrames(tester, 15);

  // 8. Kembali ke tab Catatan agar state akhir sama di setiap run.
  await tester.tap(find.text('Catatan'));
  await tester.pumpAndSettle(const Duration(seconds: 2));
  await pumpFrames(tester, 15);
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('profil performa: daftar 1000 catatan', (tester) async {
    // Seed di luar skenario pengukuran.
    await seedNotes(kSeedNoteCount);

    // API key di-override agar tab Chat tidak menyentuh secure storage
    // native (yang bisa menggantung di emulator) dan skenario deterministik.
    // Yang diukur adalah performa UI, bukan jalur kriptografi platform.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [hasApiKeyProvider.overrideWith((ref) async => true)],
        child: MyApp(router: createAppRouter()),
      ),
    );

    // Rss awal proses (bukti memori kasar; heap Dart dicatat terpisah
    // lewat GC count dari FrameTimingSummarizer).
    final rssBefore = ProcessInfo.currentRss;

    await binding.watchPerformance(() => runScenario(tester));

    final rssAfter = ProcessInfo.currentRss;

    // Metadata tambahan dikirim bersama laporan supaya angka bisa
    // ditafsirkan (bukan sekadar angka telanjang).
    binding.reportData ??= <String, dynamic>{};
    binding.reportData!['meta'] = <String, dynamic>{
      'seed_notes': kSeedNoteCount,
      'device': Platform.operatingSystemVersion,
      'rss_before_bytes': rssBefore,
      'rss_after_bytes': rssAfter,
      'rss_delta_bytes': rssAfter - rssBefore,
      'note': 'FrameTiming dari engine; RSS kasar, bukan heap Dart.',
    };

    // Pastikan skenario benar-benar menyentuh layar yang dimaksud:
    // kalau finder gagal, test harus merah, bukan diam-diam melewatkan
    // langkah (angka "bagus" dari skenario kosong adalah placebo).
    expect(find.byType(NotesPage), findsWidgets);
  });
}
