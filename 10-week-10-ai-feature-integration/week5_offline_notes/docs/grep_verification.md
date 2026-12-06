# Verifikasi Grep — Week 10 (Integrasi AI + Dependency Rule)

Melanjutkan [`grep_verification.md`](../../09-week-9-ai-assisted-development/week5_offline_notes/docs/grep_verification.md)
Minggu 7: aturan sterilitas layer **tetap diperiksa dengan pola yang sama**,
ditambah dua pemeriksaan khusus fitur AI (lapisan `lib/ai/` dan privasi API key).

Semua perintah dijalankan dari root `week5_offline_notes/` pada Windows
(PowerShell). `rg` tidak terpasang di mesin ini.

---

## 0. Jebakan yang membuat verifikasi pertama saya **salah**

Dua kali saya hampir menandatangani bukti yang tidak ada:

```powershell
# SALAH: Select-String tidak punya -Recurse → perintah error, lalu
# cabang "else" mencetak "0 hasil". Angka 0 itu hasil ERROR, bukan hasil grep.
Select-String -Path "lib\features\*\presentation\*.dart" -Pattern "..." -Recurse
```

```
# SALAH: pola include "*/presentation/*" tidak match apa pun → 0 hit
# palsu (false negative). "Tidak ada hasil" ≠ "tidak ada pelanggaran".
grep --include "*/presentation/*"
```

**Aturan yang saya ambil:** sebuah grep yang mengembalikan 0 hanya berarti
kalau ada **kontrol positif** di perintah yang sama — yaitu pola yang
*diketahui ada* harus mengembalikan hasil bukan-nol. Karena itu tiap
pemeriksaan di bawah disertai pasangan "sanity check"-nya.

---

## 1. Layer tetap steril (pola Minggu 7, kini mencakup `lib/ai/`)

### 1.1 Pola infrastruktur mentah di SELURUH `lib/`

```powershell
Get-ChildItem lib -Recurse -Filter *.dart |
  Select-String -Pattern "Dio\(|openDatabase|getDatabasesPath|FlutterSecureStorage|SharedPreferences\.getInstance|jsonDecode|http\.(post|get)"
```

**16 hasil**, semuanya di lapisan yang memang boleh menyentuh infrastruktur:

| Lokasi | Hit | Baris |
| --- | --- | --- |
| `lib/ai/ai_service.dart` | 2 | 206, 277 (`jsonDecode`) |
| `lib/ai/storage/api_key_store.dart` | 4 | 26, 30, 31, 36 (`FlutterSecureStorage`) |
| `lib/features/notes/data/db.dart` | 2 | 10, 11 (`getDatabasesPath`, `openDatabase`) |
| `lib/features/posts/data/dio_client.dart` | 2 | 9, 10 (`Dio`) |
| `lib/features/posts/data/repositories/post_repository_impl.dart` | 2 | 30, 76 |
| `lib/features/settings/data/repositories/prefs_repository_impl.dart` | 4 | 12, 18, 24, 30 |

### 1.2 Yang jatuh di `presentation/` atau `domain/`

```powershell
$g1 = Get-ChildItem lib -Recurse -Filter *.dart | Select-String -Pattern "<pola di atas>"
($g1 | Where-Object { $_.Path -match '\\presentation\\|\\domain\\' }).Count
```

**→ 0.** Ini angka yang sebenarnya dicari: tidak ada satu pun pelanggaran
layer, meski total benturan di seluruh `lib/` naik dari **10** menjadi
**16**. Angka 10 bukan ingatan: perintah yang sama dijalankan pada
`09-week-9-ai-assisted-development/week5_offline_notes/` dan menghasilkan
10 hit yang seluruhnya berada di `features/*/data/`. Tambahan 6 hit
Week 10 seluruhnya milik `lib/ai/` — lapisan baru yang memang diizinkan
menyentuh `http` dan secure storage.

### 1.3 Sanity check (kontrol positif)

Pola yang sama **harus** menemukan sesuatu di `lib/ai/` — kalau tidak, grep
di 1.2 tidak berarti apa-apa. Terbukti: 6 hit berada di `lib/ai/`.
Selain itu, grep `^import` atas `lib/features/chat/providers` mengembalikan
4 hasil (bukan 0), membuktikan pencarian file tersebut benar-benar bekerja.

---

## 2. Domain bebas framework

```powershell
Get-ChildItem lib -Recurse -Filter *.dart |
  Where-Object { $_.FullName -match '\\domain\\' } |
  Select-String -Pattern "import 'package:"
```

**→ 2 hasil**, keduanya:

