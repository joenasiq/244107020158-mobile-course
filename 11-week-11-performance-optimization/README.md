# Minggu 11 — Performance Optimization

Optimasi performa project `week5_offline_notes` (basis Minggu 10) dengan
pendekatan **measure-first**: profil dulu, perbaiki yang terbukti,
lalu profil ulang.

- **Project**: [`week5_offline_notes/`](week5_offline_notes/) — aplikasi catatan offline-first + asisten AI
- **Perangkat ukur**: emulator Android `Pixel_7` (x86_64, API 33)
- **Mode**: `--profile`
- **Data**: 1.000 catatan seed deterministik
- **Repetisi**: 3 run per fase, dibandingkan **median**

## Ringkasan

Lima optimasi diterapkan, semuanya dipilih karena ada bukti terukur —
bukan karena ada di checklist codelab:

| # | Optimasi | Bukti before → after |
|---|---|---|
| 1 | `GoRouter` dibuat sekali, bukan tiap `build` | router dibuat ulang saat ganti tema: **true → false** |
| 2 | `SettingsPage` dipecah jadi kartu `ConsumerWidget` + `select` | rebuild root: **1 → 0** |
| 3 | `NotesPage` dipecah (tombol sync, banner, daftar) | rebuild root: **1 → 0** |
| 4 | `ChatPage` dipecah (AppBar tidak ikut rebuild tiap pesan) | rebuild root: **1 → 0** |
| 5 | Dialog tambah catatan `dispose()` dua `TextEditingController` | controller bocor: **10 → 0** |

Empat hal **sengaja tidak** dikerjakan karena datanya tidak mendukung:
pagination, optimasi gambar, `RepaintBoundary` per item, dan `const`
massal. Alasannya ada di
[`docs/performance-report.md`](docs/performance-report.md) §4.

## Metrik profiling

Median 3 run. Tabel ini disalin dari `docs/metrics/summary.md` yang
dihasilkan `dart run tool/perf_summary.dart`.

| Metrik | Before | After | Delta |
|---|---:|---:|---:|
| `frame_count` | 512 | 514 | +2 |
| `average_frame_build_time_millis` | 0,665 | 0,747 | +0,082 |
| `90th_percentile_frame_build_time_millis` | 0,721 | 0,798 | +0,077 |
| `99th_percentile_frame_build_time_millis` | 6,528 | 7,421 | +0,893 |
| `worst_frame_build_time_millis` | 53,985 | 71,173 | +17,188 |
| `missed_frame_build_budget_count` | 2 | 2 | 0 |
| `average_frame_rasterizer_time_millis` | 6,186 | 6,028 | −0,158 |
| `90th_percentile_frame_rasterizer_time_millis` | 16,287 | 16,263 | −0,024 |
| `worst_frame_rasterizer_time_millis` | 137,410 | 94,222 | −43,188 |
| `missed_frame_rasterizer_budget_count` | 56 | 59 | +3 |
| `new_gen_gc_count` | 38 | 24 | −14 |
| `old_gen_gc_count` | 8 | 6 | −2 |

### Membaca tabel ini dengan jujur

**Frame build time tidak turun.** Rata-rata naik 0,082 ms — jauh di
dalam sebaran antar-run baseline (0,584–1,865 ms). `missed_frame_build_budget_count`
tetap 2. Jadi optimasi ini **tidak diklaim** mempercepat frame.

Yang benar-benar berubah dan bisa dipertanggungjawabkan:

- **Rebuild root 1 → 0** untuk tiga halaman (bukti bilangan bulat).
- **Router tidak lagi dibuat ulang** saat tema berubah.
- **Kebocoran controller 10 → 0** per 5 siklus dialog.
- **GC turun** 36,8% (new gen) dan 25,0% (old gen) — konsisten dengan
  lebih sedikit objek widget yang dialokasikan ulang.

