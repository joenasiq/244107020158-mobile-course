# Laporan Performa — Minggu 11

Optimasi project `week5_offline_notes` (basis Minggu 10: notes + sync +
search + settings + chat AI). Semua angka di bawah berasal dari file
mentah `docs/metrics/` dan dihitung ulang oleh `tool/perf_summary.dart`.

- **Perangkat**: emulator Android `sdk gphone64 x86 64` (Pixel_7, API 33, x86_64)
- **Mode**: `--profile`
- **Data**: 1.000 catatan seed deterministik
- **Repetisi**: 3 run per fase, dibandingkan **median**
- **Skenario**: identik before/after (lihat `docs/performance-findings.md` §1)

## 1. Ringkasan hasil

| Metrik | Before (median) | After (median) | Delta | Arah |
|---|---:|---:|---:|---|
| `frame_count` | 512 | 514 | +2 | info |
| `average_frame_build_time_millis` | 0,665 | 0,747 | +0,082 | **naik** |
| `90th_percentile_frame_build_time_millis` | 0,721 | 0,798 | +0,077 | naik |
| `99th_percentile_frame_build_time_millis` | 6,528 | 7,421 | +0,893 | naik |
| `worst_frame_build_time_millis` | 53,985 | 71,173 | +17,188 | naik |
| `missed_frame_build_budget_count` | 2 | 2 | 0 | **sama** |
| `average_frame_rasterizer_time_millis` | 6,186 | 6,028 | −0,158 | **turun** |
| `90th_percentile_frame_rasterizer_time_millis` | 16,287 | 16,263 | −0,024 | turun tipis |
| `worst_frame_rasterizer_time_millis` | 137,410 | 94,222 | −43,188 | **turun 31,4%** |
| `missed_frame_rasterizer_budget_count` | 56 | 59 | +3 | naik tipis |
| `new_gen_gc_count` | 38 | 24 | −14 | **turun 36,8%** |
| `old_gen_gc_count` | 8 | 6 | −2 | **turun 25,0%** |

Angka lengkap per run ada di `docs/metrics/summary.json` dan
`docs/metrics/summary.md`.

## 2. Cara membaca hasil ini (jujur)

**Build time tidak turun.** Rata-rata build naik 0,082 ms (12,3%).
Selisih ini **di bawah noise emulator**: sebaran antar-run sebelum
optimasi saja 0,584–1,865 ms. Karena itu saya **tidak** mengklaim
optimasi rebuild mempercepat frame. Yang berubah secara terukur dan
deterministik adalah **jumlah rebuild** (lihat §3).

**`missed_frame_build_budget_count` tetap 2.** Median sama persis.
Artinya jumlah frame yang melewati budget 16,67 ms di UI thread tidak
berubah. Ini konsisten dengan fakta bahwa baseline memang tidak
mengalami masalah di UI thread (rata-rata build 0,665 ms).

**Yang membaik dan bisa dipertanggungjawabkan:**

1. **Raster worst −31,4%** (137,4 → 94,2 ms). Ini penurunan terbesar,
   tetapi `missed_frame_rasterizer_budget_count` justru naik 3. Jadi
   puncak terburuk memendek sementara jumlah frame yang lewat budget
   sedikit bertambah — kemungkinan variasi termal emulator, bukan efek
   optimasi. Saya tidak mengklaim raster membaik secara sistematis.
2. **GC turun**: `new_gen_gc_count` 38 → 24 (−36,8%) dan
   `old_gen_gc_count` 8 → 6 (−25,0%). Ini masuk akal: lebih sedikit
   objek widget yang dibangun ulang per perubahan state berarti lebih
   sedikit alokasi jangka pendek.
3. **Rebuild root 1 → 0** untuk tiga halaman, dan **router tidak lagi
   dibuat ulang** (lihat §3). Ini bukti bilangan bulat, bukan kesan.
4. **Kebocoran controller 10 → 0** (lihat §3).

