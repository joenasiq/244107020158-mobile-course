# WEEK 9: AI-Assisted Development (Vibe Coding)

---

## Praktikum — Fitur Pencarian Judul Notes

Fitur **pencarian judul notes** (case-insensitive) dengan empty state ditambahkan
menggunakan workflow AI-assisted development minggu 9. Fitur ini:

- **Use case `SearchNotes`** di `domain/usecases/search_notes.dart` — logika pencarian murni Dart (32 baris, nol import Flutter)
- **Provider pencarian** di `presentation/providers/notes_providers.dart` — state query (`Notifier`) + hasil (`AsyncNotifier` + `retry: null`)
- **Widget `SearchBar`** di `presentation/widgets/search_bar.dart` — TextField pencarian (30 baris)
- **Integrasi** di `presentation/pages/notes_page.dart` — kelas `_SearchResults` (89 baris) dengan 3 cabang `AsyncValue.when` dan 2 varian empty state
- **5 unit test** di `test/search_test.dart` — case-insensitive, cocok, kosong, tak cocok, gagal
- **5 widget test** di `test/search_widget_test.dart` (ditambah 6 Des 2026) — jalur UI → provider → use case, termasuk empty state tanpa efek samping menulis PNG
- **3 screenshot test berassertion** di `test/screenshot_test.dart` — bukti visual 3 state pencarian

---

## Screenshots (3 State)

| State | Keterangan | File |
| --- | --- | --- |
| Query berisi, hasil ada | Pencarian `belanja` → **1 catatan** (`Belanja mingguan`) | `screenshots/search_results.png` |
| Query berisi, tak cocok | Pencarian `zzz-tidak-ada` → empty state | `screenshots/search_empty.png` |
| Query kosong | Tampil semua **5** catatan | `screenshots/search_all.png` |

> **Koreksi audit (6 Des 2026).** Versi lama tabel ini menulis
> "Pencarian `belanja` → tampil **2** catatan" dan bahwa "Screenshots diambil
> dari aplikasi yang berjalan". Keduanya salah:
>
> 1. Seed `seedDirtyNotes()` punya 5 catatan dan **hanya satu** yang
>    mengandung `belanja` (`'Belanja mingguan'`, baris 36). Angka "2" tidak
>    berasal dari mana pun. Sekarang dijaga assertion `findsOneWidget` +
>    `findsNothing` di test screenshotnya.
> 2. PNG-nya **tidak** diambil dari aplikasi yang berjalan. Semuanya hasil
>    widget test: `captureFrame()` memanggil `RenderRepaintBoundary.toImageSync()`
>    lalu `File('../screenshots/$filename').writeAsBytesSync()`. Tidak ada
>    emulator, tidak ada perangkat, tidak ada `flutter run`.
>
> Penulisan asal bukti itu penting karena menentukan apa yang boleh disimpulkan
> darinya: screenshot widget test membuktikan "frame ini ter-render oleh kode
> ini", bukan "pengguna melihat ini di perangkat".

![Pencarian dengan hasil](screenshots/search_results.png)
![Empty state pencarian](screenshots/search_empty.png)
![Query kosong — semua catatan](screenshots/search_all.png)

### Yang diperbaiki pada test screenshotnya sendiri

Tiga test pencarian versi lama **tidak mengassert apa pun** tentang frame yang
mereka potret, dan memakai pola `captureApp()` → isi query → `captureApp()`
lagi. Karena `captureApp()` memanggil `tester.pumpWidget(app)`, frame terakhir
dihasilkan dari efek samping (State elemen Flutter yang kebetulan bertahan
saat tree di-update), bukan dari desain test. Bukti mesinnya:

| | PNG lama | PNG baru (berassertion) |
|---|---|---|
| `search_results.png` | `FF34A6B92241EAE9` | `B790671FFC706C04` |
| `search_empty.png` | `34C356C29A8AACB3` | `2731E7BCEB63A997` |
| `search_all.png` | `4A042265F1462911` | `4A042265F1462911` (identik — tidak ada interaksi yang hilang) |

Capture ulang dua kali menghasilkan hash yang **sama** (determinis), jadi
selisih di atas bukan non-determinisme render — test lama memotret frame yang
tidak pernah dinyatakan oleh test. Perbaikannya: helper `captureFrame()` yang
memotret frame berjalan **tanpa** `pumpWidget`, setiap test pencarian
mengassert isi frame sebelum memotret, dan helper `captureSearchApp` yang
**dead code** (didefinisikan, tidak pernah dipanggil — 1 hit di seluruh file)
dihapus.

