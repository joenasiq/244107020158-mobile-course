# Temuan Profiling — Minggu 11

Dokumen ini mencatat **apa yang benar-benar terukur**, bukan apa yang
"seharusnya" terjadi. Semua angka berasal dari file mentah di
`docs/metrics/` yang dihasilkan oleh harness di
`week5_offline_notes/integration_test/perf_test.dart` +
`test_driver/perf_driver.dart`.

## 1. Cara pengukuran

| Aspek | Nilai |
|---|---|
| Perangkat | emulator Android `sdk gphone64 x86 64` (Pixel_7, API 33, x86_64) |
| Mode | `--profile` (bukan debug, bukan release) |
| Perintah | `flutter drive --profile --no-dds -d emulator-5554 --driver=test_driver/perf_driver.dart --target=integration_test/perf_test.dart` |
| Data seed | 1.000 catatan sintetis (deterministik, timestamp linear) |
| Skenario | muat daftar → scroll cepat 3× bawah + 2× atas → buka detail → kembali → pull-to-refresh → buka-tutup dialog tambah 5× → tab Pengaturan → tab Chat → tab Catatan |
| Repetisi | 3 run per fase; angka yang dipakai = **median** |
| Sumber metrik frame | `IntegrationTestWidgetsFlutterBinding.watchPerformance()` → `FrameTimingSummarizer` (data asli engine) |

Skenario **tidak diubah** antara fase before dan after. Kalau skenario
berubah, perbandingan tidak lagi apel-ke-apel.

## 2. Baseline (median 3 run, kode sebelum optimasi)

| Metrik | Median | Run 1 | Run 2 | Run 3 |
|---|---:|---:|---:|---:|
| `frame_count` | 512 | 498 | 512 | 515 |
| `average_frame_build_time_millis` | 0,665 | 1,865 | 0,665 | 0,584 |
| `90th_percentile_frame_build_time_millis` | 0,721 | 1,713 | 0,721 | 0,657 |
| `99th_percentile_frame_build_time_millis` | 6,528 | 30,307 | 6,367 | 6,528 |
| `worst_frame_build_time_millis` | 53,985 | 120,353 | 53,985 | 17,193 |
| `missed_frame_build_budget_count` | 2 | 13 | 2 | 1 |
| `average_frame_rasterizer_time_millis` | 6,186 | 15,376 | 6,186 | 5,183 |
| `90th_percentile_frame_rasterizer_time_millis` | 16,287 | 24,345 | 16,287 | 15,529 |
| `worst_frame_rasterizer_time_millis` | 137,410 | 869,777 | 137,410 | 38,498 |
| `missed_frame_rasterizer_budget_count` | 56 | 132 | 56 | 44 |
| `new_gen_gc_count` | 38 | 38 | 38 | 22 |
| `old_gen_gc_count` | 8 | 10 | 8 | 6 |

Catatan penting: **run 1 selalu paling berat** karena masih ada biaya
cold start (kompilasi shader, JIT profile warmup, cache kosong). Karena
itu median dipakai, bukan run 1. Angka run 1 tetap dilampirkan agar
tidak ada data yang disembunyikan.

## 3. Temuan

### Temuan 1 — Halaman menonton provider terlalu lebar (rebuild berlebih)

**Bukti kode (kondisi sebelum, `10-week-10-ai-feature-integration/`):**

- `lib/features/settings/presentation/pages/settings_page.dart:22-26`
  menonton 5 provider di `build` root: `darkModeProvider`,
  `forceOfflineProvider`, `lastOpenedProvider`, `postsCacheProvider`,
  `hasApiKeyProvider`.
- `lib/features/notes/presentation/pages/notes_page.dart:22-25`
  menonton 4 provider di root, termasuk `syncProvider` yang berubah
  setiap sinkronisasi.
- `lib/features/chat/pages/chat_page.dart:25-28` menonton 4 provider di
  root, termasuk `chatProvider` yang berubah pada **setiap** pesan.

**Bukti terukur** (`docs/metrics/rebuild_before.json`): satu perubahan
state kecil membangun ulang seluruh halaman.

| Probe | Before | After |
|---|---:|---:|
| `settings_posts_refresh` (refresh cache posts → rebuild `SettingsPage`) | 1 | 0 |
| `notes_force_offline` (toggle offline → rebuild `NotesPage`) | 1 | 0 |
| `chat_clear_messages` (hapus chat → rebuild `ChatPage`) | 1 | 0 |