**Kesimpulan yang benar:** optimasi ini menghilangkan pekerjaan yang
mubazir (rebuild berlebih, alokasi ulang router, kebocoran controller),
tetapi **tidak** memperbaiki frame time pada emulator ini karena
bottleneck-nya bukan di situ. Menulis sebaliknya berarti menjual
placebo.

## 3. Bukti deterministik (tanpa emulator)

Diukur dengan `flutter test`, jadi bisa diulang siapa pun tanpa
perangkat.

### 3.1 Jumlah rebuild root per perubahan state

`test/performance/rebuild_probe_test.dart` memakai
`debugOnRebuildDirtyWidget` — menghitung elemen yang benar-benar
dibangun ulang setelah satu perubahan state.

| Probe | Before | After |
|---|---:|---:|
| `settings_posts_refresh` — refresh cache posts → rebuild `SettingsPage` | 1 | **0** |
| `notes_force_offline` — toggle offline → rebuild `NotesPage` | 1 | **0** |
| `chat_clear_messages` — hapus percakapan → rebuild `ChatPage` | 1 | **0** |
| `router_recreated_on_theme_change` — toggle tema → `GoRouter` baru? | **true** | **false** |

Sumber: `docs/metrics/rebuild_before.json`, `docs/metrics/rebuild_after.json`.

### 3.2 Kebocoran `TextEditingController`

`test/performance/controller_leak_test.dart` menghitung event
`ObjectCreated`/`ObjectDisposed` dari `FlutterMemoryAllocations` selama
5 siklus buka-tutup dialog.

| Fase | Dibuat | Di-dispose | Bocor |
|---|---:|---:|---:|
| Before | 10 | 0 | **10** |
| After | 10 | 10 | **0** |

Sumber: `docs/metrics/controller_leak_before.json`, `docs/metrics/controller_leak_after.json`.

## 4. Optimasi yang diterapkan dan alasannya

| # | Optimasi | File | Alasan (berbasis bukti) |
|---|---|---|---|
| 1 | `GoRouter` dibuat sekali di state, bukan di `build` | `lib/main.dart` | Probe membuktikan router dibuat ulang tiap toggle tema; itu membuang riwayat navigasi dan cache halaman |
| 2 | `SettingsPage` jadi `StatelessWidget`; tiap kartu `ConsumerWidget` + `select` | `lib/features/settings/presentation/pages/settings_page.dart` | Sebelumnya 5 provider ditonton di root; refresh cache posts membangun ulang form API key |
| 3 | `NotesPage` root `StatelessWidget`; tombol sync, banner, daftar dipisah | `lib/features/notes/presentation/pages/notes_page.dart` | Sebelumnya 4 provider ditonton di root; perubahan status sync/offline membangun ulang seluruh daftar |
| 4 | `ChatPage` root `StatelessWidget`; AppBar & body dipisah | `lib/features/chat/pages/chat_page.dart` | Sebelumnya `chatProvider` ditonton di root; setiap pesan membangun ulang AppBar + input |
| 5 | Dialog tambah catatan jadi `ConsumerStatefulWidget` yang `dispose()` controller | `lib/features/notes/presentation/pages/notes_page.dart` | Kebocoran 10 controller per 5 siklus terbukti terukur |

### Yang **sengaja tidak** dikerjakan

| Item | Alasan |
|---|---|
| Pagination / infinite scroll | Median `missed_frame_build_budget_count` = 2 dari ~512 frame; `ListView.builder`/`separated` sudah lazy. Pagination di sini adalah premature optimization dan berisiko meregresi 101 test |
| Optimasi gambar | Tidak ada satu pun `Image.`/`NetworkImage`/`CachedNetworkImage` di project (grep 0; kontrol positif `Icon(` > 0) |
| `RepaintBoundary` per item | `ListView` sudah `addRepaintBoundaries: true` secara default; menambah eksplisit hanya menambah lapisan |
| `const` massal | `flutter analyze` baseline 0 isu; tidak ada temuan `prefer_const_constructors` |
| Cache jaringan baru | Repository posts sudah cache-first + refresh sejak Minggu 10 |
| Klaim penurunan jank UI thread | Baseline sudah 0,665 ms rata-rata; tidak ada jank untuk diperbaiki |