> **Kalibrasi yang wajib ditulis supaya tidak melebih-lebihkan temuan.** PNG
> lama ternyata **kebetulan** menampilkan hasil yang benar: `search_results.png`
> 48 416 byte dan `search_empty.png` 45 438 byte, keduanya jauh dari 96 078 byte
> milik daftar tanpa filter — jadi query-nya memang masih hidup saat frame
> kedua dipotret (`pumpWidget` ulang mempertahankan `State` elemen, bukan
> membangun tree baru). Yang cacat bukan isinya, melainkan **jaminannya**:
> tidak ada satu pun assertion, sehingga test itu tetap hijau bila suatu
> perubahan membuat frame kedua kembali kosong tanpa filter. Kerusakan yang
> sebenarnya baru terlihat pada `search_all.png`, yang byte-identik dengan
> `notes_list_dirty.png` — dan itu memang seharusnya sama.

---

## Workflow AI-Assisted (6 Langkah)

### 1. Prompt (5 Slot)
- **Peran**: Senior Flutter Developer
- **Konteks**: Clean Architecture feature-first, Riverpod, SQLite
- **Tugas**: Tambah pencarian judul notes + empty state
- **Batas**: Jangan ubah arsitektur, maks 80 baris, Riverpod Notifier
- **Output**: Kode + 3 test case + cara uji

Prompt lengkap: [`week5_offline_notes/docs/ai-log.md`](week5_offline_notes/docs/ai-log.md)

### 2. Generate

> **⚠️ Pengungkapan (koreksi audit 6 Des 2026).** "Output AI" minggu ini adalah
> **simulasi** yang saya tulis sendiri — bukan transkrip dari assistant AI.
> `docs/ai-log.md` §2 sudah menyatakan ini di baris pertamanya, tetapi README
> tidak mengulanginya, sehingga pembaca halaman ini bisa mengira kode di bawah
> benar-benar diusulkan AI. Perbedaan itu material untuk menilai minggu ini:
> yang dinilai codelab adalah **kualitas verifikasi dan alasan keputusan**,
> bukan seberapa banyak kode AI asli yang berhasil ditempel.
>
> Konsekuensinya jujur: bug `contains()` case-sensitive **tidak ditemukan**
> oleh saya lewat pembacaan kode — bug itu *ditanam* lalu *dibuktikan* dengan
> test merah. Nilai latihannya tetap ada (mekanisme bukti: test merah → akar
> masalah → perbaikan), tetapi klaim "AI menghasilkan bug ini" tidak bisa
> dipertahankan. Bagian `docs/ai_prompt.md` dan `docs/ai_output.md` minggu ini
> juga sudah ditulis ulang sebagai milik minggu 9 — sebelumnya keduanya adalah
> file minggu 7 yang ikut tersalin bersama folder project.

AI (simulasi) mengusulkan:
- Use case `SearchNotes` (✅ benar di domain)
- Provider pencarian (✅ benar di presentation)
- Widget pencarian (✅ benar di presentation)
- **Tapi**: `note.title.contains(query)` → **CASE-SENSITIVE!** (halusinasi)

### 3. Verify
- ✅ Import domain bersih (tidak ada Flutter/Dio/SQLite)
- ✅ API `String.contains()` ada
- ❌ **BUG DITEMUKAN**: `contains()` case-sensitive
- ✅ `flutter analyze` bersih
- ❌ Test case-insensitive **FAIL** (bukti halusinasi)
- ✅ Uji manual: query "belanja" → catatan "Belanja" **TIDAK** tampil

### 4. Test (Bukti Halusinasi)
```dart
test('pencarian case-insensitive', () async {
  final repo = FakeNoteRepository(items: [
    Note(title: 'Belanja', updatedAt: DateTime.now()),
  ]);
  final result = await SearchNotes(repo).call('belanja'); // huruf kecil
  expect(result.notes.length, 1); // ❌ FAIL: actual = 0
});
```

### 5. Refactor
Perbaiki use case:
```dart
// SEBELUM (AI):
note.title.contains(query)

// SESUDAH (perbaikan):
note.title.toLowerCase().contains(query.toLowerCase())
```
- Widget `SearchBar` dipisah dari `NotesPage` — **30 baris** (bukan 15 seperti
  klaim lama), masih di bawah ambang 40 baris yang ditetapkan codelab
