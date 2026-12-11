# Log Penggunaan AI — Minggu 11

Catatan ini merekam **saran AI**, **keputusan manusia**, dan **bukti
verifikasi** untuk setiap klaim. Tujuannya agar pembaca bisa menilai
mana yang benar-benar dikerjakan dan mana yang ditolak.

Kebijakan codelab Minggu 11: AI boleh membantu analisis profiling dan
menyarankan optimasi, tetapi wajib diverifikasi dengan profiling nyata,
diuji, di-refactor, dan dijelaskan keputusannya. Log ini adalah
pemenuhan kebijakan itu.

## 1. Prompt yang dipakai

Ringkasan permintaan (bukan verbatim panjang):

1. "Pelajari codelab Week 11 Performance Optimization, rangkum, dan
   inventarisasi deliverables praktikum."
2. "Susun rencana pengerjaan yang bisa dibuktikan mesin, bukan klaim
   visual."
3. "Kerjakan."

Keputusan yang diambil manusia sebelum eksekusi:

| Pertanyaan | Pilihan manusia |
|---|---|
| Layout project | Subfolder `week5_offline_notes/` (konsisten Week 5–10) |
| Strategi optimasi | Measure-first; pagination hanya jika baseline jank |
| Repetisi profiling | 3× per fase, ambil median |

## 2. Saran AI dan statusnya

| # | Saran AI | Status | Bukti |
|---|---|---|---|
| 1 | Ukur baseline dulu dengan `integration_test` + `watchPerformance()`, bukan mengandalkan screenshot DevTools | **Diterima** | `docs/metrics/before-run1..3.json` berisi `FrameTiming` asli |
| 2 | Pakai 1.000 catatan seed agar `ListView` benar-benar membangun/membuang item | **Diterima** | `integration_test/perf_test.dart` (`kSeedNoteCount = 1000`) |
| 3 | Pecah `SettingsPage` menjadi kartu `ConsumerWidget` per slice | **Diterima** | probe `settings_posts_refresh` 1 → 0 |
| 4 | Pecah `NotesPage` (root `StatelessWidget`, banner/tombol/daftar terpisah) | **Diterima** | probe `notes_force_offline` 1 → 0 |
| 5 | Pecah `ChatPage` agar AppBar tidak ikut rebuild tiap pesan | **Diterima** | probe `chat_clear_messages` 1 → 0 |
| 6 | Buat `GoRouter` sekali di `initState`, bukan di `build` | **Diterima** | probe `router_recreated_on_theme_change` true → false |
| 7 | Ubah dialog tambah catatan menjadi `StatefulWidget` yang `dispose()` controller | **Diterima** | `controller_leak_*`: 10/0 → 10/10 |
| 8 | Hitung created/disposed lewat `FlutterMemoryAllocations`, bukan hanya `leak_tracker` | **Diterima** | kebocoran tertangkap tanpa bergantung GC |
| 9 | Tambahkan pagination karena 1.000 catatan | **Ditolak** | median `missed_frame_build_budget_count` = 2; jank didominasi raster thread emulator. Pagination akan menjadi premature optimization dan berisiko meregresi 94 test |
| 10 | Tambahkan `RepaintBoundary` per item daftar | **Ditolak** | `ListView` sudah `addRepaintBoundaries: true`; menambah eksplisit = redundan |
| 11 | Optimasi gambar (resize/WebP/cache) | **Ditolak** | tidak ada `Image.`/`NetworkImage` di project (grep 0, kontrol positif `Icon(` > 0) |
| 12 | Klaim penurunan jank dari optimasi rebuild | **Ditolak** | baseline menunjukkan bottleneck di raster thread; klaim hanya pada rebuild count dan leak yang terukur |
| 13 | Pakai screenshot DevTools sebagai bukti | **Ditolak** | tidak bisa diverifikasi mesin; diganti grafik PNG yang dirender dari data `FrameTiming` dan diberi label eksplisit |

## 3. Kesalahan AI yang ditemukan dan diperbaiki

Ini bagian yang biasanya dihilangkan; di sini dicatat agar jujur.

| Kesalahan | Dampak | Perbaikan |
|---|---|---|
| Menjalankan profiling baseline run 2–3 sambil mengedit `lib/` | Baseline bisa tercemar kode optimasi | Job dihentikan, `lib/` dipulihkan dari Week 10 dan diverifikasi **0 beda hash**, lalu run 2–3 diulang pada kode asli |
| Mengira `FlutterMemoryAllocations` diekspor `flutter_test` | `flutter analyze` merah | Tambah `import 'package:flutter/foundation.dart'` |
| `skip: hasData ? false : '...'` (tipe `bool?` vs `String?`) | analyze merah | Diganti `expect(..., isNotNull)` di dalam test |
| `dart format .` menelusuri `build/` hasil profiling | `PathNotFoundException` | Format dijalankan pada `lib test integration_test test_driver tool` |

## 4. Verifikasi yang bisa diulang pembaca

```powershell
cd 11-week-11-performance-optimization/week5_offline_notes

# 1. Gate kode
flutter analyze
dart format --output=none --set-exit-if-changed .
flutter test

# 2. Bukti rebuild & leak (deterministik, tanpa emulator)
flutter test test/performance/rebuild_probe_test.dart
flutter test test/performance/controller_leak_test.dart

# 3. Profiling ulang (butuh emulator; menimpa docs/metrics/*)
$env:PERF_PHASE="before"; $env:PERF_RUN="1"
flutter drive --profile --no-dds -d emulator-5554 `
  --driver=test_driver/perf_driver.dart `
  --target=integration_test/perf_test.dart

# 4. Ringkasan + grafik
dart run tool/perf_summary.dart
flutter test test/performance/profile_chart_test.dart
```

## 5. Prinsip yang dipegang

- Tidak ada angka yang diketik manual ke README; tabel disalin dari
  `docs/metrics/summary.md` hasil skrip.
- Setiap "0 hasil" grep disertai kontrol positif.
- Klaim yang tidak terukur (mis. "UI terasa lebih halus") tidak ditulis
  sebagai hasil.
- Commit dan push dilakukan pemilik repo, bukan AI.