## 5. Trade-off

- **Lebih banyak widget kecil** (5 kartu Pengaturan, 3 bagian Notes, 2
  bagian Chat). Biaya: struktur file lebih panjang dan satu lapisan
  `ConsumerWidget` ekstra. Manfaat: perubahan state lokal tidak
  menyentuh subtree besar. Untuk halaman sependek ini, biaya
  abstraksinya kecil dibanding penghematan rebuild.
- **`select` pada `AsyncValue`** membuat kode sedikit lebih verbose
  (`v.value ?? false`), tetapi mencegah rebuild saat transisi
  loading→data dengan nilai sama.
- **Tidak ada perubahan arsitektur** (repository/domain/notifier tetap).
  Ini disengaja: optimasi performa tidak boleh mengubah kontrak
  domain, dan 94 test lama harus tetap lulus tanpa diubah.

## 6. Verifikasi

```
flutter analyze
```
→ `No issues found!`

```
dart format --output=none --set-exit-if-changed .
```
→ `Formatted 53 files (0 changed)`

```
flutter test
```
→ `+101: All tests passed!` (94 test lama + 7 test performa baru)

Test performa baru:

| File | Test | Isi |
|---|---:|---|
| `test/performance/rebuild_probe_test.dart` | 4 | Hitung rebuild root + identitas router |
| `test/performance/controller_leak_test.dart` | 1 | Pasangan created/disposed controller |
| `test/performance/profile_chart_test.dart` | 2 | Render `before-profile.png` / `after-profile.png` |

## 7. Cara mereproduksi

```powershell
cd 11-week-11-performance-optimization/week5_offline_notes

# Gate kode
flutter analyze
dart format --output=none --set-exit-if-changed .
flutter test

# Profiling (butuh emulator Android; hasil menimpa docs/metrics/*)
flutter emulators --launch Pixel_7
$env:PERF_PHASE="before"; $env:PERF_RUN="1"
flutter drive --profile --no-dds -d emulator-5554 `
  --driver=test_driver/perf_driver.dart `
  --target=integration_test/perf_test.dart

# Ringkasan median + grafik
dart run tool/perf_summary.dart
flutter test test/performance/profile_chart_test.dart
```

Untuk membandingkan before/after, jalankan profiling pada commit
sebelum optimasi (salinan `10-week-10-ai-feature-integration`) lalu
pada commit setelahnya, dengan `PERF_PHASE` berbeda.

## 8. Ancaman terhadap validitas (threats to validity)

1. **Emulator, bukan perangkat fisik.** Angka absolut tidak mewakili
   HP nyata; rasterizer emulator berbasis perangkat lunak. Yang valid
   adalah perbandingan relatif dan hitungan rebuild/leak.
2. **Noise antar-run besar.** Build time sebelum optimasi saja berkisar
   0,584–1,865 ms. Karena itu klaim frame time sengaja dibuat
   konservatif; median dipakai, run 1 (cold start) tetap dilampirkan.
3. **Skenario sintetis.** 1.000 catatan deterministik, tanpa gambar dan
   tanpa jaringan nyata. Beban dunia nyata bisa berbeda.
4. **Grafik bukan screenshot DevTools.** `before-profile.png` dan
   `after-profile.png` digambar dari `FrameTiming` mentah yang sama,
   karena screenshot DevTools tidak dapat diverifikasi mesin. Label itu
   tercetak di dalam gambar.
5. **Pengaruh urutan run.** Profiling after dijalankan setelah before
   pada emulator yang sama dalam satu sesi; kondisi termal/cache bisa
   berbeda.
