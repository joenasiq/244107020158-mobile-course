# Minggu 12 — Testing & Quality Assurance

Pengujian perilaku project `week5_offline_notes` (basis Minggu 11) dari
lapisan logika sampai alur aplikasi di emulator. Fokusnya bukan mengejar
jumlah test, tetapi **test yang gagal ketika fitur rusak** — dibuktikan
dengan tiga bug nyata yang merah sebelum diperbaiki dan hijau sesudahnya.

- **Project**: [`week5_offline_notes/`](week5_offline_notes/) — catatan offline-first + asisten AI
- **Basis**: salinan `11-week-11-performance-optimization/week5_offline_notes` (101 test hijau)
- **Perangkat integrasi**: emulator Android `Pixel_7` (`emulator-5554`)
- **Hasil akhir**: **124 test** (`flutter test`) + **1 integration test** di emulator

## Materi yang dipelajari (ringkas)

| Topik | Inti |
|---|---|
| Piramida pengujian | Unit (logika, cepat) → Widget (UI tanpa perangkat) → Integrasi (alur utuh di perangkat) |
| Kode mudah diuji | Pisahkan widget dari repository; suntikkan lewat abstraksi/konstruktor |
| Unit test | `test()`, `group()`, Arrange–Act–Assert; wajib ada kasus tepi dan kegagalan |
| Fake repository | `implements` kontrak domain; mensimulasikan sukses **dan** error tanpa jaringan |
| Widget test | `pumpWidget`, `find`, `enterText`, `tap`, `pumpAndSettle`; `Key` bila finder teks tidak stabil |
| Integration test | `integration_test`, binding, dijalankan di emulator/perangkat |
| Regresi | Test harus **gagal sebelum** perbaikan dan **lulus sesudahnya** |
| Coverage | `flutter test --coverage`; petunjuk, bukan target angka |

Tujuan pembelajaran codelab: memilih jenis test yang tepat, menulis unit
test untuk logika dan kasus tepi, menguji tampilan/interaksi widget,
memisahkan dependensi dengan fake, menjalankan integration test, dan
memakai coverage sebagai bahan evaluasi.

## Skenario yang diuji (≥3, termasuk kasus tepi dan kegagalan)

| # | Jenis | Skenario | Test | Hasil |
|---|---|---|---|---|
| 1 | Unit | Judul kosong / spasi / tab / newline ditolak; judul teks diterima | `test/note_validation_test.dart` (8 test) | ✅ |
| 2 | Unit | `addNote` menolak judul spasi **dan tidak menulis ke repository** | `notes_notifier_test.dart` — *menolak judul…* | ✅ |
| 3 | Unit | **Kegagalan tulis** (`addNote`/`deleteNote` mengembalikan `Failure`) dilempar ke pemanggil | `notes_notifier_test.dart` — 2 test | ✅ |
| 4 | Unit | Hasil pencarian **ikut segar** setelah tambah/hapus saat query aktif | `notes_notifier_test.dart` — 2 test | ✅ |
| 5 | Widget | Empty state, daftar, dan navigasi ke detail | `notes_page_test.dart` — 3 test | ✅ |
| 6 | Widget | **Input tidak valid**: judul spasi → pesan error, dialog tetap terbuka, tidak tersimpan | `notes_page_test.dart` — *judul spasi ditolak…* | ✅ |
| 7 | Widget | **Kegagalan simpan** → SnackBar tampil, dialog tetap terbuka | `notes_page_test.dart` — *kegagalan simpan…* | ✅ |
| 8 | Widget | **Pemulihan error**: tombol "Coba lagi" memuat ulang daftar | `notes_page_test.dart` — *Coba lagi…* | ✅ |
| 9 | Widget | Regresi: query aktif + tambah catatan → hasil pencarian segar | `notes_page_test.dart` — *hasil pencarian…* | ✅ |
| 10 | Integrasi | Empty state → tambah → detail → kembali → cari → hasil kosong | `integration_test/app_test.dart` | ✅ di emulator |

## Tiga bug nyata: merah → hijau

Ketiga bug ditemukan saat membaca kode untuk merancang test, lalu
dibuktikan dengan menjalankan test yang sama pada **kode pra-perbaikan**
(salinan Week 11 di folder sementara di luar repo). Log lengkap:
[`docs/evidence/red-before-fix.txt`](docs/evidence/red-before-fix.txt)
(**13 lulus, 10 gagal**), lalu hijau di
[`docs/evidence/gate-final.txt`](docs/evidence/gate-final.txt).