Artinya: pada baseline, menekan satu tombol di AppBar membangun ulang
seluruh isi halaman beserta form API key / daftar catatan. Setelah
dipecah, rebuild root menjadi 0 dan hanya widget kecil yang berubah.

### Temuan 2 — `GoRouter` dibuat ulang setiap `build`

**Bukti kode:** `lib/main.dart:50` — `routerConfig: widget.router ?? createAppRouter()`.

Karena `MyApp` menonton `darkModeProvider`, setiap toggle tema memanggil
`createAppRouter()` lagi. Router baru = riwayat navigasi, cache halaman,
dan listener rute dibuang.

**Bukti terukur** (`docs/metrics/rebuild_*.json`, probe
`router_recreated_on_theme_change`):

| Fase | Router dibuat ulang saat tema berubah? |
|---|---|
| Before | **true** |
| After | **false** |

### Temuan 3 — Kebocoran `TextEditingController` di dialog tambah catatan

**Bukti kode:** `lib/features/notes/presentation/pages/notes_page.dart:113-115`
— dua `TextEditingController` dibuat di dalam `_showAddDialog()` dan
tidak pernah di-`dispose()`.

**Bukti terukur** (`docs/metrics/controller_leak_*.json`), 5 siklus
buka-tutup dialog:

| Fase | Dibuat | Di-dispose | Bocor |
|---|---:|---:|---:|
| Before | 10 | 0 | **10** |
| After | 10 | 10 | **0** |

Kenapa dihitung lewat `FlutterMemoryAllocations`, bukan `leak_tracker`:
controller yang referensinya sudah hilang akan di-GC, sehingga
"lupa dispose" bisa lolos dari pemeriksaan objek-hidup. Menghitung
pasangan *created/disposed* menangkap kebocoran secara pasti tanpa
bergantung pada waktu GC.

### Temuan 4 — Jank baseline didominasi Raster Thread, bukan UI Thread

**Bukti terukur:** median `missed_frame_rasterizer_budget_count` = **56**,
sedangkan median `missed_frame_build_budget_count` = **2**. Rata-rata
build hanya 0,665 ms (jauh di bawah budget 16,67 ms), tetapi
`worst_frame_rasterizer_time_millis` mencapai 137–870 ms pada frame
pertama.

**Interpretasi jujur:** pada emulator x86_64 dengan rasterizer perangkat
lunak, beban terberat ada di komposisi/rasterisasi, bukan di `build()`.
Karena itu optimasi rebuild pada Temuan 1–3 **tidak diklaim** menurunkan
jank raster; yang diklaim adalah penurunan jumlah rebuild dan
kebocoran. Klaim frame time after/before dibaca apa adanya di
`docs/performance-report.md`.

## 4. Yang diperiksa dan **tidak** dijadikan temuan

| Kandidat | Hasil pemeriksaan | Keputusan |
|---|---|---|
| Optimasi gambar | Tidak ada `Image.`/`NetworkImage`/`CachedNetworkImage` di project (grep 0, kontrol positif `Icon(` > 0) | Tidak berlaku |
| `RepaintBoundary` per item | `ListView` sudah `addRepaintBoundaries: true` secara default | Tidak ditambahkan (redundan) |
| `const` massal | `flutter analyze` baseline 0 isu; `const` sudah rapi | Tidak ada pekerjaan berarti |
| Pagination | 1.000 catatan, `ListView.builder`/`separated` sudah lazy; median `missed_frame_build_budget_count` = 2 | Tidak diterapkan — premature optimization, lihat report |
| Cache jaringan | Repository posts sudah cache-first + refresh | Sudah ada, tidak diklaim baru |

## 5. Keterbatasan

- Emulator bukan perangkat fisik: angka absolut tidak mewakili HP nyata;
  yang bermakna adalah perbandingan relatif dan hitungan rebuild/leak
  yang deterministik.
- Grafik di `screenshots/before-profile.png` dan `after-profile.png`
  **bukan** screenshot DevTools. Grafik digambar dari `FrameTiming`
  mentah yang sama, karena screenshot DevTools tidak dapat diverifikasi
  mesin.
- Memori dilaporkan sebagai RSS kasar (`ProcessInfo.currentRss`), bukan
  heap snapshot Dart. Metrik heap yang tersedia dan dilaporkan adalah
  `new_gen_gc_count` / `old_gen_gc_count` dari `FrameTimingSummarizer`.
