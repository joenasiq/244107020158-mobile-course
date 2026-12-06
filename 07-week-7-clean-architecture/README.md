# WEEK 7: Clean Architecture

---

## Praktikum

| Sebelum (minggu 5)                                               | Sesudah (minggu 7)                                        |
| ---------------------------------------------------------------- | --------------------------------------------------------- |
| ![daftar + badge dirty](screenshots/before_notes_list_dirty.png) | ![daftar + badge dirty](screenshots/notes_list_dirty.png) |
| ![semua tersinkron](screenshots/before_notes_list_synced.png)    | ![semua tersinkron](screenshots/notes_list_synced.png)    |
| ![loading](screenshots/before_notes_loading.png)                 | ![loading](screenshots/notes_loading.png)                 |
| ![error](screenshots/before_notes_error.png)                     | ![error](screenshots/notes_error.png)                     |
| ![empty](screenshots/before_notes_empty.png)                     | ![empty](screenshots/notes_empty.png)                     |
| ![detail catatan](screenshots/before_note_detail.png)            | ![detail catatan](screenshots/note_detail.png)            |
| ![antrean offline](screenshots/before_offline_queue.png)         | ![antrean offline](screenshots/offline_queue.png)         |
| ![pengaturan terang](screenshots/before_settings_light.png)      | ![pengaturan terang](screenshots/settings_light.png)      |
| ![pengaturan gelap](screenshots/before_settings_dark.png)        | ![pengaturan gelap](screenshots/settings_dark.png)        |

---

## Verifikasi Dependency Rule — Tiga Grep

Perintah persis, hasil sebelum/sesudah, dan interpretasinya ada di
[`week5_offline_notes/docs/grep_verification.md`](week5_offline_notes/docs/grep_verification.md).
Ringkasan:

```bash
# 1. Presentation steril dari data mentah
rg "Dio\(|openDatabase|getDatabasesPath|FlutterSecureStorage|SharedPreferences\.getInstance|jsonDecode" lib/features/*/presentation lib/pages
# -> 0 hasil

# 2. Domain + core steril dari framework
rg "import 'package:flutter|import 'package:dio|import 'package:sqflite|import 'package:firebase" lib/features/*/domain lib/core
# -> 0 hasil

# 3. Static analysis + test
flutter analyze   # No issues found!
flutter test      # +22 saat minggu 7; +30 setelah PR feat/notes-validation (lihat catatan di §Testing)
```

## AI Verification Checklist

- Apakah interface repository tinggal di `domain` dan implementasi di `data`?

  Ya. `NoteRepository`, `PostRepository`, `PrefsRepository` adalah kelas abstrak di `features/*/domain/repositories/`, implementasinya di `features/*/data/repositories/`.

- Apakah `domain` bebas import Flutter/Dio/SQLite/Firebase?

  Ya, dibuktikan grep, grep #2 di atas bernilai 0, termasuk `import 'package:flutter` kecocokan-awalan dengan `flutter_riverpod`, jadi core pun terlarang mengimpor Riverpod

- Apakah AI membuat use case untuk tiap CRUD satu-baris?

  Tidak dan saya menolaknya bila ada. Hanya `GetNotes` + `SyncNotes`. `addNote`, `deleteNote`, `fetchNote`, `countDirty`, `markAllSynced` dipanggil notifier langsung ke repository karena satu baris tanpa aturan bisnis.

- Apakah entity bebas mapping (`toMap/fromMap/toJson` hanya di model)?

  Ya. domain tidak punya satu pun method mapping, jadi semua tinggal di data dengan `toEntity()` di batas data → domain.

- Apakah wiring DI terpusat di provider dan widget tidak `new Repository()` sendiri?

  Ya. Satu-satunya tempat impl diinstansiasi adalah 3 file `features/*/presentation/providers/*_providers.dart`

## Refactoring Challenge (3)