Raster worst turun 31,4%, tetapi `missed_frame_rasterizer_budget_count`
justru naik 3; saya perlakukan itu sebagai variasi emulator, bukan
kemenangan.

## Bukti deterministik (bisa diulang tanpa emulator)

```
flutter test test/performance/rebuild_probe_test.dart
flutter test test/performance/controller_leak_test.dart
```

| Probe | Before | After |
|---|---:|---:|
| `settings_posts_refresh` | 1 | **0** |
| `notes_force_offline` | 1 | **0** |
| `chat_clear_messages` | 1 | **0** |
| `router_recreated_on_theme_change` | true | **false** |
| `controllers_created` / `controllers_disposed` | 10 / 0 | 10 / 10 |

Sumber mentah: `docs/metrics/rebuild_before.json`,
`rebuild_after.json`, `controller_leak_before.json`,
`controller_leak_after.json`.

## Gate kode (apa adanya)

```
$ flutter analyze
Analyzing week5_offline_notes...
No issues found! (ran in 3.9s)
```

```
$ dart format --output=none --set-exit-if-changed .
Formatted 53 files (0 changed) in 0.25 seconds.
```

```
$ flutter test
00:20 +101: All tests passed!
```

101 test = 94 test lama (tanpa satu pun diubah) + 7 test performa baru:

| File | Test |
|---|---:|
| `test/performance/rebuild_probe_test.dart` | 4 |
| `test/performance/controller_leak_test.dart` | 1 |
| `test/performance/profile_chart_test.dart` | 2 |

## Bukti grafik

| File | Dimensi | Ukuran | SHA-256 |
|---|---:|---:|---|
| `screenshots/before-profile.png` | 2400×1400 | 74.309 B | `83F8C44FAFB49B0F0F6DAD97ED1477497EAE53A2CBCAC440328BF36CD84945E0` |
| `screenshots/after-profile.png` | 2400×1400 | 56.451 B | `335079FF6028EA27155E35651F75DB5BD760DA6E41EF14E9EE88B23E05FC8DB6` |

**Penting — ini bukan screenshot DevTools.** Kedua PNG digambar oleh
`test/performance/profile_chart_test.dart` dari data `FrameTiming`
mentah yang sama yang direkam `flutter drive --profile`. Alasannya:
screenshot DevTools tidak bisa diverifikasi mesin, sedangkan portofolio
ini harus bisa dijalankan ulang. Label itu juga tercetak di dalam
gambar. Yang dibuktikan test: file ter-render, berukuran > 1 KB, dan
berdimensi 2400×1400 — bukan "kelihatan bagus".

## Struktur

```
11-week-11-performance-optimization/
├── README.md
├── docs/
│   ├── performance-findings.md     # temuan profiling + bukti kode/angka
│   ├── performance-report.md       # laporan lengkap + trade-off + validitas
│   ├── ai-log.md                   # prompt, saran AI, terima/tolak, kesalahan
│   └── metrics/                    # data mentah (JSON) + summary.md
├── screenshots/
│   ├── before-profile.png
│   ├── after-profile.png
│   └── (16 screenshot UI hasil test lama)
└── week5_offline_notes/
    ├── lib/                        # kode aplikasi (5 file dioptimasi)
    ├── test/performance/           # 3 file test performa
    ├── integration_test/perf_test.dart
    ├── test_driver/perf_driver.dart
    └── tool/perf_summary.dart
```

## Cara mereproduksi

```powershell
cd 11-week-11-performance-optimization/week5_offline_notes

# 1. Gate kode (tanpa emulator)
flutter pub get
flutter analyze
dart format --output=none --set-exit-if-changed .
flutter test

# 2. Profiling (butuh emulator Android)
flutter emulators --launch Pixel_7
$env:PERF_PHASE="before"; $env:PERF_RUN="1"
flutter drive --profile --no-dds -d emulator-5554 `
  --driver=test_driver/perf_driver.dart `
  --target=integration_test/perf_test.dart

# 3. Ringkasan median + grafik
dart run tool/perf_summary.dart
flutter test test/performance/profile_chart_test.dart
```