| # | Bug | Perilaku lama | Perbaikan | Bukti merah |
|---|---|---|---|---|
| A | Judul kosong/spasi | Dialog **menutup diam-diam** tanpa menyimpan dan tanpa pesan; user mengira tersimpan | `isValidNoteTitle` + `noteTitleError`; dialog menampilkan pesan dan tetap terbuka | `Found 0 widgets with text "Judul tidak boleh kosong"` |
| B | Kegagalan simpan/hapus ditelan | Repository mengembalikan `Failure`, notifier mengabaikannya → UI tampak sukses padahal data tidak berubah | Notifier melempar `Failure`; dialog menampilkan SnackBar dan tidak menutup; hapus juga memberi pesan | `Expected: throws <Instance of 'LocalFailure'>` / `Actual: … emitted <null>` |
| C | Hasil pencarian basi | `SearchedNotesNotifier` hanya menonton `notesProvider` saat query kosong; tambah/hapus saat mencari tidak terlihat sampai query diubah | `ref.watch(notesProvider)` dipindah ke kedua cabang | `Expected: contains 'Belajar Flutter'` / `Actual: []` dan `length 2` vs `1` |

Perbaikan tambahan yang ikut dijaga test: judul/isi **di-trim** di
notifier, sehingga pemanggil non-UI tidak bisa menyimpan spasi berlebih.
Ini perubahan perilaku kecil dan sengaja, bukan efek samping tak teruji.

## Fake repository

`test/fakes.dart` sudah menyediakan `FakeNoteRepository`,
`FakePostRepository`, dan `FakePrefsRepository` yang
**mengimplementasikan kontrak domain** (bukan mewarisi implementasi
SQLite/Dio). Pola yang sama dipakai test baru:

| Fake | Perilaku yang dikendalikan |
|---|---|
| `FakeNoteRepository` | Data sukses di memori, `throwError`, `fetchDelay` |
| `_WriteFailRepository` | Baca normal, tulis selalu `LocalFailure` |
| `_ReadOnlyRepository` | Baca normal, `addNote` selalu gagal |
| `_FlakyNoteRepository` | Kegagalan baca bisa diubah saat test berjalan (uji "Coba lagi") |

Konsistensi yang didapat: tidak ada SQLite/jaringan/secure storage di
unit & widget test, tidak ada data bersama antar-test, dan jalur error
bisa diuji tanpa memalsukan server.

## Test yang dijalankan

| Kelompok | Jumlah | Keterangan |
|---|---:|---|
| Test lama (Week 5–11) | 101 | **Tidak satu pun diubah** — jaring pengaman regresi |
| `test/note_validation_test.dart` | 8 | Unit validasi judul |
| `test/features/notes/notes_notifier_test.dart` | 7 | Unit notifier: sukses, kasus tepi, failure, pencarian |
| `test/features/notes/notes_page_test.dart` | 8 | Widget: empty, daftar, input invalid, error, retry, regresi, navigasi |
| **Total `flutter test`** | **124** | Semua hijau |
| `integration_test/app_test.dart` | 1 | Alur utama di emulator |

## Gate kode (apa adanya)

```
$ flutter analyze
Analyzing week5_offline_notes...
No issues found! (ran in 5.0s)
```

```
$ dart format --output=none --set-exit-if-changed .
Formatted 59 files (0 changed) in 0.37 seconds.
```

```
$ flutter test
00:27 +124: All tests passed!
```

```
$ flutter test integration_test/app_test.dart -d emulator-5554
Running Gradle task 'assembleDebug'...                            150.2s
√ Built build\app\outputs\flutter-apk\app-debug.apk
Installing build\app\outputs\flutter-apk\app-debug.apk...        2,923ms
00:00 +0: alur utama: tambah → detail → cari catatan
00:18 +1: (tearDownAll)
00:19 +1: All tests passed!
```

Baris Gradle di atas adalah keluaran build, bukan bagian test. Log utuh:
[`docs/evidence/integration-test.txt`](docs/evidence/integration-test.txt).

## Coverage

Perintah: `flutter test --coverage`, lalu
`dart run tool/coverage_summary.dart`. Laporan lengkap:
[`docs/coverage.md`](docs/coverage.md) (data mesin:
`docs/metrics/coverage.json`).

| Metrik | Nilai |
|---|---:|
| Baris dieksekusi | 815 |
| Baris terukur | 1.097 |
| Persentase | **74,29%** |
| File dengan data | 35 |

