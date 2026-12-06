# WEEK 6: Authentication, Security & Firebase Cloud Messaging

Project: **`campus_notify`** — aplikasi pengumuman kampus dengan login,
penyimpanan token aman, dan push notification FCM + deep link.

---

## Tujuan (dari codelab)

Setelah minggu ini, mahasiswa mampu:

1. menjelaskan alur autentikasi (Firebase Auth / JWT / OAuth) dan perbedaan
   **ID token vs access token vs refresh token**;
2. menyimpan token secara aman dengan **secure storage** dan menerapkan
   **token refresh otomatis**;
3. menjelaskan arsitektur FCM (app server → Firebase → perangkat);
4. meminta **izin notifikasi** dan mengelola **token lifecycle**
   (`register`/`onRegistered` pada `firebase_messaging` 17);
5. membedakan **notification payload vs data payload** dan perilakunya pada
   state **foreground / background / terminated**;
6. menangani **klik notifikasi → deep link** dengan GoRouter, dan
   **topic messaging**;
7. menerapkan prinsip keamanan dasar: **tidak ada secret di kode, tidak ada
   log token penuh**.

---

## Fitur utama

| Fitur | Implementasi |
|---|---|
| Login mock + guard route | `AuthRepository` (siap ditukar Firebase Auth) + `redirect` GoRouter: belum login → `/login`, sudah login ke `/login` → `/` |
| Token aman | `TokenStore` membungkus `FlutterSecureStorage` — **satu-satunya** pintu keluar-masuk token |
| Auto-refresh 401 | Interceptor Dio: 401 → refresh **sekali** → ulangi request; refresh mati → `clear()` → paksa login ulang |
| FCM lifecycle | `requestPermission` → `register()` + `onRegistered` (listener dipasang **sebelum** register) → `subscribeToTopic('pengumuman-kampus')` |
| 3 app state | `onMessage` (banner manual via local notification), `onMessageOpenedApp`, `getInitialMessage()` — ketiganya berakhir di **satu** fungsi parsing rute dan **satu** fungsi navigasi `go` |
| Deep link | payload gabungan `notification` + `data.route` → `routeFromMessage()` → `router.go('/pengumuman/:id')`. Klik banner foreground ditangani `handleBannerPayload` → `setBannerTapHandler` (**diperbaiki di audit minggu 8** — dulu tidak menavigasi pada sesi itu) |
| Background handler | fungsi **top-level** + `@pragma('vm:entry-point')`, tidak menyentuh `BuildContext`/Riverpod |
| Halaman debug token | kartu di Home menampilkan token **terpotong 12 karakter** (`maskFcmToken`) |
| Pesan error ramah | `friendlyErrorMessage()` memetakan `DioException` → String; UI tidak menerima exception mentah |

---

## Verifikasi mesin

```bash
cd 06-week-6-authentication-security-fcm/campus_notify
$env:PUB_CACHE    = "C:\PubCache"        # lingkungan mesin ini
$env:FLUTTER_ROOT = "C:\Users\H P\flutter"  # dipakai test font screenshot

flutter analyze
# No issues found!

dart format --output=none --set-exit-if-changed lib test
# Formatted 22 files (0 changed)         # exit 0

flutter test
# 00:11 +33: All tests passed!           # exit 0
```

> `dart format .` pada level project **sengaja tidak dipakai** di sini: folder
> `build/` berisi artefak Gradle dengan path melebihi batas 260 karakter
> Windows, sehingga formatter crash `PathNotFoundException`. Ruang lingkup
> dipersempit ke `lib test` — yang memang satu-satunya kode yang kita rawat.
> (Sebelumnya 8 dari 22 file melanggar; sudah dilunaskan.)

### Rincian 33 test

| Suite | Test | Membuktikan |
|---|---|---|
| `test/auth_push_test.dart` | 11 | `routeFromMessage` (kosong/tanpa slash/dengan slash/payload id), login–logout–login-gagal, refresh mati → paksa login, `friendlyErrorMessage` (timeout/401/non-Dio) |
| `test/banner_action_test.dart` | 8 | keputusan klik banner: navigasi langsung sesudah handler terpasang, penitipan pada race cold start, payload kosong diabaikan — termasuk **replika bug lama** |
| `test/token_mask_test.dart` | 6 | token penuh **tidak pernah** keluar dari `maskFcmToken`, termasuk token pendek & batas tepat 12 karakter |
| `test/home_token_test.dart` | 4 | kartu debug merender token terpotong, **token penuh tidak ada di widget tree**, keadaan belum terdaftar |
| `test/screenshot_test.dart` | 4 | PNG login / home+token / detail / detail deep link |

**Semua test berjalan tanpa Firebase dan tanpa memanggil method channel** —
token dan sesi disuntik lewat `FakeTokenStore`/`FakeAuthRepository` dan
`fcmTokenProvider.overrideWith(...)`. Karena itu tidak ada test yang
membutuhkan emulator, `google-services.json`, atau kunci asli.