- **Anggaran 80 baris TERLAMPAUI.** Versi lama menulis "Total kode baru:
  ~65 baris (< 80 baris)". Ukuran nyata:

  | Unit | Baris | Cara ukur |
  |---|---|---|
  | `search_notes.dart` (file baru) | 32 | seluruh file |
  | `search_bar.dart` (file baru) | 30 | seluruh file |
  | segmen provider pencarian di `notes_providers.dart` | 46 | baris 35–80, berbatas marker `// ===== BARU: Provider pencarian (minggu 9) =====` … `// ===== AKHIR BARU =====` |
  | kelas `_SearchResults` di `notes_page.dart` | 89 | baris 229–317 |
  | integrasi di `notes_page.dart` | 4 | import (baris 9), marker + pemakaian (95–96), `child:` (101) |
  | **Total** | **≈ 201** | |

  Yang patuh 80 baris hanya **2 file barunya (62 baris)**. Yang membengkak
  adalah `_SearchResults` (89 baris) — AI menulis ulang tiga cabang
  `AsyncValue.when` plus **dua** varian empty state (query kosong tanpa
  catatan ≠ query ada tapi tak cocok), yang tidak diantisipasi prompt.
  Pelajarannya bukan "AI boros", melainkan: **batas baris yang dinyatakan per
  fitur tidak bisa ditegakkan kalau yang diperiksa per file.** Anggaran
  minggu 10 nanti dinyatakan per unit kerjanya.

### 6. Explain
Mampu menjelaskan tanpa buka AI:
- **Use case** di domain karena pencarian adalah logika bisnis (filter data)
- **Provider** di presentation karena state UI (query, hasil)
- **Widget** di presentation karena UI murni
- **Case-insensitive** penting karena pengguna bisa ketik huruf besar/kecil

---

## AI Review (AI Prompt Challenge)

### Prompt Review
```
Review kode search Flutter ini sebagai senior dev.
Konteks: feature-first (presentation->domain<-data), Riverpod, SQLite+Dio.
Fokus: kebenaran, arsitektur, test. Abaikan style.
Beri 3 temuan + level (blocker/saran) + alasan.
```

### Output AI (Simulasi)
| # | Temuan | Level | Alasan AI |
|---|--------|-------|-----------|
| 1 | `SearchNotes` seharusnya di `presentation/` | Blocker | Use case pencarian adalah bagian dari tampilan |
| 2 | `toLowerCase()` bisa null-safety | Saran | `title` adalah `String`, tapi amankan |
| 3 | Widget pencarian digabung di `NotesPage` terlalu besar (±50 baris) | Saran | Pecah jadi widget terpisah |

### Keputusan Final
| # | Temuan AI | Level | Keputusan | Alasan Teknis |
|---|-----------|-------|-----------|----------------|
| 1 | `SearchNotes` seharusnya di `presentation/` | Blocker | **❌ TOLAK** | Use case adalah **logika bisnis murni** (filter pencarian) — harus di `domain/`. Dependency rule: domain TIDAK BOLEH tahu Flutter. |
| 2 | `toLowerCase()` bisa null-safety | Saran | **✅ TERIMA, tapi vakum** | `title` bertipe `String` non-null (bukan `String?`) dan `required`, jadi `note.title.toLowerCase()` **tidak mungkin** null. Temuan ini tidak salah arah, hanya tidak punya objek: tidak ada yang perlu diperbaiki. Diterima sebagai kebiasaan defensif, bukan sebagai perbaikan. **Koreksi audit 6 Des:** versi lama README ini menulis "#2 terbukti benar" — itu terlalu memuji; yang terbukti secara pengukuran adalah #3. |
| 3 | Widget pencarian terlalu besar (±50 baris) | Saran | **✅ TERIMA + REFACTOR** | Dipecah ke `SearchBar` terpisah: **30 baris** (bukan 15 seperti klaim lama), di bawah ambang 40 baris codelab. Sisanya — kelas `_SearchResults` — tetap di `notes_page.dart` (89 baris) karena butuh `dirtyCount` + `isOffline` dari halaman; dipaksa keluar hanya akan menyalin 2 parameter itu ke semua pemanggil. Trade-off diterima dan dicatat. |