```
lib/features/notes/domain/repositories/note_repository.dart:13  import 'package:week5_offline_notes/core/failures.dart';
lib/features/posts/domain/repositories/post_repository.dart:8   import 'package:week5_offline_notes/core/failures.dart';
```

Perlu diucapkan persisnya: domain **steril dari framework** (tidak ada
`flutter`, `sqflite`, `dio`, `http`, `firebase`, `flutter_secure_storage`,
`shared_preferences`) ✅ — tetapi **tidak nol-`package:`**. Dua sisanya
adalah URI package milik project sendiri (`core/failures.dart`), yang
sah: core berada di dalam layer paling dalam. Pola codelab
`import 'package:flutter` memang tidak akan pernah cocok dengan ini.

Fitur chat **tidak menambah satu pun** import package ke domain —
jumlahnya tetap 2, sama persis dengan Week 9 diukur dengan perintah yang
sama, jadi bisa dibandingkan apel-ke-apel. `chat_message.dart` hanya
mengimpor `package:flutter/foundation.dart` untuk `@immutable`, dan file
itu berada di `features/chat/models/` (bukan `domain/`).

---

## 3. `lib/ai/` adalah daun, bukan lapisan yang mencuri dependensi

```powershell
Get-ChildItem lib\ai -Recurse -Filter *.dart | Select-String -Pattern "^import"
```

```
ai\ai_service.dart          dart:async, dart:convert, dart:io,
                            package:http, models/*, storage/*
ai\providers\ai_providers.dart  package:flutter_riverpod, ../ai_service.dart
ai\storage\api_key_store.dart   package:flutter_secure_storage
```

Tidak ada satu pun import ke `features/`. Jadi arah dependensi bersih:

```
features/chat/presentation ──→ lib/ai ──→ http / secure_storage
                                    ↯ tidak pernah kembali ke features/
```

`lib/ai/` berkedudukan sama dengan `lib/core/`: infrastruktur bersama
lintas-fitur (chat sekarang, OCR/vision nanti). Keputusan + alasannya di
`docs/ai-log.md` §8.1.

---

## 4. Privasi API key

### 4.1 Tidak ada key di kode sumber

```powershell
Get-ChildItem lib,test -Recurse -Filter *.dart |
  Select-String -Pattern "AIza[0-9A-Za-z_\-]{10,}|apiKey\s*=\s*'|api_key\s*=\s*'"
```

**→ 0 hasil.** Pola `AIza…` adalah bentuk nyata API key Google, jadi ini
kontrol positif sekaligus: kalau key pernah di-hardcode, ia tertangkap.

### 4.2 Key tidak pernah di-log

```powershell
Get-ChildItem lib\ai -Recurse -Filter *.dart |
  Select-String -Pattern "\bprint\(|debugPrint|logger|log\("
```

**→ 0 hasil.**

### 4.3 Key tidak dibaca kembali ke UI

```powershell
Get-ChildItem lib\features\settings\presentation -Recurse -Filter *.dart |
  Select-String -Pattern "read\(|_apiKeyController|hintText"
```

Hasil: `_apiKeyController` hanya dipakai untuk **tulis** (`text.trim()` →
`saveApiKey`, lalu `.clear()`); `hintText` berganti menjadi
`'API Key sudah tersimpan'` ketika key ada; tidak ada pemanggilan yang
mengambil nilai key dari storage. **→ key tidak pernah tampil balik.**

---

## 5. Verifikasi perilaku, bukan hanya grep

Grep tidak bisa membuktikan fitur AI benar-benar aman. Yang membuktikannya
test (`test/ai/ai_service_test.dart`, tanpa jaringan & tanpa plugin native):

| Klaim | Test |
| --- | --- |
| Key tidak masuk body JSON | `expect(capturedBody, isNot(contains('test-key')))` |
| Key lewat query param | `expect(capturedUrl!.queryParameters['key'], 'test-key')` |
| System prompt terpisah dari percakapan | `body['systemInstruction']['parts'][0]['text']` |
| Prompt kosong ditolak | `melempar AiException jika prompt kosong` |
| Konten diblokir safety tidak tampil mentah | `finishReason SAFETY → pesan filter keamanan` |
| Error tak terduga tidak membocorkan detail | `expect(error, isNot(contains('boom')))` (di `chat_test.dart`) |

---

## 6. Status akhir

```bash
flutter analyze
# No issues found!

dart format --output=none --set-exit-if-changed .
# Formatted 47 files (0 changed)

flutter test
# 00:11 +94: All tests passed!
```

Rincian 94: 30 test lama (18 unit + 12 screenshot) + 64 test baru
(29 `ai_service_test` + 24 `chat_test` + 7 `chat_page_test` +
4 screenshot AI).