Satu nuansa yang perlu jujur dicatat: `banner_action_test.dart` **mengimpor**
`push_service.dart`, yang membawa `firebase_messaging` dan
`flutter_local_notifications`. Impornya aman karena kedua plugin hanya
menyentuh platform saat `initialize()`/`show()`/`register()` dipanggil — dan
suite itu tidak memanggil ketiganya, hanya fungsi keputusan murni. Justru
itu alasannya keputusan klik banner diekstrak keluar dari closure plugin.

---

## Screenshots

Empat PNG pertama dihasilkan otomatis oleh `flutter test` (widget test →
PNG lewat `RenderRepaintBoundary`), bukan tangkapan layar manual — jadi
deterministik dan bisa di-regenerate kapan saja dengan `flutter test`.

| Bukti | File | Asal | Isi |
|---|---|---|---|
| Halaman login | `login_page.png` | `screenshot_test.dart` | form + validasi email/password |
| Home **+ token FCM terpotong** | `home_page.png` | `screenshot_test.dart` | kartu *Debug · Token FCM* menampilkan 12 karakter pertama; token penuh tidak ada di gambar |
| Detail pengumuman | `announcement_detail.png` | `screenshot_test.dart` | target deep link `/pengumuman/3` |
| Detail pengumuman (deep link lain) | `announcement_deeplink.png` | `screenshot_test.dart` | `/pengumuman/5` |
| Keluaran test | `test.png` | **manual**, 18-Nov | lihat catatan di bawah |