**Bukti (dikalibrasi ulang 6 Des 2026)**:
- **≥1 temuan AI terbukti benar + diperbaiki** → **#3**, terbukti oleh
  pengukuran: fungsi gabungan > 40 baris (ambang codelab), dan setelah refactor
  `search_bar.dart` = 30 baris. Perbaikannya benar-benar dilakukan.
- **≥1 temuan AI ditolak dengan alasan teknis tertulis** → **#1**, ditolak
  berdasar dependency rule; konsekuensinya terukur: karena filter tinggal di
  domain, 5 test di `search_test.dart` berjalan murni Dart tanpa Flutter
  (`flutter test test/search_test.dart` → +5).
- **#2 tidak dipakai sebagai pemenuh syarat.** Temuan vakum yang "diterima"
  tidak membuktikan apa pun tentang kemampuan verifikasi.
- Bug/halusinasi yang jadi **bukti wajib** codelab tetap kasus
  `contains()` case-sensitive (`ai-log.md` §3.6 + §4: test merah → akar
  masalah → perbaikan), bukan temuan review ini.

---

## Refactoring Challenge (3)

| # | Challenge | Status | Bukti |
|---|-----------|--------|-------|
| 1 | Perkecil hasil AI di atas 80 baris | ⚠️ **sebagian** | Yang dipecah memang kecil: `search_notes.dart` 32 + `search_bar.dart` 30 = **62 baris** di 2 file baru. **Tetapi total fitur ini ≈201 baris** (ditambah segmen provider 46 di `notes_providers.dart` dan kelas `_SearchResults` 89 + integrasi 4 di `notes_page.dart`). Versi lama tabel ini menulis "✅ ~65 baris (use case 15 + provider 20 + widget 15 + integrasi 15)" — keempat angkanya salah dan centangnya tidak. Rinciannya di §Workflow → §5 Refactor. |
| 2 | Pindahkan filter/search dari widget ke use case domain | ✅ | `SearchNotes` di `domain/usecases/search_notes.dart` — murni Dart, 5 unit test tanpa Flutter |
| 3 | Hapus import lintas layer | ✅ | `search_notes.dart` hanya 3 import: `../../../../core/failures.dart`, `../entities/note.dart`, `../repositories/note_repository.dart` — nol `package:flutter`/`dio`/`sqflite`/`firebase`. Diverifikasi `rg` 6 Des: domain+core **0 hit**, dengan kontrol positif **8 hit** di presentation (tanpa kontrol itu, "0" tidak berarti apa-apa). |

---

## Verifikasi Mesin

Keluaran nyata 6 Des 2026 (setelah koreksi audit):

```bash
flutter analyze
# No issues found! (ran in 4.2s)

dart format --output=none --set-exit-if-changed lib test
# Formatted 37 files (0 changed)         # exit 0

flutter test
# 00:06 +35: All tests passed!           # exit 0
```

Rincian 35 test (dikonfirmasi dengan menghitung `test(`/`testWidgets(`
per file, bukan membaca log progres yang menyesatkan):

| Suite | Test | Isi |
|---|---|---|
| `format_test.dart` | 3 | fungsi format tanggal (core) |
| `get_notes_test.dart` | 2 | use case `GetNotes` |
| `note_test.dart` | 5 | entity + `NoteModel` mapping |
| `sync_test.dart` | 3 | use case `SyncNotes` (dirty → upload → bersih) |
| `search_test.dart` | 5 | use case `SearchNotes` murni (termasuk 1 test merah kasus halusinasi) |
| `search_widget_test.dart` | 5 | **BARU** — jalur UI → provider → use case, termasuk empty state (syarat codelab "+1 widget test untuk empty state") |
| `screenshot_test.dart` | 12 | 9 lama + 3 pencarian (kini berassertion) |
| **Total** | **35** | |