**Cara membaca dengan jujur:**

- Angka ini **petunjuk**, bukan target. Test yang salah tetap bisa
  menyentuh semua baris tanpa memeriksa apa pun.
- Enam file **0%** adalah lapisan data yang sengaja diganti fake di unit
  test: `db.dart`, `note_repository_impl.dart`, `prefs_repository_impl.dart`,
  `dio_client.dart`, `post_model.dart`, `post_repository_impl.dart`.
  Jalur SQLite nyatanya diuji `integration_test/app_test.dart` di
  emulator, tetapi **coverage integration tidak digabung** ke `lcov`
  (lihat temuan terbuka #1).
- File aturan/validasi yang menjadi inti Minggu 12 mencapai 100%:
  `core/note_validation.dart`, `note_model.dart`, `note_tile.dart`,
  `search_bar.dart`, dan seluruh use case domain.
- `notes_page.dart` 83,9% dan `notes_providers.dart` 70,0%; sisanya
  cabang UI/langka (mis. SnackBar sinkronisasi) yang tidak semua diberi
  test baru.

## Temuan yang belum terselesaikan

1. **Coverage integration belum digabung.** `flutter test --coverage`
   hanya mengukur test host (unit/widget). `note_repository_impl.dart`
   dan `db.dart` tampil 0% meskipun dijalankan di emulator. Solusi
   berikutnya: rekam coverage saat `flutter drive` lalu gabungkan dengan
   `lcov`, atau pakai `coverage` package untuk merge dua file `.info`.
2. **SnackBar kegagalan hapus belum diuji di level widget.** Notifier
   sudah diuji melempar `Failure`, dan kode UI menampilkannya, tetapi
   belum ada widget test yang menekan ikon hapus pada repository gagal.
3. **`SnackBar` hasil sinkronisasi** (sukses/offline) belum punya test
   baru; perilakunya hanya terjaga oleh test lama `sync_test.dart` di
   level use case.
4. **Pencarian belum menguji karakter non-ASCII/diakritik.** Yang diuji
   baru case-insensitive ASCII; belum ada keputusan produk untuk
   pencarian "café" vs "cafe".
5. **`main.dart` 81,3%.** Entry point `main()` tidak dijalankan di unit
   test; yang diuji adalah widget `MyApp` lewat test lain dan emulator.

## Struktur

```
12-week-12-testing-quality-assurance/
├── README.md
├── docs/
│   ├── ai-log.md                   # prompt, saran AI, terima/tolak, kesalahan
│   ├── coverage.md                 # tabel coverage dari skrip
│   ├── screenshots-manifest.txt    # hash + dimensi + ukuran 18 PNG
│   ├── evidence/
│   │   ├── red-before-fix.txt      # 10 test gagal di kode pra-perbaikan
│   │   ├── gate-final.txt          # analyze + format + test (hijau)
│   │   ├── integration-test.txt    # output emulator apa adanya
│   │   ├── legacy-unchanged.txt    # hash: 101 test lama & lib lain identik
│   │   └── test-coverage-run.txt   # output `flutter test --coverage`
│   └── metrics/                    # metrik Week 11 + coverage.json
├── screenshots/                    # 16 screenshot UI + 2 grafik performa
└── week5_offline_notes/
    ├── lib/core/note_validation.dart          # BARU: aturan judul (murni)
    ├── lib/features/notes/...                 # diperbaiki (validasi, failure, search)
    ├── test/note_validation_test.dart         # BARU
    ├── test/features/notes/notes_notifier_test.dart  # BARU
    ├── test/features/notes/notes_page_test.dart      # BARU
    ├── integration_test/app_test.dart         # BARU: alur utama
    └── tool/coverage_summary.dart             # BARU: lcov → docs
```

## Cara mereproduksi

```powershell
cd 12-week-12-testing-quality-assurance/week5_offline_notes

# 1. Gate tanpa emulator
flutter pub get
flutter analyze
dart format --output=none --set-exit-if-changed .
flutter test

# 2. Coverage + ringkasan
flutter test --coverage
dart run tool/coverage_summary.dart

# 3. Integration test (emulator harus aktif)
flutter emulators --launch Pixel_7
flutter test integration_test/app_test.dart -d emulator-5554
```

Catatan: `flutter test integration_test/...` membuat folder `build/`
berisi transform Android. Folder itu di-ignore Git dan dihapus setelah
pengukuran; kalau `dart format .` gagal dengan `PathNotFoundException`,
hapus `build/` lebih dulu (penyebabnya path transform yang rusak, bukan
kode Dart).

## Refleksi

**1. Bug apa yang paling mungkin terlewat tanpa pengujian yang saya tulis?**

Bug **B** (failure ditelan). Secara visual aplikasi tampak normal: dialog
menutup, daftar tidak berubah, tidak ada pesan. Tanpa test yang memaksa
repository mengembalikan `Failure`, tidak ada sinyal apa pun bahwa data
hilang. Bug **A** juga berbahaya karena mengubah ekspektasi user (dialog
menutup = tersimpan), sedangkan bug **C** hanya muncul pada kombinasi
"query aktif + mutasi" yang jarang dicoba manual. Ketiganya lolos dari
101 test lama karena test lama menguji happy path use case, bukan
interaksi UI + kegagalan repository.

**2. Bagian mana yang perlu fake, dan bagaimana fake itu membuat pengujian lebih konsisten?**

Semua akses data: `NoteRepository` (SQLite), `PostRepository` (Dio/cache),
`PrefsRepository` (SharedPreferences), dan `AiService` (jaringan).
Fake membuat test tidak bergantung pada isi database perangkat, urutan
test, koneksi internet, atau kuota API. Kegagalan bisa dipicu **tepat
pada operasi yang diuji** (tulis gagal, baca gagal, gagal lalu pulih)
tanpa mematikan jaringan sungguhan. Efeknya, test bisa dijalankan
berulang dengan hasil sama dan pesan kegagalan menunjuk ke perilaku,
bukan ke lingkungan.

**3. Apa perbedaan nilai pengujian widget dan integrasi pada fitur ini?**

Widget test membuktikan **interaksi dan umpan balik UI** dengan cepat:
pesan validasi muncul, dialog tidak menutup saat gagal, tombol "Coba
lagi" memulihkan daftar. Ia berjalan di host tanpa emulator sehingga
cocok untuk regresi sehari-hari. Integration test membuktikan **semua
lapisan benar-benar tersambung** di perangkat: SQLite asli menyimpan,
router asli membuka detail, dan pencarian membaca data yang baru
ditulis. Integrasi lebih lambat dan lebih rapuh terhadap lingkungan,
jadi porsinya satu alur utama — bukan menggantikan widget test.

## Batasan

1. **Emulator, bukan perangkat fisik.** Integration test berjalan di
   `Pixel_7` API 33 (x86_64); perilaku I/O perangkat nyata bisa berbeda.
2. **Coverage hanya test host.** Jalur data nyata diuji di emulator,
   tetapi tidak masuk angka 74,29% (temuan terbuka #1).
3. **Screenshot bukan klaim verifikasi visual.** 16 PNG dihasilkan
   `test/screenshot_test.dart`; yang dibuktikan mesin adalah file
   ter-render, dimensi, ukuran, dan SHA-256 di
   `docs/screenshots-manifest.txt` — bukan "tampilannya bagus".
4. **101 test lama tidak diubah.** Perbaikan perilaku diverifikasi
   dengan test baru dan seluruh suite lama tetap hijau; tidak ada test
   lama yang dilonggarkan agar lulus. Dibuktikan dengan perbandingan
   SHA-256: hanya 3 file `lib/` berubah (disengaja) dan 6 file baru —
   [`docs/evidence/legacy-unchanged.txt`](docs/evidence/legacy-unchanged.txt).
5. **Tidak ada commit/push** oleh pembuat dokumen ini; repositori
   di-commit oleh pemiliknya.

## Dokumen terkait

- [`docs/ai-log.md`](docs/ai-log.md) — prompt, saran AI, keputusan, kesalahan yang diperbaiki
- [`docs/coverage.md`](docs/coverage.md) — tabel coverage per file
- [`docs/evidence/red-before-fix.txt`](docs/evidence/red-before-fix.txt) — bukti 10 test gagal sebelum perbaikan
- [`docs/evidence/gate-final.txt`](docs/evidence/gate-final.txt) — analyze + format + 124 test
- [`docs/evidence/integration-test.txt`](docs/evidence/integration-test.txt) — alur utama di emulator
- [`docs/evidence/legacy-unchanged.txt`](docs/evidence/legacy-unchanged.txt) — hash: test lama tidak diubah
- [`docs/screenshots-manifest.txt`](docs/screenshots-manifest.txt) — hash/dimensi/ukuran PNG