![Halaman login](screenshots/login_page.png)
![Home dengan token FCM terpotong](screenshots/home_page.png)
![Detail pengumuman #3](screenshots/announcement_detail.png)
![Detail pengumuman #5 via deep link](screenshots/announcement_deeplink.png)

**Verifikasi asal-usul (6 Des 2026).** Keempat PNG widget test berukuran
**786×1704** — persis `tester.view.physicalSize` yang di-set
`captureApp()` — dan keempatnya punya hash SHA-256 berbeda, jadi tidak ada
bukti duplikat yang menggelembungkan jumlah.

`test.png` **berbeda jenis buktinya** dan dicatat apa adanya: ukurannya
744×92 (rasio 8,09 — strip lebar, bukan layar HP 0,46), masuk repo lewat
commit `bcc0cb2` tanggal 18-Nov, dan **tidak ada satu pun kode yang
menuliskannya**. Bentuknya cocok dengan potongan output terminal, tetapi
isinya tidak dapat diverifikasi penulis remediation ini (lihat batas
verifikasi berikut). Perlakukan sebagai artefak laporan lama: manusia yang
membaca README ini yang harus memastikan isinya masih cocok dengan
`+33` sekarang — kemungkinan besar tidak, karena angka test sudah berubah
dua kali sejak 18-Nov.

> **Batas verifikasi**: penulis portofolio ini memakai model teks-murni tanpa
> visi, jadi kelima PNG di atas **tidak dilihat**. Yang dibuktikan adalah
> *ter-render* dan *berasal dari mana* (test hijau + dimensi sesuai
> `physicalSize` + hash berbeda + ukuran wajar). Konfirmasi visual tetap
> harus dilakukan manusia.

---

## Tabel pengujian 3 app state (syarat wajib codelab)

Codelab mensyaratkan tabel ini **diisi hasil uji**, bukan teori. Kode untuk
ketiga state sudah ada dan sudah diverifikasi oleh test pada level parsing;
yang **belum** adalah perilaku aslinya di perangkat, karena sesi ini tidak
menjalankan emulator/perangkat. Dibedakan jujur di bawah.

| State | Handler di kode | Rute saat klik | Status kode | Status bukti perangkat |
|---|---|---|---|---|
| **Foreground** | `FirebaseMessaging.onMessage` → `_local.show(payload: route)` → `onDidReceiveNotificationResponse` → `handleBannerPayload` | **langsung** `router.go(payload)` (via `setBannerTapHandler`) | ✅ ada & ✅ teruji (8 test) | ⏳ belum diuji |
| **Background** | `FirebaseMessaging.onMessageOpenedApp` → `go(routeFromMessage(data))` | `/pengumuman/:id` | ✅ ada | ⏳ belum diuji |
| **Terminated** | `FirebaseMessaging.instance.getInitialMessage()` → `go(routeFromMessage(data))` | `/pengumuman/:id` | ✅ ada | ⏳ belum diuji |

### Temuan audit minggu 8: jalur foreground sebelumnya tidak menavigasi

Versi 18-Nov tabel ini menulis kolom foreground
"`pendingDeepLink` → `handleTerminated` saat startup berikutnya" — dan
menandainya ✅ sebagai perilaku yang benar. Itu **bug**, didokumentasikan
sebagai desain. Bukti struktural pada kode ter-commit:

| Baris (HEAD) | Kode | Peran |
|---|---|---|
| `push_service.dart:53` | `pendingDeepLink = response.payload;` | **satu-satunya** aksi saat user menekan banner |
| `push_service.dart:131` | `if (pendingDeepLink != null) go(...)` | **satu-satunya** pembaca — di dalam `handleTerminated()` |
| `main.dart:66` | `await handleTerminated(...)` | dipanggil **sekali**, saat startup |

Penulis berjalan *setelah* startup (dipicu klik user), pembaca berjalan
*sebelum* startup selesai. Irisannya kosong → klik pada sesi itu tidak
menavigasi apa pun (**silent**), dan payload terdampar ke peluncuran
**berikutnya**, di mana ia menavigasi user ke pengumuman basi tanpa dia
menekan apa pun (salah waktu). Nol test menyentuh jalur ini, sehingga
`flutter test` hijau tetap bisa berbohong tentang deep link foreground.

Akar masalahnya bukan ketelitian menulis, melainkan **urutan
inisialisasi**: plugin local notification disiapkan di `main()` langkah 3,
sebelum GoRouter dibuat di langkah 6 — jadi pada saat closure klik ditulis
tidak ada navigator yang bisa dipanggil. Penabungan ke variabel global
tampak sebagai satu-satunya pilihan; yang hilang adalah pemilik yang
mengambil tabungan itu.

Perbaikannya mengekstrak keputusan ke fungsi murni `resolveBannerTap()`
(`lib/messaging/banner_action.dart`, pola Refactoring #2), memasang
`setBannerTapHandler(go)` setelah router ada, dan menjadikan
`handleBannerPayload()` titik keputusan tunggal yang dipanggil closure
plugin **dan** test. `pendingDeepLink` turun status jadi pengaman race
cold start saja. Uraian penuh:
[`campus_notify/docs/push_behavior.md`](campus_notify/docs/push_behavior.md) §4.

Yang **sudah** terbukti tanpa perangkat: `routeFromMessage` memetakan
`{'route': 'pengumuman/3'}` → `/pengumuman/3` dan `{}` → `/` (4 test), dan
keputusan klik banner foreground sekarang menavigasi langsung atau
menitipkan sesuai cabang yang diuji (8 test). Karena ketiga state memanggil
fungsi parsing yang sama, bukti parsing berlaku untuk ketiganya — yang belum
terbukti hanyalah bahwa **sistem** menampilkan banner dan menyerahkan kliknya
ke handler tersebut.

### Matriks pengujian wajib (format persis codelab)

Codelab mensyaratkan tabel dengan kolom *Yang diharapkan* dan *Cara uji*.
Ditulis apa adanya di bawah, dilengkapi kolom status supaya tidak terlihat
lebih selesai daripada kenyataannya:

| State | Yang diharapkan | Cara uji | Status |
|---|---|---|---|
| **Foreground** | Banner lokal muncul, klik masuk ke `/pengumuman/3` | Aplikasi terbuka, kirim dari console/backend | ⏳ banner belum teruji di perangkat; **keputusan kliknya sudah teruji** (8 test — dan dulu salah) |
| **Background** | Banner sistem muncul, klik masuk ke rute yang benar | Tekan Home, kirim, klik banner | ⏳ belum diuji |
| **Terminated** | Aplikasi terbuka ke rute yang benar via `getInitialMessage` | Swipe-close aplikasi, kirim, klik banner | ⏳ belum diuji |

Bukti yang diminta codelab: `screenshots/fcm-console-test.png` (hasil kirim
pertama dari Firebase Console). **File itu belum ada** — tidak bisa dibuat
tanpa perangkat + Console yang benar. Dicatat sebagai hutang (§Batasan #9),
bukan ditambal dengan screenshot lain yang bukan hasil uji console.

### Bug foreground itu diwarisi dari kode referensi codelab

Penting untuk catatan review: cacat ini **bukan** halusinasi AI maupun
kecerobohan saat mengetik. Codelab §"Tiga handler + contoh payload gabungan"
menulis polanya sendiri:

```dart
// §2 — inisialisasi local notification
onDidReceiveNotificationResponse: (response) {
  pendingDeepLink = response.payload;                // hanya menabung
},

// §2 — handleTerminated
if (pendingDeepLink != null) go(pendingDeepLink!);   // dibaca hanya saat startup
```

Tabel error codelab bahkan mengobati gejala yang bersebelahan — "*Klik
notifikasi tidak navigasi (terminated)* → panggil `handleTerminated` setelah
router siap" — tetapi tidak membahas klik banner **foreground** pada sesi yang
sama. Jadi mengikuti codelab baris-per-baris menghasilkan kode yang lolos
review manusia dan tetap salah. Yang membedakannya dari salinan adalah grep
struktural ("siapa membaca variabel ini, dan kapan?"), bukan pembacaan
sekilas — dan itu juga pelajaran yang dibawa ke review minggu 8.

### Cara menutup ⏳ (5 menit per state, butuh perangkat Android + Firebase Console)

1. `flutter run` di **perangkat fisik** (emulator tanpa Google Play Services
   membuat registrasi FCM tidak menghasilkan token — `register()` diam-diam
   tidak pernah mengemisi apa pun ke `onRegistered`, jadi kartu Debug tetap
   berbunyi "belum terdaftar"; ini gejala di tabel error codelab).
2. Kirim test message dari Firebase Console → *Messaging* → campaign baru,
   payload gabungan:
   ```json
   { "notification": { "title": "Jadwal kuliah berubah",
                       "body": "Kelas Mobile pindah ke Ruang A2 jam 13.00" },
     "data": { "route": "/pengumuman/3", "id": "3" } }
   ```
3. Ulangi tiga kali: (a) aplikasi terbuka → harus muncul banner **lokal**,
   dan **tekan banner itu pada sesi yang sama** → harus langsung pindah ke
   `/pengumuman/3` (inilah yang dulu gagal: klik tidak berefek apa pun);
   (b) tekan Home → banner **sistem** → klik → `/pengumuman/3`;
   (c) swipe-close aplikasi → klik banner → harus mendarat di `/pengumuman/3`.
   Untuk (a), pastikan juga **tidak ada** teleport ke pengumuman basi saat
   membuka aplikasi biasa pada percobaan berikutnya — itu gejala lama.
4. Tangkap tiga screenshot ke `screenshots/fcm_fg.png`, `fcm_bg.png`,
   `fcm_term.png`, lalu ganti ⏳ di tabel ini dengan ✅.
5. **Uji rotasi token**: *Clear data* aplikasi → jalankan ulang → pastikan
   kartu Debug menampilkan 12 karakter yang **berbeda** (bukti
   `onRegistered` benar-benar mengirim token baru, bukan hanya sekali).

Detail mekanisme tiap state: [`campus_notify/docs/push_behavior.md`](campus_notify/docs/push_behavior.md).

---

## Keamanan (checklist verifikasi codelab)

| Aturan | Status | Bukti (perintahnya bisa dijalankan ulang) |
|---|---|---|
| Token hanya di `flutter_secure_storage` | ✅ | `import 'package:flutter_secure_storage'` hanya ada di **1 file**: `lib/data/token_store.dart`. Pemanggilan `_storage.write/read` juga hanya di sana (baris 20, 21, 25, 28). Tidak ada `SharedPreferences.getInstance` di `lib/` (**0 hit**) dan paket `shared_preferences` tidak ada di `pubspec.yaml` (**0 hit**). ⚠️ Catatan cara grep: mencari teks `SharedPreferences` di `lib/` memberi **3 hit** — ketiganya komentar/teks-UI yang menyatakan *larangannya* (`auth_repository.dart:10`, `token_store.dart:4`, `home_page.dart:62`), bukan pemakaian. Klaim yang benar adalah "0 **pemanggilan**", bukan "0 **teks**" |
| Token tidak di-hardcode | ✅ | tidak ada literal token; sesi mock dinamai eksplisit: `'mock-access-for-$email'` (`auth_repository.dart:37`), `'mock-refresh-for-$email'` (:38), `'mock-access-renewed-${…}'` (:47) |
| Token tidak di-log penuh | ✅ | `debugPrint('FCM token: ${maskFcmToken(token)}')` (`main.dart:69`) — 12 karakter + `…`; 6 test `token_mask_test.dart` |
| Token tidak tampil penuh di screenshot | ✅ | kartu Debug memakai `maskFcmToken`; `home_token_test.dart` memindai **seluruh** `Text` di tree dan menegaskan string penuh (`SECRET_JANGAN_BOCOR`, `APA91bFlmZ9TKHdUqPq0xY`) tidak ada |
| Refresh token tidak lewat query URL | ✅ | refresh hanya lewat method `AuthRepository.refresh()` (titik tempel body POST HTTPS saat backend nyata ada) |
| 401 → refresh sekali → retry; gagal → logout | ✅ | `api_client.dart` `onError` (baris 27–43): baca refresh (:29) → `null`? `handler.next(e)` (:30) → refresh (:32) → simpan (:33) → `dio.fetch` ulang (:34) → `handler.resolve(retry)` (:37) → `catch` → `store.clear()` (:40) |
| `google-services.json` di repo | ⚠️ **dilema disengaja** | file ini **bukan** secret (API key Android client bisa diekstrak dari APK apa pun), dan tanpanya aplikasi tidak jalan. Tapi repo publik + file ini = ajakan abuse kuota. Keputusan: **pertahankan** untuk keperluan demo kuliah, **rotasi key di Firebase Console** sebelum repo dipakai melamar kerja. Lihat §Batasan |

### Backend `POST /devices`

Codelab meminta token dikirim ke backend. **Backend kampus tidak ada** pada
minggu ini, jadi titik kirim didokumentasikan, bukan dipalsukan:

```
POST /devices
Content-Type: application/json
Authorization: Bearer <access token>

{ "fcm_token": "<token hasil onRegistered>", "platform": "android" }
```

Tempatnya di `main.dart` → callback `initFcmToken(onToken:)`, ditandai
komentar `(c)`. `Dio` yang dipakai sudah membawa interceptor auto-refresh,
sehingga pengiriman token otomatis ikut perilaku 401 yang benar ketika
backend nyata terpasang.

---

## AI Challenge

Prompt, output awal, dan keputusan tercatat di
[`campus_notify/docs/ai_prompt.md`](campus_notify/docs/ai_prompt.md) dan
[`campus_notify/docs/ai_output.md`](campus_notify/docs/ai_output.md).
Jawaban atas AI Verification Checklist codelab:

- **Apakah background handler fungsi top-level dengan `@pragma('vm:entry-point')`?**
  Ya — `firebaseMessagingBackgroundHandler` di `lib/messaging/push_service.dart:196`
  (anotasi `@pragma` di baris 195), bukan method kelas. Isinya sengaja kosong
  (catat/simpan ringan saja); navigasi dilakukan saat klik, karena isolate
  background tidak punya `BuildContext` maupun Riverpod. Nomor baris ini
  hasil grep ulang 6 Des 2026 — versi 18-Nov menulis `:151` dan sudah
  tidak berlaku setelah perbaikan foreground menambah ~45 baris di file
  yang sama.

- **Apakah token benar-benar dikirim ke backend, bukan hanya dicetak ke log?**
  **Belum — ini batas jujur minggu ini.** Listener `onRegistered` memasang
  callback yang memanggil `onToken(token)` setiap rotasi, dan callback di
  `main.dart` sudah menerbitkan token ke halaman Debug + log terpotong, tapi
  baris pengiriman `POST /devices` hanya **didokumentasikan** karena backend
  tidak ada. Yang terbukti secara mekanis: listener dipasang **sebelum**
  `register()` (satu-satunya cara tidak melewatkan token pertama) dan
  dipanggil ulang setiap emisi.

- **Apakah foreground memakai local notification manual?**
  Ya — `listenForeground()` mendengarkan `FirebaseMessaging.onMessage` lalu
  `_local.show(...)` dengan channel `pengumuman`. Tanpa ini banner **tidak**
  muncul saat aplikasi terbuka (gejala di tabel error codelab).

- **Apakah klik dari ketiga state masuk ke rute yang benar?**
  Ketiga jalur ada, memakai **satu** fungsi murni `routeFromMessage` +
  **satu** fungsi navigasi `go` (`main.dart:81`) yang diberikan ke
  `listenForeground`, `setBannerTapHandler`, dan `handleTerminated` — jadi
  deep link FCM dan GoRouter tidak bisa berselisih.
  **Jawaban jujur versi audit: yang foreground pernah tidak benar.**
  Background dan terminated langsung memanggil `go(...)`, tetapi klik
  foreground (banner lokal) hanya menabung ke `pendingDeepLink` yang
  pembacanya tunggal dan hanya berjalan saat startup — sehingga klik pada
  sesi itu tidak menavigasi apa pun. Diperbaiki 6 Des 2026; pembuktiannya
  sekarang: 4 unit test fungsi parsing + 8 test keputusan klik banner
  (`banner_action_test.dart`), termasuk replika bentuk bug lamanya.
  Pembuktian di perangkat tetap ⏳ (lihat tabel 3 state).

- **Apakah token/secret tidak di-hardcode dan tidak di-log penuh?**
  Ya, dan sekarang **ditegaskan oleh test**, bukan hanya oleh niat:
  `maskFcmToken` adalah satu-satunya tempat aturan potong token hidup,
  dipakai UI maupun log. 10 test (6 unit + 4 widget) menjaganya.

### Yang ditolak/dikoreksi dari usulan AI

| Usulan AI | Keputusan | Alasan |
|---|---|---|
| `FirebaseMessaging.instance.getToken()` + `onTokenRefresh` | ❌ **ditolak** | deprecated di `firebase_messaging` 17.0.0 — diverifikasi ke source paket terpasang: keduanya bertanda `@Deprecated('Use register() and onRegistered instead.')` (`lib/src/messaging.dart:161,173`) |
| Simpan access/refresh di `SharedPreferences` agar "mudah dibaca saat debug" | ❌ **ditolak** | SharedPreferences = XML plaintext; refresh token bocor lewat backup/root. Ini justru inti materi keamanan minggu 6 |
| Tampilkan token penuh di halaman Debug supaya "bukti screenshot jelas" | ❌ **ditolak** | codelab melarang token penuh di screenshot. Yang dibuat: kartu debug **terpotong** + test anti-kebocoran |
| `StateProvider` untuk token FCM | ❌ **ditolak** | Riverpod 3 memindahkan `StateProvider` ke `legacy.dart` (tidak diekspor dari `flutter_riverpod.dart`) — analyzer menolak; diganti `NotifierProvider` sesuai aturan portofolio |
| `image`/`largeIcon` pada `AndroidNotificationDetails` | ❌ tidak dipakai | butuh aset + kanal terkonfigurasi; tidak menambah nilai untuk demo pengumuman teks |

### Temuan audit minggu 8 atas minggu 6 (bukan usulan AI)

Perbedaan penting untuk catatan AI Challenge: temuan berikut **tidak**
datang dari reviewer AI, melainkan dari menjalankan grep atas kode
ter-commit. Ia dicetak di sini supaya laporan minggu 6 tidak terlihat
"lebih bersih daripada aslinya".

| Temuan | Level | Bukti | Tindak lanjut |
|---|---|---|---|
| Klik banner foreground tidak pernah menavigasi pada sesi itu | **Blocker** (fitur codelab tidak jalan) | penulis `push_service.dart:53`, pembaca `:131` di dalam `handleTerminated()`, pemanggil `main.dart:66` sekali saat startup — irisan kosong | ✅ diperbaiki: `resolveBannerTap` murni + `setBannerTapHandler(go)` + 8 test |
| `pendingDeepLink` didokumentasikan sebagai fitur (`push_behavior.md` lama baris 7 & 18) | **Blocker** (dokumen menyesatkan reviewer) | teks lama: "`pendingDeepLink` → router" di tabel ringkasan | ✅ dikoreksi + §4 penjelasan akar masalah |
| Nol test menyentuh jalur klik banner, meski `flutter test` hijau | **Blocker** (test tidak mencakup syarat codelab) | di HEAD `push_service.dart` hanya diimpor **1 file**: `lib/main.dart`. Tiga file test lama (`auth_push_test`, `screenshot_test`, `fakes`) tidak ada yang mengimpornya (0 hit masing-masing; positive control: `auth_push_test` memang mengimpor `route_parser.dart`, jadi grep-nya hidup) | ✅ `banner_action_test.dart` — sekarang `push_service.dart` diimpor 2 file: `lib/main.dart` + test |
| Klaim README "tidak ada `SharedPreferences` di `lib/`" salah secara harfiah (3 hit teks, semuanya larangan) | saran (ketepatan klaim) | grep `SharedPreferences` → 3 hit: `auth_repository.dart:10`, `token_store.dart:4`, `home_page.dart:62` | ✅ klaim diubah menjadi "0 **pemanggilan** + 0 paket di pubspec" |

---

## Struktur

```
campus_notify/
├── lib/
│   ├── main.dart                     # init Firebase + router + push (UI dulu, FCM belakangan)
│   ├── router.dart                   # GoRouter + redirect guard auth
│   ├── routes.dart                   # AppRoutes — satu sumber kebenaran path (Refactoring #1)
│   ├── data/
│   │   ├── token_store.dart          # pembungkus FlutterSecureStorage
│   │   ├── auth_repository.dart      # mock login/refresh, titik ganti Firebase Auth
│   │   ├── api_client.dart           # Dio + interceptor 401 auto-refresh
│   │   └── api_errors.dart           # DioException → pesan ramah (Refactoring #3)
│   ├── messaging/
│   │   ├── push_service.dart         # permission, register/onRegistered, 3 state, topic
│   │   ├── route_parser.dart         # routeFromMessage() murni (Refactoring #2)
│   │   ├── token_mask.dart           # maskFcmToken() — aturan potong token
│   │   └── banner_action.dart        # resolveBannerTap() murni — keputusan klik banner (BARU, audit mg 8)
│   ├── providers/
│   │   ├── auth_provider.dart        # AuthNotifier + retry: null
│   │   └── push_providers.dart       # FcmTokenNotifier
│   └── pages/
│       ├── login_page.dart
│       ├── home_page.dart            # + kartu Debug token FCM
│       └── announcement_page.dart    # target deep link
├── test/
│   ├── fakes.dart                    # FakeTokenStore + FakeAuthRepository
│   ├── auth_push_test.dart           # 11 test
│   ├── banner_action_test.dart       # 8 test (BARU, audit mg 8)
│   ├── token_mask_test.dart          # 6 test
│   ├── home_token_test.dart          # 4 test
│   └── screenshot_test.dart          # 4 PNG
├── docs/
│   ├── ai_prompt.md · ai_output.md   # prompt + output + keputusan
│   ├── push_behavior.md              # mekanisme 3 app state + lifecycle token v17 + §4 bug foreground
│   └── test_results.md               # keluaran test (33)
└── android/app/google-services.json  # konfigurasi Firebase (lihat §Keamanan)
```

---

## Stack Teknologi

- **Flutter / Dart** — Material 3, `colorSchemeSeed: Colors.indigo`
- **Riverpod 3.4.3** — `AsyncNotifier` / `Notifier`, `retry: (retryCount, error) => null`
- **GoRouter 18** — guard `redirect` + deep link `/pengumuman/:id`
- **firebase_core 5** + **firebase_messaging 17** — FCM (`register`/`onRegistered`)
- **flutter_local_notifications 22.3** — banner foreground (named params `settings:`, `id:`, `notificationDetails:`, `payload:`)
- **flutter_secure_storage 11.2** — access/refresh token (Android Keystore / iOS Keychain)
- **Dio 5.11** — interceptor auto-refresh
- **Tanpa mockito/build_runner** — fake tulisan tangan + `ProviderScope.overrideWith`

---

## Cara Menjalankan

```bash
cd 06-week-6-authentication-security-fcm/campus_notify
flutter pub get
flutter run          # WAJIB perangkat fisik/emulator ber-Google Play
```

Login mock menerima email berisi `@` + password ≥ 6 karakter
(`AuthRepository`), lalu menyimpan token simulasi ke secure storage —
jadi **fitur auth bisa dicoba tanpa backend**, sedangkan push memerlukan
Firebase Console yang benar.

Urutan inisialisasi di `main.dart` penting dan sengaja:
`Firebase.initializeApp()` → daftarkan background handler → local
notification → baca status auth → buat router → **`runApp` dulu** → baru
`_initPushNotifications()`. FCM tidak memblokir render layar pertama.

Urutan itu juga yang melahirkan bug foreground: plugin local notification
sudah menerima klik sebelum router ada. Karena itu `main()` sekarang
memanggil `setBannerTapHandler(go)` **setelah** GoRouter tersedia — satu
baris yang menutup celah antara "plugin siap" dan "router siap".

---

## Refleksi

### Mengapa refresh token tidak boleh disimpan di SharedPreferences? Apa risikonya bila bocor?

`SharedPreferences` adalah file XML/plist **plain text** di direktori aplikasi
— terbaca oleh proses ber-`root`, oleh backup adb, dan oleh aplikasi lain yang
memiliki akses storage lawas. `flutter_secure_storage` menyimpannya di Android
Keystore/iOS Keychain yang terenkripsi dan terikat perangkat.

Risikonya berlipat karena sifat refresh token itu sendiri: umurnya panjang
(minggu ini dilambangkan 7 hari) dan tujuannya **menghasilkan access token baru
tanpa login ulang**. Artinya satu refresh token yang bocor = penyerang bisa
masuk berulang kali tanpa pernah menyentuh kata sandi, dan **tidak ada yang
bisa mendeteksinya dari log login**. Access token yang bocor lebih sempit
dampaknya (15 menit, dan bisa dipaksa mati dengan revoke). Karena itu aturannya
bukan "jangan simpan", melainkan: simpan di secure storage, kirim hanya lewat
body POST HTTPS (tidak pernah query URL — URL ter-log di proxy/CDN), dan siapkan
jalur revoke.

### Apa yang rusak bila `onTokenRefresh` diabaikan selama satu semester?

Backend terus mengirim push ke **registration token lama**. FCM tidak
mengembalikan error yang menarik perhatian — pesan ke token basi hanya
diam-diam tidak sampai (atau, pada beberapa kondisi, dibalas sukses palsu oleh
API v1 karena token masih terdaftar sesaat). Gejalanya: *notifikasi bekerja di
HP milik developer, lalu berhenti sendiri pada sebagian pengguna* setelah
mereka reinstall, clear data, atau rotate token. Yang paling mahal: ini
terlihat seperti bug jaringan atau bug perangkat, sehingga debugging dimulai di
tempat yang salah. Karena itu dua hal di minggu ini bukan basa-basi: listener
`onRegistered` dipasang **sebelum** `register()` (kalau tidak, token pertama
hilang sebelum ada yang mendengar), dan pengirimannya idempoten per token.

### Kapan memakai topik dan kapan memakai token perangkat?

**Topik** untuk broadcast yang isinya sama untuk banyak orang dan keanggotaan
nya tidak perlu diaudit: pengumuman akademik seluruh angkatan, jadwal
ubah ruang, pemberitahuan gangguan layanan. Contoh minggu ini:
`pengumuman-kampus`. Biayanya murah (satu kirim, banyak penerima) tapi
kita tidak tahu siapa yang menerima.

**Token perangkat** untuk pesan personal: nilai akhir per mahasiswa,
tagihan SPP, undangan wawancara, notifikasi DM. Topik tidak bisa
menarget satu orang, dan mengirim hal personal ke topik = membocorkan data
ke siapa pun yang berlangganan. Aturan praktis yang saya pakai: *kalau
isinya menyebut "kamu", itu token; kalau isinya menyebut "semua", itu topik.*

### Bagian mana dari draf AI yang Anda tolak atau perbaiki, dan mengapa?

Empat ditolak, dan semuanya **terdengar masuk akal** — itu sebabnya berbahaya:

1. `getToken()`/`onTokenRefresh` — usulan ini benar untuk `firebase_messaging`
   ≤ 16 dan salah untuk 17 yang dipakai project ini. Penolakannya tidak
   berdasarkan opini: saya buka source paket terpasang dan menemukan anotasi
   `@Deprecated('Use register() and onRegistered instead.')`.
2. Token di `SharedPreferences` "biar gampang debug" — menolak demi aturan
   keamanan yang justru menjadi tujuan pembelajaran minggu ini.
3. Token penuh di halaman Debug "supaya buktinya jelas" — melanggar larangan
   eksplisit codelab; solusinya kartu **terpotong** + test anti-kebocoran.
4. `StateProvider` untuk token FCM — tidak tersedia di ekspor utama Riverpod 3.

Satu perbaikan yang bukan penolakan: draf AI menempatkan seluruh inisialisasi
FCM **sebelum** `runApp`, sehingga layar pertama menunggu jaringan + izin
notifikasi. Saya ubah menjadi render dulu, push belakangan.

---

## Batasan (yang belum terbukti minggu ini)

| # | Belum terbukti | Alasan | Penutup |
|---|---|---|---|
| 1 | Banner **muncul** di 3 app state | Tidak ada perangkat/emulator pada sesi ini; semua test memakai fake | Tabel §3 state + langkah 1–5. Catatan: **keputusan setelah banner ditekan** sudah teruji (8 test) — yang belum hanya penampilan bannernya oleh sistem |
| 2 | Rotasi token benar-benar terkirim ulang | `onRegistered` tidak bisa dipicu di widget test | Clear data aplikasi lalu bandingkan 12 karakter di kartu Debug |
| 3 | `POST /devices` berfungsi | Backend tidak ada — hanya endpoint + kontrak didokumentasikan | Pasang backend (atau JSONPlaceholder) lalu isi titik **(c)** di `main.dart:70` (callback `onToken` sudah bertanda (a)/(b)/(c) supaya jelas mana yang masih kosong) |
| 4 | Firebase Auth nyata | Sengaja mock: codelab mengizinkan mock auth + JWT simulasi, dan pola repository-nya identik | Ganti `AuthRepository.login()` dengan `FirebaseAuth.instance.signInWithEmailAndPassword` |
| 5 | iOS (APNs) | Hanya konfigurasi Android (`google-services.json`) yang ada | Butuh `GoogleService-Info.plist` + APNs key di Firebase Console |
| 6 | Tampilan visual screenshot | Model tanpa visi — gambar tidak dilihat | Buka `screenshots/` secara manual |
| 7 | `google-services.json` di repo publik | File diperlukan agar aplikasi jalan, tapi mengundang abuse kuota | Rotasi API key di Console sebelum repo dipakai melamar kerja, atau pindahkan ke secret storage CI |
| 8 | Isi `screenshots/test.png` | 744×92, masuk 18-Nov lewat `bcc0cb2`, tidak dihasilkan kode apa pun — angka test di dalamnya pasti sudah basi (kini `+33`) | Regenerate dari output `flutter test` terbaru, atau hapus dan ganti dengan blok kode keluaran test di README |
| 9 | **`screenshots/fcm-console-test.png`** — bukti kirim pertama dari Firebase Console (diminta eksplisit oleh codelab §"Uji kirim pertama") | Butuh perangkat + Console; tidak ada yang bisa disimulasikan dari kode | Jalankan langkah 1–5 §"Cara menutup ⏳", lalu simpan dengan nama file **persis** itu |

> **Ringkasan kejujuran**: minggu 6 dinilai dari *pembuktian perilaku nyata*
> (screenshot + log), bukan dari kode yang dihasilkan. Kode dan test untuk
> seluruh mekanisme sudah hijau; **bukti perangkat masih ⏳** dan itulah
> pekerjaan yang tersisa — bukan formalitas, melainkan bagian yang dinilai.

---

## Referensi

- Codelab: [Minggu 6 — Authentication, Security & FCM](https://jti-polinema.github.io/flutter-codelab/06-minggu-6-authentication-security-fcm/index.html)
- [FCM Flutter client (setup & token)](https://firebase.google.com/docs/cloud-messaging/flutter/client)
- [FCM message types: notification vs data](https://firebase.google.com/docs/cloud-messaging/concept-options)
- [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage)
- [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications)
- [OWASP Mobile Top 10](https://owasp.org/www-project-mobile-top-10/)