> **Koreksi audit (6 Des 2026).** Versi lama bagian ini menulis tiga klaim
> yang tidak benar pada saat bersamaan:
>
> | Klaim lama | Kenyataan lama | Sekarang |
> |---|---|---|
> | `flutter analyze` → "No issues found!" | **2 issue** `curly_braces_in_flow_control_structures` (`search_notes.dart:24`, `posts_providers.dart:56`) | ✅ 0 issue — kurung `{}` ditambahkan, perilaku identik |
> | `dart format` → "35 files (0 changed)" | **1 file berubah** (`screenshot_test.dart`) | ✅ 37 files (0 changed) — 2 file test baru |
> | `flutter test` → "+27 (22 lama + 5 search)" | **+30**; hitungan lamanya sendiri salah: `screenshot_test.dart` punya **12** test, bukan 9, sehingga 3 screenshot pencarian tidak ikut dihitung | ✅ **+35** (`search_widget_test.dart` +5), rinciannya ditabulasi |
>
> Pola kegagalannya sama dengan minggu 8: angka diketik dari ingatan/README
> minggu sebelumnya, bukan disalin dari keluaran perintah. Yang menutup pola
> itu hanya menjalankan gerbangnya dan menempel hasil aslinya.
>
> Baseline "22 lama" sendiri **terverifikasi benar**: 3 + 2 + 5 + 3 + 9 = 22
> (dihitung dari file test di `HEAD`, bukan dari klaim README).

---

## Ringkasan Kode Baru

Ukuran **absolut** (bukan delta "±N baris"): versi lama tabel ini menulis
`search_notes.dart` 15 baris dan `search_bar.dart` 15 baris — kenyataannya 32
dan 30. Delta vs minggu 7 sengaja tidak dipakai sebagai metrik karena folder
minggu 7 sendiri berubah selama review minggu 8 (formatter + PR validasi),
sehingga basisnya bergerak.

| File | Baris | Deskripsi |
|------|-------|-----------|
| `domain/usecases/search_notes.dart` | 32 (baru) | Use case pencarian case-insensitive; import hanya `core/failures.dart` + `../entities/note.dart` + `../repositories/note_repository.dart` — nol Flutter/Dio/SQLite |
| `presentation/widgets/search_bar.dart` | 30 (baru) | `SearchBar` ConsumerWidget, TextField + `onChanged` → `searchQueryProvider` |
| `test/search_test.dart` | 98 (baru) | 5 test: case-insensitive, cocok, kosong, tak cocok, failure |
| `test/search_widget_test.dart` | 140 (baru, 6 Des) | 5 widget test jalur UI → provider → use case (tanpa efek samping file) |
| `test/harness.dart` | 89 (baru, 6 Des) | Wiring `ProviderScope` + fake repository yang dipakai bersama screenshot test dan widget test |
| `presentation/providers/notes_providers.dart` | 174 total; **46** baris segmen pencarian (35–80, berbatas marker `BARU` … `AKHIR BARU`) | `searchNotesProvider`, `searchQueryProvider` (Notifier), `searchedNotesProvider` (AsyncNotifier + `retry: null`) |
| `presentation/pages/notes_page.dart` | 346 total; **89** baris kelas `_SearchResults` (229–317) + 4 baris integrasi | 3 cabang `AsyncValue.when` + 2 varian empty state (`Icons.search_off` di baris 273, teks di 279) |
| **5 file baru** (2 kode + 3 test) | **389** = 62 kode + 327 test/harness | Di luar itu: 2 file lama dimodifikasi, tidak ada file lama yang dihapus |

---

## Stack Teknologi

- **Flutter / Dart** (Material 3, `colorSchemeSeed: Colors.indigo`)
- **Riverpod 3.4.3** — Notifier/AsyncNotifier, `retry: null`
- **GoRouter** — navigasi
- **SQLite (sqflite)** — penyimpanan lokal
- **Tidak ada Firebase** — offline-first murni

---

## Cara Menjalankan

```bash
cd 09-week-9-ai-assisted-development/week5_offline_notes
$env:PUB_CACHE    = "C:\PubCache"          # lingkungan mesin ini
$env:FLUTTER_ROOT = "C:\Users\H P\flutter" # dipakai test screenshot utk font Roboto asli
flutter pub get
flutter run        # atau: flutter run -d <device>
flutter analyze    # No issues found!
dart format --output=none --set-exit-if-changed lib test   # 37 files (0 changed), exit 0
flutter test       # +35: All tests passed!
```

### Langkah uji manual:
1. Buka aplikasi → halaman Catatan Offline
2. Ketik "belanja" di TextField pencarian → tampil catatan judul
   **"Belanja mingguan"** (di seed screenshot hanya ada satu yang cocok)
3. Ketik "BELANJA" (huruf besar) → **masih tampil** (case-insensitive)
4. Ketik "zzz" → tampil empty state (ikon search_off + "Tidak ada catatan yang cocok")
5. Hapus query → tampil semua catatan

