# Verifikasi Grep — Dependency Rule (Minggu 7)

> **Kepala dokumen ini ditambahkan 6 Des 2026 (audit minggu 9).**
> File ini **bukan** catatan minggu 9. Ia adalah dokumen verifikasi minggu 7
> yang ikut tersalin bersama folder project `week5_offline_notes/` ke folder
> minggu 9 dan minggu 10 — sehingga pembaca yang membuka
> `09-week-9-ai-assisted-development/…/docs/` bisa mengira ini bukti minggu 9.
>
> Tiga konsekuensi yang harus diketahui sebelum memakai angka di dalamnya:
>
> | Klaim di file ini | Keadaan sebenarnya |
> |---|---|
> | "Bukti pasangan `before_*` / `after` ada di folder `../../screenshots/`" | **Benar untuk salinan minggu 7** (10 file `before_*.png` terverifikasi ada di `07-week-7-clean-architecture/screenshots/`), **salah untuk salinan minggu 9** — folder `09-week-9-ai-assisted-development/screenshots/` berisi 0 file `before_*`. Salinan ini menyimpan klaimnya tanpa buktinya. |
> | `flutter test` → `+22 (13 unit + 9 screenshot)` | Angka minggu 7 pada saat refactor. Folder minggu 9 berisi 30 test saat diwarisi (22 + 5 `search_test` + 3 screenshot pencarian), dan **35** setelah audit 6 Des menambahkan `search_widget_test.dart`. |
> | "`rg` (ripgrep) tidak terpasang di mesin ini, jadi pola dijalankan dengan `Select-String`" | **Tidak berlaku lagi.** `rg --version` → ripgrep 16.0.0 (6 Des 2026). Perintah codelab di bagian atas file ini bisa dijalankan apa adanya — dan sudah dijalankan ulang, termasuk **kontrol positif** yang tidak ada di versi lama: `rg -n "import 'package:flutter" lib/features/notes/presentation` → **8**, `rg -l "import 'package:(sqflite\|dio\|shared_preferences\|firebase)" lib` → **5** file semuanya di `features/*/data/**`. Tanpa kontrol itu, "0 hasil" tidak membedakan "steril" dari "grep salah sasaran". Hasil re-run + kontrol: `docs/ai-log.md` §9 (A.4). |
>
> Isi di bawah dibiarkan apa adanya sebagai rekaman minggu 7.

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
