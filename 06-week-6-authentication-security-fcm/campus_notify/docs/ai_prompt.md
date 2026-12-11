# Prompt AI — Week 6: Authentication, Security & FCM

## Konteks

Saya mahasiswa D4 Teknik Informatika (244107020158 - TI-3D) mengerjakan
portofolio Pemrograman Mobile minggu ke-6. Topik: authentication, keamanan
token, dan Firebase Cloud Messaging (push notification).

## Prompt Utama

> Lengkapi project Flutter **campus_notify** sesuai codelab minggu 6.
> Deliverables:
>
> - Mock auth (login/logout) dengan guard route GoRouter
> - Token di `flutter_secure_storage` (TIDAK SharedPreferences)
> - Dio interceptor auto-refresh 401 + logout jika refresh gagal
> - Firebase FCM: permission, register/onRegistered (v17), subscribe topic
> - Notifikasi + data payload pada 3 app state (foreground/background/terminated)
> - Deep link ke `/pengumuman/:id`
> - `routeFromMessage` pure function (Refactoring #2)
> - Route constants file (Refactoring #1)
> - `api_errors.dart` DioException→friendly message (Refactoring #3)
> - Minimal 2 passing tests
> - `docs/`, `README.md`, `screenshots/`
>
> Gaya: komentar Indonesia, Riverpod Notifier/AsyncNotifier saja (bukan
> StateProvider/StateNotifier), GoRouter, repository pattern, `const`
> constructors, `colorSchemeSeed: Colors.indigo` + `useMaterial3`,
> `retry: (retryCount, error) => null` pada semua async provider.

## Prompt Tambahan

- Gunakan `register()` + `onRegistered` (firebase_messaging 17 mengganti
  `getToken`/`onTokenRefresh` yang sudah deprecated).
- `flutter_local_notifications 22.3.2`: `initialize()` pakai named
  `settings:`, `show()` semua parameter named.
- Screenshot widget test tanpa Firebase (fake repository, pure UI test).
- Kode FCM production-ready (bukan mock) karena akan dicoba di HP Android.

## Perbaikan 6 Des 2026 — bukan hasil AI

Audit minggu 8 atas minggu 6 menemukan satu bug blocker dan tiga syarat codelab
yang belum dipenuhi. **Tidak satu pun diperbaiki lewat prompt AI.** Alasannya
teknis, bukan prinsip: bug-nya berbentuk _siapa membaca variabel ini dan kapan_,
yang hanya bisa dipastikan dengan grep struktural terhadap kode yang ada — AI
tidak punya konteks lintas-file itu, dan menebaknya akan menghasilkan draf yang
terlihat masuk akal tapi tidak terbukti.

| Artefak baru                                                                   | Asal         | Kenapa tidak minta AI                                                                                                                                                                                                                                                                                               |
| ------------------------------------------------------------------------------ | ------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `lib/messaging/token_mask.dart` (`maskFcmToken`, `kFcmTokenVisibleChars = 12`) | manual 6 Des | Aturan potong token harus **satu fungsi murni** yang dipakai UI _dan_ `debugPrint`. Jalur yang lupa memotong adalah cara token bocor — jadi penempatannya, bukan implementasinya, yang jadi soal. 6 test di `token_mask_test.dart` (harapan diturunkan dari konstanta, bukan angka literal).                        |
| `lib/providers/push_providers.dart` (`FcmTokenNotifier`)                       | manual 6 Des | Jembatan listener plugin → UI kartu Debug. README lama **mengklaim** ada UI token padahal tidak ada file-nya; mengarang prompt untuk "perbaiki UI" tanpa tahu bahwa klaim itu palsu hanya memindahkan kesalahan.                                                                                                    |
| `lib/messaging/banner_action.dart` (`resolveBannerTap` + `BannerTapOutcome`)   | manual 6 Des | Keputusan klik banner diekstrak ke fungsi murni **meniru pola Refactoring #2** (`route_parser.dart`) yang sudah ada di project ini — supaya bisa diuji tanpa plugin. 8 test di `banner_action_test.dart`; urutan group-nya load-bearing karena `_bannerNavigate` adalah state modul yang bertahan antar test.       |
| `lib/messaging/push_service.dart` (`handleBannerPayload`, cold-start drain)    | manual 6 Des | Tambal bug foreground: penulis `pendingDeepLink` (`push_service.dart:53`) vs satu-satunya pembaca (`:131`, di dalam `handleTerminated()` yang dipanggil sekali saat startup) → klik banner di sesi yang sama tidak pernah menavigasi dan **bocor ke peluncuran berikutnya**. Bukti struktural dari `git show HEAD`. |
| `lib/main.dart` (`setBannerTapHandler(go)`)                                    | manual 6 Des | Handler dipasang **setelah** GoRouter ada; `pendingDeepLink` diturunkan dari "mekanisme foreground" menjadi pengaman race cold-start.                                                                                                                                                                               |

### Prompt yang layak ditanyakan ke AI lain kali

Yang tidak dilakukan minggu ini, dan justru berguna sebagai latihan verifikasi:

1. "Given this file, list every read of `pendingDeepLink` and when each read
   executes in the app lifecycle." → pertanyaan yang benar untuk bug itu;
   jawabannya tetap harus dicek baris per baris, bukan ditempel.
2. "Codelab minggu 6 mensyaratkan token ditampilkan terpotong di halaman Debug.
   Daftar semua tempat nilai token keluar dari `onRegistered` di project ini."
   → inventaris, bukan desain.
3. Yang **tidak boleh** ditanyakan ke AI: isi `google-services.json`, API key
   Firebase, atau token FCM apa pun. Codelab §"Beri konteks, bukan secret":
   ganti dengan `TOKEN_PLACEHOLDER` sebelum prompting.