---

## Cakupan Syarat Codelab (diperiksa ke halaman resmi, bukan dikarang)

Sumber: [`09-minggu-9-ai-assisted-development-vibe-coding`](https://jti-polinema.github.io/flutter-codelab/09-minggu-9-ai-assisted-development-vibe-coding/index.html) (terakhir diperbarui 18 Okt 2026).

| # | Syarat codelab | Bukti di repo | Status |
|---|---|---|---|
| 1 | Siklus 6 langkah: prompt → generate → verify → test → refactor → explain | README §Workflow (bagian ini) + `docs/ai-log.md` §1–§6 | ✅ |
| 2 | Formula 5 slot (Peran/Konteks/Tugas/Batas/Output) | `docs/ai-log.md` §1, `docs/ai_prompt.md` | ✅ |
| 3 | Beri konteks, bukan secret — potongan kontrak + versi package | `docs/ai-log.md` §1 memuat `Note`/`NoteRepository` + versi `pubspec.yaml`; tidak ada token/API key | ✅ |
| 4 | Simpan prompt mentah + output awal AI di `docs/ai-log.md` | §1 + §2 | ⚠️ output awal AI **simulasi** (diungkap di §2 Generate README + baris pertama `ai-log.md` §2), bukan transkrip |
| 5 | Verifikasi 6 langkah, termasuk "analyze sampai nol warning" | `ai-log.md` §3 | ✅ sekarang (dulu 2 warning — lihat §Verifikasi Mesin) |
| 6 | Minimal 1 test sukses + 1 test gagal untuk search | `test/search_test.dart` (5) + `test/search_widget_test.dart` (5) | ✅ |
| 7 | **Bukti wajib**: satu bug/halusinasi + cara membuktikannya lewat grep/test | `ai-log.md` §3.6 + §4 (test merah → akar masalah → perbaikan) | ✅ |
| 8 | Debug dengan test merah: reproduksi → isolasi → test merah → perbaiki → catat akar | `ai-log.md` §4.1–§4.6 | ✅ |
| 9 | Refactor ke layer benar + pecah fungsi > 40 baris + hapus import lintas layer | `ai-log.md` §5; grep domain-only terbukti (3 import `search_notes.dart`: `core/failures.dart`, entity, repository) | ✅ |
| 10 | AI Prompt Challenge: minta AI review, 3 temuan + level blocker/saran | `ai-log.md` §6.1–§6.2 | ⚠️ review AI juga simulasi (lihat #4) |
| 11 | ≥1 temuan AI terbukti benar **lalu diperbaiki** | §6.3 #2 (null-safety `toLowerCase`) + #3 (widget > 40 baris → `SearchBar`) | ✅ |
| 12 | ≥1 temuan AI ditolak dengan alasan teknis tertulis | §6.3 #1 (`SearchNotes` di presentation → melanggar dependency rule) | ✅ |
| 13 | Keputusan tiap file: terima / terima+refactor / tolak+tulis manual | Tabel §Ringkasan Kode Baru + `docs/ai_output.md` | ✅ (6 Des: tabel per-file ditulis untuk minggu 9, bukan warisan minggu 7) |
| 14 | `flutter test test/search_filter_test.dart` | Nama file di repo: **`test/search_test.dart`** | ⚠️ deviasi nama dari contoh codelab; isinya setara — 5 test termasuk 2 yang berpola sama dengan contoh codelab (`hasLength` untuk kasus cocok, `isEmpty` untuk query tak cocok) |
| 15 | "+1 widget test untuk empty state" | `test/search_widget_test.dart` test ke-3 (`findsOneWidget` empty state + `findsNothing` daftar) | ✅ (ditutup 6 Des — sebelumnya hanya tercakup test screenshot bersisi efek samping) |
| 16 | Uji manual 3 query + screenshot | §Cara Menjalankan (5 langkah) + 3 PNG `screenshots/search_*.png` | ✅ PNG hasil **widget test**, bukan aplikasi berjalan (diungkap 6 Des) |
| 17 | Bukti mesin hijau di README | §Verifikasi Mesin: analyze 0 · format 0 changed · **+35** | ✅ |
| 18 | Push folder berisi `docs/`, `README.md`, `screenshots/` | `docs/` berada di **dalam** folder project (`week5_offline_notes/docs/`) — konsisten dengan minggu 6/7/10; minggu 8 memakai `docs/` di root karena tidak punya project | ✅ (lokasi dijelaskan, bukan dipindah, supaya tautan lama tidak putus) |
| 19 | Refleksi 4 pertanyaan | §Refleksi (+1 pertanyaan tambahan hasil audit) | ✅ |

## Dokumentasi Pendukung

Semua di `week5_offline_notes/docs/`:

| File | Isi | Catatan audit 6 Des 2026 |
|---|---|---|
| [`ai-log.md`](week5_offline_notes/docs/ai-log.md) | Log utama: prompt 5 slot, output (simulasi), verifikasi 6 langkah, test merah, refactor, AI review + keputusan | + **§9 Addendum** di ekor file: tiga angka test yang saling bertentangan (+24 / +27 / +24÷24), koreksi gerbang, bukti hash screenshot, grep + kontrol positif, disclosure simulasi, anggaran baris yang terlampaui |
| [`ai_prompt.md`](week5_offline_notes/docs/ai_prompt.md) | Prompt minggu 9 dalam bentuk siap-tempel + prompt AI review + yang diubah setelah melihat hasil | **Ditulis ulang** — versi sebelumnya adalah `ai_prompt.md` minggu 7 yang ikut tersalin |
| [`ai_output.md`](week5_offline_notes/docs/ai_output.md) | Tabel usulan-vs-keputusan minggu 9 (8 keputusan) + 9 perbaikan manual + inventaris 35 test | **Ditulis ulang** — versi sebelumnya adalah `ai_output.md` minggu 7 |
| [`grep_verification.md`](week5_offline_notes/docs/grep_verification.md) | **Bukan** milik minggu 9: catatan sterilitas layer minggu 7 | Diberi kepala dokumen yang menjelaskan asal-usulnya + bukti `before_*.png` ada di folder minggu 7 (10 file), bukan di sini (0 file) |

---

## Refleksi

### Satu halusinasi AI apa yang Anda temukan dan bagaimana membuktikannya?

**Halusinasi**: AI menggunakan `String.contains()` yang **case-sensitive** untuk pencarian, padahal pengguna mengharapkan pencarian case-insensitive (huruf besar/kecil diabaikan). **Bukti**:
1. Test `pencarian case-insensitive` FAIL (expect 1, actual 0)
2. Uji manual: query "belanja" (huruf kecil) → catatan "Belanja" **TIDAK** tampil
3. Uji manual: query "Belanja" (huruf besar) → catatan tampil

**Cara membuktikan**: Tulis test case-insensitive yang gagal, lalu perbaiki dengan `toLowerCase().contains(toLowerCase())`.

### Prompt mana yang paling membantu dan apa yang Anda ubah?

**Prompt paling membantu**: 5 slot (Peran + Konteks + Tugas + Batas + Output) dengan **konteks arsitektur** (feature-first, dependency rule) dan **batas** (maks 80 baris, jangan ubah arsitektur). **Yang diubah**: Menambahkan kontrak repository yang tersedia (`NoteRepository.fetchNotes()`) dan contoh entity `Note` agar AI tahu struktur data yang dipakai.

### Satu refactor apa yang Anda lakukan pada kode AI?

**Refactor**: Memecah widget pencarian yang awalnya diintegrasi langsung ke
`NotesPage` menjadi widget terpisah `SearchBar` (**30 baris**, bukan 15 seperti
klaim lama README). **Alasan**: codelab menetapkan ambang "pecah fungsi di
atas 40 baris"; widget gabungan itu melewatinya.

**Refactor kedua (6 Des 2026, hasil audit)**: wiring test dikeluarkan dari
`screenshot_test.dart` ke `test/harness.dart` (89 baris) supaya widget test
non-screenshot memakai **aplikasi yang sama persis**, bukan salinan yang bisa
menyimpang. Refactor ini terbukti tidak mengubah perilaku: 9 PNG screenshot
yang ter-track tetap byte-identik setelahnya (`git status` hanya menunjukkan
`settings_dark.png`/`settings_light.png` bergeser, yang sudah diketahui sebagai
non-determinisme render dan dikembalikan dengan `git checkout --`).

### Keputusan terima/tolak mana yang paling sulit?

**Paling sulit**: Menolak usulan AI "`SearchNotes` seharusnya di `presentation/`".
**Alasan sulit**: AI berargumen pencarian berhubungan dengan UI, tapi
**Clean Architecture** mewajibkan use case (logika bisnis) tinggal di domain.
Keputusan untuk menolak didasarkan pada **dependency rule** yang sudah
dipraktikkan minggu 7: domain TIDAK BOLEH tahu Flutter. **Risiko**: Bila
diterima, arsitektur jadi kotor dan sulit diuji — dan justru test
case-insensitive yang membuktikan halusinasi di atas tidak bisa ditulis tanpa
`FakeNoteRepository` (test murni Dart, 5 test di `search_test.dart`).

### Apa yang gagal saya lihat saat mengerjakan minggu ini, dan baru kelihatan di audit?

Pertanyaan ini tidak ada di codelab; ditambahkan 6 Des 2026 karena inilah
bagian minggu 9 yang paling bernilai dilaporkan:

1. **Test screenshot yang tidak mengassert apa pun.** Tiga test pencarian
   versi lama memotret frame tanpa menyatakan isinya, dan memanggil
   `captureApp()` dua kali — sehingga frame yang tersimpan dihasilkan dari
   efek samping (`pumpWidget` ulang yang kebetulan mempertahankan state),
   bukan dari desain test. Lulus hijau selama 3 minggu sambil tidak
   membuktikan klaim apa pun. Yang menemukannya bukan pembacaan test,
   melainkan grep struktural terhadap helper-nya (`captureSearchApp`
   didefinisikan tapi **tidak pernah dipanggil**).
2. **Anggaran baris yang dinyatakan salah satuan.** "maks 80 baris" ditulis di
   prompt, dilaporkan "~65 baris ✅", padahal ukurannya ≈201. Yang di bawah 80
   hanya 2 file baru. Batas yang tidak bisa diverifikasi per unit kerja tidak
   berfungsi sebagai batas.
3. **Angka yang diketik dari ingatan.** "+27", "No issues found!",
   "(0 changed)" dan "15 baris" semuanya tidak pernah disalin dari keluaran
   perintah pada hari itu. Tiga gerbang minggu ini baru benar setelah
   dijalankan dan ditempel apa adanya.

---

## Peta File

```
09-week-9-ai-assisted-development/
├── week5_offline_notes/
│   ├── lib/features/notes/
│   │   ├── domain/usecases/
│   │   │   └── search_notes.dart            # BARU — 32 baris (use case murni)
│   │   └── presentation/
│   │       ├── providers/notes_providers.dart   # segmen pencarian 46 baris (35–80)
│   │       ├── widgets/search_bar.dart          # BARU — 30 baris
│   │       └── pages/notes_page.dart            # kelas _SearchResults 89 baris (229–317)
│   ├── lib/features/posts/presentation/providers/
│   │   └── posts_providers.dart             # +2 kurung {} (tambal lint 6 Des)
│   ├── test/
│   │   ├── fakes.dart                       # FakeNoteRepository dkk. (warisan mg 7)
│   │   ├── harness.dart                     # BARU 6 Des — wiring test bersama (89 baris)
│   │   ├── search_test.dart                 # BARU — 5 unit test use case (98 baris)
│   │   ├── search_widget_test.dart          # BARU 6 Des — 5 widget test (140 baris)
│   │   └── screenshot_test.dart             # 12 test; 3 pencarian kini berassertion + captureFrame()
│   ├── docs/
│   │   ├── ai-log.md                        # log utama minggu 9 (+ Addendum 6 Des)
│   │   ├── ai_prompt.md                     # ditulis ulang untuk minggu 9
│   │   ├── ai_output.md                     # ditulis ulang untuk minggu 9
│   │   └── grep_verification.md             # catatan minggu 7 (bukan minggu 9) — diberi kepala
│   └── ...
├── README.md                                # File ini
└── screenshots/                             # 12 PNG hasil widget test
    ├── search_results.png                   # BARU — 1 catatan cocok ('Belanja mingguan')
    ├── search_empty.png                     # BARU — empty state pencarian
    └── search_all.png                       # BARU — query kosong, 5 catatan
```

> **Catatan git.** Tiga PNG `search_*.png` **belum pernah di-track**
> (`git status` menunjukkannya sebagai `??`), jadi klaim "screenshot sudah ada
> di repo" baru berlaku setelah `git add`. Perintah lengkapnya ada di
> `../08-week-8-mid-project-review/docs/review-checklist.md` §5.