1. **Pola yang sama ke fitur kedua (dan ketiga).** Posts dan settings tidak
   dibiarkan kotor: keduanya punya entity + repository interface + impl +
   provider wiring dengan pola identik (settings tidak punya use case karena
   operasinya satu-baris murni — alasan sama seperti catatan #2 di atas).
   Bonus: `DarkModeNotifier` dipindah keluar `settings_page.dart` ke
   `settings_providers.dart` (state tidak boleh tinggal di file widget).

2. **Ekstraksi fungsi murni ke `lib/core/format.dart`.** `formatNoteTime`
   dipindah dari `widgets/note_tile.dart` menjadi fungsi murni tanpa
   dependensi, bisa dipakai lintas fitur (notes + settings) dan diuji tanpa
   widget — 3 test di `test/format_test.dart`.

3. **Semua exception mentah menjadi `Failure`.** Repository impl
   mengemas `catch` SQLite/Dio menjadi `LocalFailure`/`NetworkFailure`
   dengan pesan ramah; kontrak mengembalikan record
   `({T data, Failure? failure})` sehingga tidak ada exception yang bocor ke
   presentation. `Failure` adalah `sealed class` dengan
   `toString() => message`, jadi UI cukup mencetak `'$err'` dan tidak pernah
   menampilkan `Instance of '...'`. Dites oleh
   `get_notes_test.dart` (failure path) dan `sync_test.dart` (failure path).

## Testing

Domain diuji **murni** — tanpa SQLite, Dio, atau Firebase (bukti nilai Clean
Architecture):

```
00:17 +22: All tests passed!
```

| File test                  | Isi                                                                                                     |
| -------------------------- | ------------------------------------------------------------------------------------------------------- |
| `get_notes_test.dart` (2)  | use case sukses + failure dengan `FakeNoteRepository` — **wajib codelab: minimal 2 test**               |
| `sync_test.dart` (3)       | `SyncNotes`: tidak ada dirty / antrean diproses / failure diteruskan                                    |
| `format_test.dart` (3)     | `formatNoteTime` (Refactoring #2)                                                                       |
| `note_test.dart` (5)       | `NoteModel.fromMap` null-safe, flag dirty bertahan, `toEntity` murni, provider sukses/error dengan fake |
| `screenshot_test.dart` (9) | 9 state UI sebelum/after identik                                                                        |

Fake di `test/fakes.dart` **mengimplementasikan** interface domain (bukan
extends kelas konkret lama) — bukti praktis prinsip Liskov.

> **Catatan update (minggu 8 — PR `feat/notes-validation`).** Project ini
> menjadi target review tengah semester; satu perubahan kecil masuk ke
> folder minggu 7 sesuai aturan codelab ("lanjutkan project minggu 5–7,
> bukan project baru"): aturan judul kosong dipindah dari widget ke use
> case `AddNote` (domain), `ValidationFailure` ditambahkan ke core, dan
> `test/add_note_test.dart` (7 test) + 1 screenshot state validasi
> ditambahkan. Angka test menjadi **+30** (`flutter analyze` 0 issue,
> `dart format` 0 changed — utang formatter minggu 7 sekaligus dilunaskan).
> 22 test lama tidak diubah satu baris pun dan tetap hijau; 9 screenshot
> lama byte-identik. Bukti & alasan:
> [`../08-week-8-mid-project-review/`](../08-week-8-mid-project-review/)
> (`README.md`, `docs/review-checklist.md`, `docs/ai-review-vs-keputusan.md`).

## Refleksi

- Mengapa interface repository harus tinggal di domain, bukan di data? Apa yang rusak bila dibalik?

  Domain harus bebas framework agar logika bisnis bisa diuji tanpa SQLite/Dio/Flutter. Bila interface ditaruh di data, domain terpaksa mengimpor data — panah dependensi mengarah keluar, dan setiap test use case harus menarik paket sqflite/dio (gejala "test butuh database sungguhan" di tabel error codelab). Membaliknya juga menghancurkan Dependency Inversion: klien (use case, notifier) jadi bergantung pada detail penyimpanan, bukan abstraksi — ganti SQLite ke Hive berarti edit domain.

- Kapan use case benar-benar dibutuhkan, dan kapan repository langsung ke notifier sudah cukup?

  Use case dibutuhkan bila operasi menggabungkan >1 repository atau punya aturan bisnis: `SyncNotes` (hitung dirty → "upload" → tandai bersih hanya bila sukses, last-write-wins berdasarkan `updated_at`) adalah contoh nyata. Repository langsung ke notifier sudah cukup untuk CRUD satu-baris tanpa aturan (`addNote`, `deleteNote`) — di app ini membungkusnya hanya menambah indirection, bukan perilaku.

- Apa biaya over-engineering (use case per CRUD satu-baris) bagi tim kecil? Kapan biayanya sepadan?

  Biayanya: lebih banyak file yang harus dibaca dan dinavigasi saat debug (notifier → use case → repository padahal isinya meneruskan satu panggil), onboarding baru yang harus paham "mengapa ada 10 kelas tipis", dan pass-through yang cepat usang saat aturan tumbuh. Sepadan ketika operasinya punya aturan yang benar-benar akan berubah (sync, validasi, konflik) atau dipanggil dari beberapa entry point (UI + handler notifikasi) — saat itu use case jadi titik perubahan yang stabil (Open/Closed) dan investasinya kembali lewat test yang tetap valid.

- Bagian mana dari usulan AI yang Anda tolak atau sederhanakan, dan mengapa?

  (1) Use case per CRUD satu-baris — ditolak, alasan di atas. (2) `core/providers.dart` dari template codelab — ditolak karena grep sterilitas #2 memeriksa `lib/core` juga; `forceOfflineProvider` ditaruh di provider posts dengan import lintas fitur presentation yang saya terima dan catat sebagai trade-off. (3) `fpdart Either` — disederhanakan ke record Dart native; pola kontrak sama tanpa dependensi baru. (4) `get_it` — tidak ditambahkan karena Riverpod sudah menjadi container DI (satu container, satu arah wiring).

## Stack Teknologi

- **Flutter / Dart** (Material 3, `colorSchemeSeed: Colors.indigo`)
- **Riverpod 3.4.3** — Notifier/AsyncNotifier, provider sebagai DI
  (`retry: (retryCount, error) => null` di semua async provider)
- **GoRouter** — navigasi + deep link `/note/:id` (konstanta `AppRoutes` di core)
- **sqflite (SQLite)** — catatan lokal + cache posts offline
- **Dio** — JSONPlaceholder (hanya di fitur posts)
- **shared_preferences** — preferensi tema & last-opened
- **Tidak ada Firebase** minggu ini — app ini offline-first murni, jadi
  tidak butuh setup emulator/perangkat untuk demo.

## Cara Menjalankan

```bash
cd 07-week-7-clean-architecture/week5_offline_notes
flutter pub get
flutter run        # atau: flutter run -d <device>
flutter analyze    # diharapkan: No issues found!
flutter test       # diharapkan: +30 setelah PR minggu 8 (+22 saat minggu 7)
```

Grep sterilitas (Windows PowerShell, dari root project):

```powershell
# 1. presentation bebas data mentah (harus 0)
(Get-ChildItem lib -Recurse -Filter *.dart |
  Where-Object { $_.FullName -match '\\presentation\\' } |
  Select-String -Pattern "Dio\(|openDatabase|getDatabasesPath|FlutterSecureStorage|SharedPreferences\.getInstance|jsonDecode").Count

# 2. domain + core bebas framework (harus 0)
(Get-ChildItem lib/features/*/domain, lib/core -Recurse -Filter *.dart |
  Select-String -Pattern "import 'package:flutter|import 'package:dio|import 'package:sqflite|import 'package:firebase").Count
```

Fitur yang tetap jalan (uji manual): tambah/hapus catatan (dirty flag),
tombol sinkronisasi + badge antrean, toggle simulasi offline, pull-to-refresh,
halaman detail via deep link, mode gelap/terang.

## Dokumentasi Pendukung

- [`week5_offline_notes/docs/ai_prompt.md`](week5_offline_notes/docs/ai_prompt.md) — prompt AI (AI Prompt Challenge)
- [`week5_offline_notes/docs/ai_output.md`](week5_offline_notes/docs/ai_output.md) — tabel usulan-vs-keputusan-final + alasan teknis
- [`week5_offline_notes/docs/grep_verification.md`](week5_offline_notes/docs/grep_verification.md) — perintah & hasil 3 grep sebelum/sesudah
