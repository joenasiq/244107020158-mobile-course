# Verifikasi Grep — Dependency Rule (Minggu 7)

> **Catatan 6 Des 2026 (audit minggu 9).** Angka `flutter test` di bawah
> (`+22: 13 unit + 9 screenshot`) adalah keadaan minggu 7 pada saat refactor.
> Project ini sudah berubah dua kali sejak itu: review minggu 8 menambahkan
> `add_note_test.dart` (7 test) dan 1 screenshot validasi, sehingga hitungan
> nyata kini **30** (`add_note` 7 + `format` 3 + `get_notes` 2 + `note` 5 +
> `screenshot` 10 + `sync` 3). Grep sterilitas di bawah **sudah dijalankan
> ulang** dengan kontrol positif dan tetap 0 (bukti: `docs/ai-log.md` §9 A.4 di
> salinan minggu 9, dan `08-week-8-mid-project-review/docs/ai-review-vs-keputusan.md`).
> Klaim pasangan `before_*.png` di bawah **berlaku untuk folder ini** — 10 file
> itu ada di `../screenshots/`; yang tidak ada adalah salinan folder minggu 9
> (0 file `before_*`), bukan aslinya.

Dokumentasi ini mencatat hasil tiga pemeriksaan sterilitas codelab minggu 7,
**sebelum** dan **sesudah** refactor. Semua pemeriksaan dijalankan dari root
project `week5_offline_notes/`.

> **Catatan lingkungan**: `rg` (ripgrep) tidak terpasang di mesin ini, jadi
> pola yang sama dijalankan dengan PowerShell `Select-String`. Pola regex-nya
> identik dengan perintah codelab.

## Perintah codelab (verifikasi setelah refactor)

```bash
# 1. Presentation steril dari data mentah (harus NOL hasil)
rg "Dio\(|openDatabase|getDatabasesPath|FlutterSecureStorage|SharedPreferences\.getInstance|jsonDecode" lib/features/*/presentation lib/pages

# 2. Domain steril dari framework & package (harus NOL hasil)
rg "import 'package:flutter|import 'package:dio|import 'package:sqflite|import 'package:firebase" lib/features/*/domain lib/core

# 3. Static analysis + test
flutter analyze
flutter test
```

## Temuan SEBELUM refactor (violations)

Pemeriksaan codelab "Tandai tiga pelanggaran klasik" (diperluas ke seluruh
`lib/` agar lokasi masalah terlihat utuh):

```bash
# A. Widget menyentuh jaringan / database langsung
rg "Dio\(|http\.|openDatabase|SharedPreferences\.getInstance|FlutterSecureStorage" lib/pages lib/widgets
# -> 0 hasil: halaman lama memang tidak menyentuh data langsung (sudah lewat provider)

# B. Mapping/serialisasi tersebar (diperiksa ke seluruh lib)
rg "DateFormat|jsonDecode|\.toIso8601String" lib
# -> 4 hasil, semua di lib/data (bukan di widget):
#    data/prefs.dart:19            DateTime.now().toIso8601String()
#    data/local/note.dart:20       'updated_at': updatedAt.toIso8601String()  (toMap di kelas entity!)
#    data/sync.dart:34             Post.fromJson(jsonDecode(payload))         (parsing JSON di file bebas)
#    data/sync.dart:45             DateTime.now().toIso8601String()
# -> Masalah: kelas Note (yang seharusnya entity) masih membawa toMap/fromMap,
#    dan logika sync + cache posts hidup di satu file `sync.dart` tanpa kontrak.

# C. Instansiasi manual (DI bocor)
rg "Repository\(|Dio\(BaseOptions" lib
# -> 3 hasil:
#    data/providers.dart:12        PrefsRepository()   (impl diinstansiasi manual)
#    data/providers.dart:16        NoteRepository()    (impl diinstansiasi manual)
#    data/repositories/note_repository.dart:11  NoteRepository({openDb})  (konkret, bukan abstrak)
# -> Masalah: interface dan implementasi masih satu kelas; tidak ada kontrak
#    domain yang bisa di-fake.
```

## Hasil SESUDAH refactor (semua lolos)

```powershell
# GREP 1: presentation bebas data mentah
(Get-ChildItem lib -Recurse -Filter *.dart |
  Where-Object { $_.FullName -match '\\presentation\\' } |
  Select-String -Pattern "Dio\(|openDatabase|getDatabasesPath|FlutterSecureStorage|SharedPreferences\.getInstance|jsonDecode").Count
# -> 0

# GREP 2: domain + core bebas framework
(Get-ChildItem lib/features/*/domain, lib/core -Recurse -Filter *.dart |
  Select-String -Pattern "import 'package:flutter|import 'package:dio|import 'package:sqflite|import 'package:firebase").Count
# -> 0

# GREP 3: folder layer-first lama sudah hilang
Test-Path lib/pages    # -> False
Test-Path lib/widgets  # -> False
Test-Path lib/data     # -> False
```

```
flutter analyze   # -> No issues found!
flutter test      # -> 00:17 +22: All tests passed!  (13 unit + 9 screenshot)
```

### Interpretasi

| Grep | Makna | Hasil |
| --- | --- | --- |
| 1 (presentation) | Widget/notifier tidak pernah menyentuh SQLite, Dio, SharedPreferences, atau JSON mentah — hanya membaca state provider | **0** |
| 2 (domain + core) | Domain tidak tahu apa pun tentang Flutter, Dio, SQLite, Firebase — logika bisnis bisa diunit-test murni Dart | **0** |
| 3 (folder lama + analyze + test) | Struktur layer-first global (`lib/data`, `lib/pages`, `lib/widgets`) sudah dipecah per fitur; aplikasi tetap hijau | **lolos** |

Pola import yang **sah** dan justru diharapkan terlihat (bukan pelanggaran):
semua import `sqflite`/`dio`/`shared_preferences` hanya muncul di file
`features/*/data/**` — bukti arah panah dependensi benar (data → domain).

## Bukti perilaku identik (before/after)

Pasangan screenshot (UI sama, struktur berbeda) ada di folder
`../../screenshots/` — file `before_*` disalin apa adanya dari
`05-week-5-local-storage-offline-first/screenshots/`:

| State | Before | After |
| --- | --- | --- |
| daftar + badge dirty | `before_notes_list_dirty.png` | `notes_list_dirty.png` |
| semua tersinkron | `before_notes_list_synced.png` | `notes_list_synced.png` |
| loading | `before_notes_loading.png` | `notes_loading.png` |
| error | `before_notes_error.png` | `notes_error.png` |
| empty | `before_notes_empty.png` | `notes_empty.png` |
| detail catatan | `before_note_detail.png` | `note_detail.png` |
| antrean offline | `before_offline_queue.png` | `offline_queue.png` |
| pengaturan terang | `before_settings_light.png` | `settings_light.png` |
| pengaturan gelap | `before_settings_dark.png` | `settings_dark.png` |

Satu-satunya perbedaan teks yang disengaja: pesan state error. Sebelum
refactor UI mencetak `Gagal memuat catatan: $err` (dengan `$err` yang bisa
berisi `Instance of 'XxxFailure'` bila ada yang lolos). Sesudah refactor,
`Failure` sudah membawa pesan ramah dan `toString()` dioverride, jadi UI
cukup mencetak `'$err'` — lebih ringkas dan tidak bisa menampilkan nama
kelas internal. Lihat `docs/ai_output.md` (keputusan #7).
