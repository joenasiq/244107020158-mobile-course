# Hasil Test — Week 6: Authentication, Security & FCM

Diperbarui **6 Desember 2026** (audit minggu 8 atas minggu 6). Dua gelombang
perubahan masuk: (a) kartu debug token FCM + test pemotongan token
(15 → 25), (b) perbaikan bug deep link foreground + test keputusannya
(25 → 33).

## Ringkasan

| Suite | Jumlah | Status |
|---|---|---|
| `test/auth_push_test.dart` | 11 | ✅ Pass |
| `test/banner_action_test.dart` | 8 | ✅ Pass |
| `test/token_mask_test.dart` | 6 | ✅ Pass |
| `test/home_token_test.dart` | 4 | ✅ Pass |
| `test/screenshot_test.dart` | 4 | ✅ Pass |
| **Total** | **33** | ✅ `00:11 +33: All tests passed!` |

Gerbang mesin (dijalankan 6 Des 2026):

```
$ flutter analyze
No issues found! (ran in 8.7s)

$ dart format --output=none --set-exit-if-changed lib test
Formatted 22 files (0 changed)          # exit 0

$ flutter test
00:11 +33: All tests passed!            # exit 0
```

> **Kenapa `lib test`, bukan `.`**: folder `build/` berisi artefak Gradle
> dengan path melebihi 260 karakter Windows, sehingga `dart format .` crash
> `PathNotFoundException` — bukan karena ada yang salah dengan kode.
> Formatter sudah dijalankan atas seluruh `lib/` + `test/`: **8 file** sempat
> melanggar (7 pada gelombang pertama, 1 lagi setelah `banner_action.dart`
> masuk), kini 0. Jumlah file yang diperiksa naik 20 → 22 karena dua file
> baru (`lib/messaging/banner_action.dart`, `test/banner_action_test.dart`).

## Detail test

### auth_push_test.dart (11)

| # | Test | Yang dijaga |
|---|---|---|
| 1 | `routeFromMessage` data kosong → `/` | fallback rute saat payload tak berisi `route` |
| 2 | route tanpa slash → ditambah `/` | payload FCM sering tanpa leading slash |
| 3 | route dengan slash → dipertahankan | tidak menghasilkan `//pengumuman/3` |
| 4 | data payload membawa `id` pengumuman | kontrak payload gabungan notification+data |
| 5 | login sukses → token tersimpan, state `true` | alur `AuthNotifier` + `TokenStore` |
| 6 | logout → token terhapus, state `false` | `clear()` benar-benar menghapus |
| 7 | login gagal (email invalid) → `AsyncError` | error path tidak silent |
| 8 | refresh token kosong → paksa login ulang | aturan "refresh mati = sesi mati" |
| 9 | `friendlyErrorMessage` timeout → pesan jaringan | exception mentah tidak sampai UI |
| 10 | `friendlyErrorMessage` 401 → "sesi habis" | pemetaan status |
| 11 | non-Dio error → pesan asli tanpa prefix `Exception:` | keterbacaan pesan |

### banner_action_test.dart (8) — baru, hasil audit minggu 8

Suite ini tidak menambah fitur; ia mengunci **keputusan** yang sebelumnya
salah dan tidak punya test sama sekali.

| # | Test | Yang dijaga |
|---|---|---|
| 1 | `resolveBannerTap`: router belum siap → dititipkan | klik di race cold start tidak dibuang |
| 2 | `resolveBannerTap`: payload dilewatkan apa adanya | tidak menduplikasi aturan `routeFromMessage` |
| 3 | `resolveBannerTap`: payload null/kosong → `ignored` | tidak ada navigasi ke rute hantu |
| 4 | `handleBannerPayload`: **replika bug lama** — sebelum handler terpasang, klik hanya menabung | bentuk cacat yang diperbaiki tetap terdokumentasi, bukan dilupakan |
| 5 | `handleBannerPayload`: handler terpasang menghabiskan titipan | tautan cold start dimakan pada sesi yang sama |
| 6 | `handleBannerPayload`: **sesudah handler terpasang, klik menavigasi langsung** | inti perbaikan foreground |
| 7 | `handleBannerPayload`: payload kosong tidak masuk tabungan | `pendingDeepLink` tidak tercemar |
| 8 | `handleBannerPayload`: memasang handler tanpa titipan tidak menavigasi | tidak ada navigasi spontan saat startup |

