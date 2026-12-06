# Perilaku Push Notification pada 3 App State

## Ringkasan

| App State | Penampilan Notifikasi | Navigasi Saat Klik | Handler |
| --- | --- | --- | --- |
| **Foreground** | Manual via `flutter_local_notifications` | **langsung** `router.go(payload)` oleh `setBannerTapHandler` | `FirebaseMessaging.onMessage` → `onDidReceiveNotificationResponse` |
| **Background** | Otomatis oleh sistem | `routeFromMessage(data)` → `router.go` | `FirebaseMessaging.onMessageOpenedApp` |
| **Terminated** | Otomatis oleh sistem | `routeFromMessage(data)` → `router.go` | `FirebaseMessaging.instance.getInitialMessage()` |

> **Koreksi (audit minggu 8, 6 Des 2026).** Versi 18-Nov menulis kolom
> foreground "`pendingDeepLink` → router" — itu **bukan** perilaku kode,
> melainkan bug yang tidak sengaja didokumentasikan sebagai desain.
> Lihat §4 di bawah.

## Detail

### 1. Foreground
- Saat aplikasi terbuka, Android **tidak** menampilkan banner otomatis.
- `onMessage` stream menerima `RemoteMessage`, lalu:
  - Tampilkan banner manual via `FlutterLocalNotificationsPlugin.show()`.
  - Payload berisi rute deep link (misal `/pengumuman/3`).
  - Klik banner → `onDidReceiveNotificationResponse` → `handleBannerPayload()`.
  - Router **sudah terpasang** (`setBannerTapHandler` dipanggil `main()`
    setelah GoRouter tersedia) → `router.go(payload)` **saat itu juga**.

## 4. Bug yang ditemukan audit minggu 8: klik foreground tidak menavigasi

**Gejala yang terlihat di laporan minggu 6:** tabel 3 app state terisi lengkap,
ketiga handler ada di kode, `flutter test` hijau — dan deep link foreground
tetap tidak bekerja. Tidak ada test yang bisa menangkapnya karena tidak ada
satu pun test menyentuh jalur klik banner.

**Bukti struktural pada kode ter-commit (`git show HEAD:...`):**

| Baris | Kode | Peran |
|---|---|---|
| `push_service.dart:53` | `pendingDeepLink = response.payload;` | **satu-satunya** aksi saat klik |
| `push_service.dart:131` | `if (pendingDeepLink != null) go(...)` | **satu-satunya** pembaca, di dalam `handleTerminated()` |
| `main.dart:66` | `await handleTerminated(...)` | dipanggil **sekali**, saat startup |

Penulis berjalan **setelah** startup (dipicu klik user), pembaca berjalan
**sebelum** startup bisa diselesaikan apa pun. Irisannya kosong: pada sesi
itu klik tidak melakukan apa-apa, dan payload terdampar sampai
peluncuran **berikutnya** — di mana ia justru menavigasi user ke pengumuman
basi tanpa dia menekan apa pun. Jadi bugnya dua arah: *silent* di sesi
sekarang, *salah waktu* di sesi berikutnya.

**Akar masalah bukan ketelitian, melainkan urutan inisialisasi.** Plugin
local notification diinisialisasi di `main()` langkah 3 — sebelum GoRouter
dibuat di langkah 6. Jadi pada saat closure klik ditulis, **tidak ada
navigator yang bisa dipanggil**. Versi lama menyelesaikannya dengan menabung
ke variabel global; tabungan itu tidak pernah punya pemilik yang mengambil.

**Perbaikan (bukan menambal closure):**

1. Keputusan "klik → ke mana" dikeluarkan dari closure ke fungsi murni
   `resolveBannerTap()` di `lib/messaging/banner_action.dart` — tanpa import
   Flutter/Firebase, mengikuti pola Refactoring Challenge #2 (`route_parser.dart`).
2. `setBannerTapHandler(go)` dipasang di `main()` **setelah** router ada,
   dan sekaligus menghabiskan titipan dari race cold start.
3. `handleBannerPayload()` jadi titik keputusan tunggal yang dipanggil
   closure plugin **dan** test — tidak ada jalur uji yang menyimpang dari
   kode produksi.
4. `pendingDeepLink` diturunkan statusnya: dari "mekanisme foreground"
   menjadi pengaman race saja.

**Bukti mesin:** 8 test di `test/banner_action_test.dart` — termasuk replika
bentuk bug lama (`SEBELUM handler dipasang, klik hanya menabung`) dan
perilakunya sekarang (`SESUDAH handler dipasang, klik menavigasi LANGSUNG`).
Test ini berjalan tanpa Firebase dan tanpa emulator: mengimpor
`push_service.dart` tidak menyentuh method channel selama tidak ada
`initialize()`/`show()` yang dipanggil.

**Yang tetap butuh perangkat:** banner-nya sendiri (apakah muncul, apakah
`payload` ikut terkirim) hanya bisa dibuktikan di Android — lihat tabel
§3 state di `../../README.md`. Yang terbukti di sini adalah **keputusan
setelah payload diterima**, yaitu bagian yang selama ini salah.

### 2. Background
- Aplikasi diminimalkan tapi proses masih hidup.
- Sistem menampilkan banner otomatis dari field `notification` payload.
- Klik banner → `onMessageOpenedApp` stream.
- App memanggil `routeFromMessage(message.data)` → `router.go(route)`.

### 3. Terminated (Cold Start)
- Aplikasi benar-benar mati (tidak ada proses).
- Klik banner → sistem me-launch ulang app.
- Setelah `Firebase.initializeApp()`, panggil `getInitialMessage()`.
- Bila non-null → `routeFromMessage(data)` → navigasi ke rute deep link.
- `getInitialMessage()` hanya bisa dikonsumsi **satu kali** — panggilan
  berikutnya mengembalikan `null`.

## Background Handler (Isolate Terpisah)
- `firebaseMessagingBackgroundHandler` berjalan di isolate baru.
- **WAJIB** top-level function, bukan method kelas.
- Tidak bisa akses `BuildContext`, `WidgetRef`, atau state Riverpod.
- Hanya untuk pekerjaan ringan (logging, simpan ke DB).

## Token Lifecycle (firebase_messaging 17)
```
register()  →  onRegistered (Stream<String>)  →  kirim ke backend
```
- `getToken()` dan `onTokenRefresh` sudah **deprecated** di v17.
- `register()` memulai proses registrasi.
- `onRegistered` mengemisi token setiap kali registrasi berhasil atau token dirotasi.
- Listener `onRegistered` HARUS dipasang **sebelum** `register()` agar token pertama tidak terlewat.
