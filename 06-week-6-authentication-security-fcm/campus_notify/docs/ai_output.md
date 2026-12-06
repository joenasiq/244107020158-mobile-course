# Output AI — Week 6: Authentication, Security & FCM

> **Catatan**: File ini berisi rangkuman output AI **dan** perbaikan manual
> atasnya. Bagian "Bukti Chat" tetap harus diisi pemilik portofolio dengan
> screenshot percakapan AI-nya sendiri — tidak bisa dibuat oleh asisten.

Diperbarui 6 Des 2026 (audit minggu 8). Versi 18-Nov mencatat 15 test dan
tidak menyertakan `banner_action.dart`, `token_mask.dart`, maupun
`push_providers.dart`.

## Rangkuman Output

### File yang Dibuat / Diedit

| File                                | Keterangan                                                 | Asal                                                                 |
| ----------------------------------- | ---------------------------------------------------------- | -------------------------------------------------------------------- |
| `lib/routes.dart`                   | Konstanta rute (Refactoring #1)                            | draf AI                                                              |
| `lib/data/api_errors.dart`          | `friendlyErrorMessage()` (Refactoring #3)                  | draf AI                                                              |
| `lib/messaging/route_parser.dart`   | `routeFromMessage()` pure function (Refactoring #2)        | draf AI                                                              |
| `lib/messaging/push_service.dart`   | FCM + local notification service                           | draf AI, **dikoreksi** (`register`/`onRegistered`, named params v22) |
| `lib/router.dart`                   | GoRouter + redirect guard auth                             | draf AI                                                              |
| `lib/main.dart`                     | Entry point dengan Firebase init + FCM                     | draf AI, **dikoreksi** (urutan init + `setBannerTapHandler`)         |
| `lib/providers/auth_provider.dart`  | AuthNotifier + `retry: null`                               | draf AI                                                              |
| `lib/data/auth_repository.dart`     | Mock auth (login + refresh)                                | draf AI                                                              |
| `lib/data/token_store.dart`         | Secure storage wrapper                                     | draf AI                                                              |
| `lib/data/api_client.dart`          | Dio + interceptor 401 auto-refresh                         | draf AI                                                              |
| `lib/pages/home_page.dart`          | Home + **kartu Debug token FCM terpotong**                 | draf AI + tambahan manual 6-Dec                                      |
| `lib/pages/announcement_page.dart`  | Detail pengumuman (deep link target)                       | draf AI                                                              |
| `lib/pages/login_page.dart`         | Form login (tidak berubah)                                 | draf AI                                                              |
| `lib/messaging/token_mask.dart`     | `maskFcmToken()` — aturan potong token **BARU**            | manual 6-Dec                                                         |
| `lib/messaging/banner_action.dart`  | `resolveBannerTap()` — keputusan klik banner **BARU**      | manual 6-Dec (audit mg 8)                                            |
| `lib/providers/push_providers.dart` | `FcmTokenNotifier` — jembatan listener → UI Debug **BARU** | manual 6-Dec                                                         |
| `test/fakes.dart`                   | FakeTokenStore + FakeAuthRepository                        | draf AI                                                              |
| `test/auth_push_test.dart`          | 11 unit test                                               | draf AI                                                              |
| `test/banner_action_test.dart`      | 8 unit test **BARU**                                       | manual 6-Dec                                                         |
| `test/token_mask_test.dart`         | 6 unit test **BARU**                                       | manual 6-Dec                                                         |
| `test/home_token_test.dart`         | 4 widget test **BARU**                                     | manual 6-Dec                                                         |
| `test/screenshot_test.dart`         | 4 screenshot test                                          | draf AI + 1 diperluas (token terpotong)                              |

Total: **33 test lulus** (11 + 8 + 6 + 4 + 4).

### Keputusan Arsitektur

1. **`UncontrolledProviderScope`** + `ProviderContainer` di `main()` — agar
   status auth bisa dibaca _sebelum_ GoRouter dibuat (redirect berjalan di
   luar widget tree).
2. **`register()` + `onRegistered`** menggantikan `getToken()` + `onTokenRefresh`
   yang deprecated di `firebase_messaging` 17.0.0.
3. **`flutter_local_notifications 22.3.2`** mengubah `initialize()` dan `show()`
   ke named parameters (`settings:`, `id:`, `title:`, `body:`,
   `notificationDetails:`, `payload:`).
4. **Aturan token terpusat di satu fungsi murni** (`maskFcmToken`) yang dipakai
   UI maupun `debugPrint` — bukan dipotong di tiap tempat, karena jalur yang
   lupa memotong adalah cara token bocor.
5. **Keputusan klik banner juga diekstrak ke fungsi murni** (`resolveBannerTap`)
   setelah audit menemukan bahwa versi closure-nya tidak pernah menavigasi.
   Pola yang sama dengan Refactoring #2: logika yang tidak bisa diuji tanpa
   plugin dipindah ke tempat yang bisa.

## Perbaikan Manual atas Draf AI

| #   | Yang diperbaiki                                             | Jenis                  | Alasan                                                                                                                              |
| --- | ----------------------------------------------------------- | ---------------------- | ----------------------------------------------------------------------------------------------------------------------------------- |
| 1   | `getToken()`/`onTokenRefresh` → `register()`/`onRegistered` | koreksi API            | deprecated di v17; diverifikasi ke source paket (`lib/src/messaging.dart:161,173`)                                                  |
| 2   | Init FCM sebelum `runApp` → sesudah `runApp`                | koreksi urutan         | layar pertama menunggu jaringan + izin notifikasi                                                                                   |
| 3   | Token penuh di log → `maskFcmToken`                         | tambal aturan keamanan | codelab melarang token penuh di log/screenshot                                                                                      |
| 4   | Tidak ada halaman Debug token → kartu di Home               | menutup syarat codelab | "tampilkan token di halaman Debug (terpotong)" belum dipenuhi sama sekali; komentar lama di `home_page.dart` bahkan mengklaim sudah |
| 5   | `StateProvider` → `NotifierProvider`                        | koreksi API            | Riverpod 3 memindahkan `StateProvider` ke `legacy.dart`                                                                             |
| 6   | **Klik banner foreground tidak menavigasi**                 | **bug blocker**        | lihat §"Temuan audit minggu 8" di README; diwarisi dari kode referensi codelab                                                      |
| 7   | Klaim README "tidak ada `SharedPreferences` di `lib/`"      | koreksi klaim          | 3 hit teks memang ada (komentar & teks UI); klaim yang benar: 0 pemanggilan + 0 paket                                               |