Catatan teknis: #4 **harus** berjalan sebelum test yang memanggil
`setBannerTapHandler`, karena `_bannerNavigate` adalah state modul yang
bertahan antar-test dalam satu file. Urutannya dijaga dengan `reason` pada
assertion — kalau suatu hari diurut ulang, ia gagal keras dengan pesan yang
menjelaskan caranya memperbaikinya, bukan lolos diam-diam.

Catatan kedua: suite ini mengimpor `push_service.dart` (yang membawa
`firebase_messaging` + `flutter_local_notifications`) dan tetap berjalan
tanpa emulator. Impornya aman selama tidak ada `initialize()`/`show()` yang
memanggil method channel — itu sebabnya keputusan ini layak diekstrak dari
closure plugin.

### token_mask_test.dart (6) — baru

| # | Test | Yang dijaga |
|---|---|---|
| 1 | `null` → keterangan "belum terdaftar" | UI tidak crash sebelum registrasi FCM selesai |
| 2 | string kosong → keterangan yang sama | tidak ada token kosong yang tampak valid |
| 3 | token panjang → 12 karakter pertama + `…` | aturan `kFcmTokenVisibleChars` (ekspektasi **diturunkan dari konstanta**, bukan diketik manual) |
| 4 | token penuh tidak pernah muncul di hasil | sifat yang sebenarnya penting |
| 5 | token ≤ 12 karakter → tetap dipotong (4 karakter) | token uji pendek tidak bocor |
| 6 | token tepat 12 karakter → tidak ditampilkan utuh | regresi off-by-one di batas |

### home_token_test.dart (4) — baru

| # | Test | Yang dijaga |
|---|---|---|
| 1 | token tampil terpotong 12 karakter pertama | kartu Debug merender versi aman |
| 2 | **token penuh tidak ada di widget tree** | memindai *seluruh* `Text`, termasuk fragmen `SECRET_…` dan `APA91b…` — kebocoran paling mudah terjadi di tempat yang tidak kita duga |
| 3 | token belum diterima → UI menyatakan "belum" | keadaan awal dibedakan dari token kosong |
| 4 | judul kartu `Debug · Token FCM` ada | bukti visual tidak hilang tanpa sengaja |

### screenshot_test.dart (4) — PNG ke `../screenshots/`

| File | Halaman |
|---|---|
| `login_page.png` | form login Campus Notify |
| `home_page.png` | Home **plus kartu Debug token FCM terpotong** — bukti syarat "tampilkan token di halaman Debug (terpotong)" sekaligus jaminan screenshot laporan tidak memuat token penuh |
| `announcement_detail.png` | detail pengumuman #3 (deep link) |
| `announcement_deeplink.png` | detail pengumuman #5 (deep link) |

Keempat PNG diverifikasi **berbeda hash-nya** (`Get-FileHash`), jadi tidak ada
bukti duplikat yang menggelembungkan jumlah.

## Catatan

- Test berjalan **tanpa Firebase dan tanpa plugin native**: sesi lewat
  `FakeTokenStore`/`FakeAuthRepository`, token FCM lewat
  `fcmTokenProvider.overrideWith(() => FcmTokenNotifier(token))`.
- Screenshot memakai font Roboto asli + MaterialIcons dari `$env:FLUTTER_ROOT`
  (default test "Ahem" membuat teks tidak terbaca).
- `flutter test` mencetak label progres yang mengulang nama test terakhir per
  isolate — jangan baca rincian dari log progres; pakai tabel di atas
  (dikonfirmasi dengan menghitung `test(`/`testWidgets(` per file).
- **FCM tidak bisa diuji di widget test.** Perilaku banner pada 3 app state
  dan rotasi token tetap harus dicoba di perangkat Android — lihat tabel
  §3 state di `../../README.md`.