Skenario di `integration_test/perf_test.dart` sengaja dibekukan: kalau
diubah, perbandingan before/after tidak lagi apel-ke-apel.

## Refleksi

**1. Optimasi mana yang paling berdampak?**

Yang paling jelas dampaknya bukan frame time, melainkan **kebocoran
`TextEditingController`** dan **pembuatan ulang `GoRouter`**. Keduanya
bug nyata: yang pertama membocorkan memori setiap kali dialog dibuka,
yang kedua membuang seluruh riwayat navigasi setiap kali tema berganti.
Rebuild berlebih memang mubazir, tetapi pada 1.000 catatan dampaknya
kecil (0,665 ms rata-rata, 2 frame lewat budget). Jadi dampak terbesar
ada pada hal yang *salah*, bukan pada angka yang *lambat*.

**2. Bagaimana memastikan ini bukan placebo?**

Karena klaim utamanya adalah bilangan bulat yang dihitung mesin, bukan
kesan: 1 → 0 rebuild, true → false pembuatan router, 10 → 0 controller
bocor. Ketiganya diuji ulang dengan `flutter test` tanpa emulator.
Untuk frame time, saya justru **menolak** mengklaim perbaikan karena
angkanya bergerak di dalam noise (bahkan sedikit naik). Menolak klaim
yang tidak didukung data adalah bagian dari verifikasi.

**3. Apa trade-off-nya?**

Halaman jadi terdiri dari lebih banyak widget kecil. Struktur file
bertambah panjang dan ada satu lapisan `ConsumerWidget` ekstra per
kartu/bagian. Untuk halaman sependek ini biayanya kecil, tetapi kalau
diterapkan berlebihan pola ini bisa membuat kode sulit diikuti. Saya
juga tidak menyentuh arsitektur (repository/domain/notifier) karena
optimasi performa tidak boleh mengubah kontrak domain — dan 94 test
lama harus tetap lulus tanpa diubah.

**4. Kapan optimasi prematur harus dihindari?**

Pagination adalah contoh konkretnya. Dengan 1.000 catatan,
`ListView.builder`/`separated` sudah lazy, dan hanya 2 dari ~512 frame
melewati budget build. Menambahkan pagination berarti menambah state,
kompleksitas repository, dan risiko regresi 101 test demi masalah yang
belum terbukti ada. Hal yang sama berlaku untuk optimasi gambar (tidak
ada gambar), `RepaintBoundary` per item (ListView sudah memasangnya),
dan `const` massal (analyze sudah 0 isu). Aturannya: ukur dulu, lalu
perbaiki hanya yang muncul di data.

## Batasan

1. **Emulator, bukan perangkat fisik.** Rasterizer emulator berbasis
   perangkat lunak; angka absolut tidak mewakili HP nyata. Yang valid
   adalah perbandingan relatif dan hitungan rebuild/leak.
2. **Noise antar-run besar.** Run 1 selalu paling berat (cold start);
   karena itu median dipakai, dan run 1 tetap dilampirkan.
3. **Skenario sintetis.** 1.000 catatan deterministik, tanpa gambar dan
   tanpa jaringan nyata.
4. **Grafik bukan screenshot DevTools** — lihat bagian Bukti grafik.
5. **Tidak ada verifikasi visual** oleh pembuat dokumen ini; yang
   dibuktikan hanya bahwa PNG ter-render (test hijau, hash, dimensi,
   ukuran).

## Dokumen terkait

- [`docs/performance-findings.md`](docs/performance-findings.md) — temuan + bukti kode/angka
- [`docs/performance-report.md`](docs/performance-report.md) — laporan lengkap
- [`docs/ai-log.md`](docs/ai-log.md) — prompt, saran AI, keputusan, kesalahan yang diperbaiki
- [`docs/metrics/summary.md`](docs/metrics/summary.md) — tabel metrik hasil skrip
