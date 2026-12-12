# Laporan Rilis Beta — Minggu 14

**Kandidat:** `1.2.0+14` (versionName `1.2.0`, versionCode `14`)
**Project:** `14-week-14-deployment-monitoring/week5_offline_notes`
**Tanggal uji:** 12 Desember 2026
**Status keseluruhan:** **TAHAN** — belum layak diperluas. Alasannya di §6.

> Dokumen ini disusun dengan aturan: setiap angka punya berkas bukti, dan
> yang belum terjadi ditulis "belum terjadi". Tidak ada dashboard, unggahan,
> atau tangkapan layar yang dikarang.

---

## 1. Ringkasan satu menit

| Pertanyaan | Jawaban | Bukti |
|---|---|---|
| Apakah kandidat lolos pemeriksaan? | Ya — format 0 perubahan, 0 isu analyzer, **131 test hijau** | [`evidence/local-gate.txt`](evidence/local-gate.txt) |
| Apakah AAB terbangun? | Ya, 55.114.937 byte, ditandatangani keystore beta (**bukan** debug) | [`evidence/release-candidate.txt`](evidence/release-candidate.txt) |
| Apakah sudah didistribusikan ke tester? | **Belum.** Firebase App Distribution tidak dijalankan | §4 |
| Apakah diuji di perangkat? | Ya, di **emulator** Pixel_7, 8 skenario alur utama | [`evidence/device-test.txt`](evidence/device-test.txt) |
| Apakah telemetry terverifikasi di dashboard? | **Belum.** Firebase belum terkonfigurasi | §5 |
| Apakah aman diperluas ke tester lain? | **Belum** — lihat §6 | §6 |

---

## 2. Versi dan keterlacakan

| Item | Nilai |
|---|---|
| versionName | `1.2.0` |
| versionCode | `14` |
| Alasan naik minor (1.1.0 → 1.2.0) | Penambahan kemampuan (telemetry + alur rilis beta), tanpa perubahan yang merusak kompatibilitas |
| Alasan build number 14 | Codelab: build number wajib naik setiap unggahan; angka ini = minggu praktikum |
| Commit kandidat | **belum ada** — build dibuat dari working tree di atas `e3628d3` |
| Tag | belum dibuat |

**Cacat keterlacakan yang harus saya sebut lebih dulu:** AAB ini dibangun dari
working tree yang **belum di-commit**. Artinya hash di bawah tidak bisa
direproduksi dari commit mana pun sampai pemilik repo meng-commit perubahan
minggu 14. Ini bertentangan dengan syarat codelab "kaitkan kandidat dengan
commit atau tag Git", dan saya tidak akan menyamarkannya sebagai sudah beres.

Yang bisa dibuktikan sekarang: versi, tanda tangan, dan isi kode di working
tree tersebut. Yang belum bisa: "AAB ini = commit X".

---

## 3. Pemeriksaan yang dijalankan (urutan codelab, apa adanya)

```
$ flutter pub get
$ dart format --output=none --set-exit-if-changed .
Formatted 61 files (0 changed) in 1.57 seconds.

$ flutter analyze --fatal-infos
No issues found! (ran in 78.1s)

$ flutter test --coverage
00:39 +131: All tests passed!

$ flutter build appbundle --release
√ Built build\app\outputs\bundle\release\app-release.aab (52.6MB)
```

| Artefak | Ukuran | SHA-256 |
|---|---:|---|
| `app-release.aab` | 55.114.937 B | `99BFF5EED4A5C3E2B539A390C1B88D288D36D5CA5C42E6AD555C7E30BD6B1D14` |
| `app-release.apk` | 55.415.210 B | `8369B7F33F21D073FD5460CE69478E27FDDD8ECE71AD8FF82576DAAB3C48C486` |

Verifikasi versi dari artefak (bukan dari pubspec):

```
$ aapt2 dump badging app-release.apk
package: name='com.example.week5_offline_notes' versionCode='14' versionName='1.2.0' ...
```

Verifikasi tanda tangan:

```
$ apksigner verify --print-certs app-release.apk
Signer #1 certificate DN: CN=Week14 Beta, OU=Pemrograman Mobile, O=Polinema, ...
Signer #1 certificate SHA-256 digest: 8ba3835ac31e7410a1d593620c2c844d242c8458634dfe65a02a53b2d0c63b70

$ keytool -printcert -jarfile app-release.aab
Owner: CN=Week14 Beta, OU=Pemrograman Mobile, O=Polinema, ...
SHA256: 8B:A3:83:5A:C3:1E:74:10:A1:D5:93:62:0C:2C:84:4D:24:2C:84:58:63:4D:FE:65:A0:2A:53:B2:D0:C6:3B:70
```

APK dan AAB memakai kunci yang sama (sidik jari identik), dan **bukan**
`CN=Android Debug`. Ini menutup risiko #1 yang tercatat di minggu 13.

---

## 4. Distribusi — apa yang benar-benar terjadi

### 4.1 Yang direncanakan

Firebase App Distribution, grup tester, dengan `firebase appdistribution:distribute`.

### 4.2 Yang menghalangi (tiga, semuanya di luar kendali saya)

| # | Penghalang | Bukti |
|---|---|---|
| 1 | `google-services.json` untuk `com.example.week5_offline_notes` belum ada | [`evidence/toolchain.txt`](evidence/toolchain.txt) §Firebase config |
| 2 | Tidak ada sesi `firebase login` di mesin ini | idem |
| 3 | `firebase` CLI **tidak bisa berjalan**: `ERR_REQUIRE_ESM` karena butuh Node ≥ 20, mesin ini Node 18.8.0 | idem |

Poin 3 adalah temuan nyata, bukan dugaan: saya memasang `firebase-tools` dan
menjalankannya, dan ia gagal. Saya juga mencoba versi 13 (yang lebih tua)
dengan hasil yang sama.

### 4.3 Yang dikerjakan sebagai gantinya (demonstrasi alternatif)

Codelab mengizinkan "metode privat yang disetujui pengajar" **selama ada bukti
instalasi dan pengujian**. Jadi yang saya lakukan:

1. Memasang APK yang **byte-identik** dengan artefak di §3 ke emulator:
   ```
   $ adb install -r app-release.apk
   Success
   ```
2. Membuktikan yang terpasang memang artefak itu, bukan build lain — dengan
   menarik kembali APK dari perangkat dan membandingkan hash:
   ```
   $ adb pull /data/app/.../base.apk
   55.415.210 bytes
   sha256 base.apk (dari perangkat) = 8369B7F3...C48C486
   sha256 app-release.apk (lokal)   = 8369B7F3...C48C486
   → identik
   ```
3. Menjalankan alur utama dan mengambil tangkapan layar: lihat §7.

### 4.4 Yang **tidak** terbukti

- Tidak ada undangan tester, tidak ada grup tester, tidak ada riwayat unggahan
  di App Distribution. Yang di atas adalah **instalasi manual via adb**, bukan
  distribusi.
- Karena itu deliverable #2 codelab **belum selesai**. Statusnya: sebagian,
  dengan jalur distribusi belum dijalankan.

---

## 5. Telemetry — konfigurasi dan verifikasi

### 5.1 Yang dipasang

| Komponen | Berkas | Isi |
|---|---|---|
| SDK | `pubspec.yaml` | `firebase_core ^5.2.0`, `firebase_crashlytics ^6.1.0`, `firebase_analytics ^13.1.0` |
| Inisialisasi | `lib/main.dart` | `Firebase.initializeApp()` dalam `try/catch`; handler `FlutterError.onError` + `PlatformDispatcher.instance.onError` dipasang **setelah** init berhasil |
| Abstraksi | `lib/core/telemetry.dart` | `Telemetry` (interface), `FirebaseTelemetry`, `NoopTelemetry`, `telemetryProvider` |
| Satu event | `lib/features/notes/.../notes_page.dart` | `note_saved` dengan parameter `screen_name: 'notes'` |
| Uji error non-fatal | `lib/main.dart` | hanya bila `--dart-define=TELEMETRY_SELF_TEST=true` (default mati) |

### 5.2 Definisi event (deliverable "dokumentasikan arti nama event")

| Nama event | Kapan dikirim | Parameter | Arti | Yang **tidak** dikirim |
|---|---|---|---|---|
| `note_saved` | Setelah catatan **benar-benar tersimpan** (bukan saat tombol ditekan) | `screen_name` = `notes` | "Pengguna menyimpan catatan dari layar daftar catatan" | judul catatan, isi catatan, jumlah karakter, id catatan, waktu, identitas pengguna |

Alasan memilih aksi ini: ia ada di alur utama, pasti terjadi, dan **tidak**
memerlukan data pribadi untuk bermakna. Kalau angka `note_saved` naik,
hipotesis yang masuk akal adalah "fitur catatan dipakai" — bukan siapa yang
memakainya.

### 5.3 Bukti bahwa batas data ditegakkan mesin

`test/telemetry/telemetry_test.dart` (7 test) memeriksa dua arah:

- **Positif:** menyimpan catatan mengirim tepat satu event `note_saved` dengan
  parameter `{screen_name: notes}`.
- **Negatif:** dengan judul `RahasiaPasienA` dan isi `NomorKontak081234567890`,
  payload yang terkirim **tidak boleh** memuat keduanya.
- **Kegagalan simpan** → tidak ada event sama sekali.
- **`FirebaseTelemetry`** tidak melempar walau SDK tidak tersedia.

Test ini punya gigi. Saya sengaja membocorkan judul asli ke parameter dan
menjalankan ulang — hasilnya merah dengan pesan
`judul bocor: {screen_name: notes, note_title: RahasiaPasienA}`. Log lengkap:
[`evidence/red-before-telemetry.txt`](evidence/red-before-telemetry.txt).

### 5.4 Perilaku tanpa konfigurasi Firebase

Diuji di emulator: aplikasi **tetap jalan**. Log mentah:

```
W FirebaseApp: Default FirebaseApp failed to initialize because no default options were found.
E FA: Missing google_app_id. Firebase Analytics disabled.
I flutter: Firebase tidak tersedia; telemetry dimatikan: PlatformException(...)
pidof = 3924   (proses masih hidup 8 detik kemudian)
```

Ini disengaja: catatan offline tidak boleh bergantung pada analitik. Kalau
aplikasi gagal start hanya karena Firebase belum siap, itu pertukaran yang
salah. Bukti: [`evidence/telemetry-unavailable.txt`](evidence/telemetry-unavailable.txt).

### 5.5 Yang **tidak** terverifikasi

- **Dashboard Crashlytics:** tidak dibuka, karena tidak ada proyek Firebase
  terhubung. Tidak ada tangkapan layar dashboard di dokumen ini, dan tidak
  akan ada sampai ada akses.
- **Dashboard Analytics / DebugView:** idem. Perintah
  `adb shell setprop debug.firebase.analytics.app ...` sudah saya jalankan, dan
  hasilnya justru `Missing google_app_id. Firebase Analytics disabled` — bukti
  bahwa tanpa konfigurasi, tidak ada event yang bisa terkirim.
- **Error non-fatal diterima Crashlytics:** tidak dapat dibuktikan, karena
  Crashlytics-nya sendiri belum aktif.

Jadi status jujurnya: **implementasi + batas data terbukti oleh mesin;
penerimaan di dashboard belum terbukti sama sekali.**

---

## 6. Temuan, dampak, dan keputusan

### 6.1 Temuan selama pengujian

| # | Temuan | Bukti | Dampak |
|---|---|---|---|
| T1 | Screenshot halaman Pengaturan **tidak deterministik**: hash berubah tiap run karena `markOpenedNow()` mengisi jam sungguhan | [`evidence/screenshot-determinism.txt`](evidence/screenshot-determinism.txt) | Bukti visual tidak bisa dipakai membandingkan dua build; artefak "bukti" jadi tidak stabil |
| T2 | Firebase tidak terkonfigurasi → telemetry mati total, tetapi aplikasi tetap normal | `telemetry-unavailable.txt` | Tidak ada data monitoring sama sekali dari build ini |
| T3 | `firebase` CLI tidak jalan di Node 18.8 (`ERR_REQUIRE_ESM`) | `toolchain.txt` | Jalur distribusi CLI tertutup di mesin ini |
| T4 | Ukuran APK/AAB naik ±1,2 MB dibanding minggu 13 (52,8 MB → 55,4 MB) karena SDK Firebase | `release-candidate.txt` vs minggu 13 | Wajar, tetapi perlu dicatat sebagai biaya |

T1 sudah saya perbaiki (`_FrozenClockPrefsRepository` di `test/screenshot_test.dart`):
dua run berturut-turut sekarang menghasilkan hash identik (0 berkas berubah).

### 6.2 Keputusan: **TAHAN**, jangan perluas distribusi

Alasan, dalam urutan bobot:

1. **Tidak ada telemetry yang bisa diamati.** Rilis beta tanpa Crashlytics
   berarti kalau tester mengalami crash, saya tidak akan tahu. Mengirim build
   ke orang lain tanpa kemampuan mendengar keluhannya adalah hal yang sia-sia.
2. **Artefak belum terkait commit.** Belum ada commit yang bisa ditunjuk
   sebagai "ini yang dirilis".
3. **Distribusi belum pernah dijalankan sekali pun.** Jalur yang belum pernah
   dicoba bukan jalur yang bisa dipercaya untuk lingkaran tester yang lebih
   besar.

Yang **boleh** dilanjutkan sekarang: uji internal di emulator (sudah
dilakukan), dan penambahan tester **setelah** tiga hal di §7 beres.

### 6.3 Yang akan mengubah keputusan menjadi LANJUT

Ketiganya harus benar, bukan dua dari tiga:

- [ ] `google-services.json` terpasang, dan satu event `note_saved` benar-benar
      terlihat di dashboard Analytics **dengan versi `1.2.0 (14)`**.
- [ ] Satu error non-fatal buatan terlihat di dashboard Crashlytics.
- [ ] AAB terunggah ke App Distribution dan minimal satu tester menginstalnya.

---

## 7. Hasil uji pada perangkat

**Perangkat: emulator**, bukan HP fisik. Ini disebut eksplisit karena
"diuji di perangkat" pada emulator lebih lemah daripada di HP sungguhan.

| Properti | Nilai |
|---|---|
| AVD | Pixel_7 |
| Model | `sdk_gphone64_x86_64` |
| Android | 13 (API 33) |
| Penanda emulator | `ro.kernel.qemu = 1` |

| # | Skenario | Hasil | Tangkapan layar |
|---|---|---|---|
| 1 | Buka aplikasi | Berhasil, `MainActivity` jadi `topResumedActivity` | `w14-01-beranda.png` |
| 2 | Tekan FAB → dialog "Catatan baru" | Terbuka | `w14-02-dialog.png` |
| 3 | Isi judul + isi | Teks masuk | `w14-03-terisi.png` |
| 4 | Simpan | Dialog tutup, catatan muncul, banner "1 catatan belum tersinkron" | `w14-04-tersimpan.png` |
| 5 | Cari "rapat" | Daftar tersaring, catatan tetap tampil | `w14-05-cari.png` |
| 6 | Tab Chat AI | Empty state "API key belum diatur" | `w14-06-chat.png` |
| 7 | Tab Pengaturan | Preferensi + Info tampil | `w14-07-pengaturan.png` |
| 8 | Aktifkan Mode Gelap | Tema berubah tanpa restart | `w14-08-mode-gelap.png` |

Catatan kejujuran: skenario 5 (pencarian) tidak saya uji dengan kata kunci yang
**tidak** cocok, dan skenario 4 tidak saya ulangi setelah `pm clear` untuk
menguji persistensi setelah aplikasi ditutup. Keduanya sudah dicakup widget
test, tetapi tidak saya klaim sebagai "diuji di perangkat".

---

## 8. Langkah berikutnya (urut, dengan pemilik)

| # | Langkah | Pemilik | Prasyarat |
|---|---|---|---|
| 1 | Daftarkan app Android `com.example.week5_offline_notes` di proyek `campusnotify-26c41`, unduh `google-services.json` | Pemilik repo | akses Firebase Console |
| 2 | Taruh `google-services.json` di `android/app/`, lalu build ulang AAB | Saya | langkah 1 |
| 3 | Commit perubahan minggu 14, push, pastikan CI `Beta Release` hijau | Pemilik repo | langkah 2 |
| 4 | Unggah AAB ke App Distribution (lewat Console, karena CLI butuh Node ≥ 20) dan undang tester | Pemilik repo | langkah 3 |
| 5 | Verifikasi `note_saved` + satu error non-fatal di dashboard, dengan versi `1.2.0 (14)` | Pemilik repo (atau saya bila sesi login tersedia) | langkah 4 |
| 6 | Perbarui laporan ini dengan hasil nyata, lalu ubah keputusan §6 bila ketiga syarat §6.3 terpenuhi | Saya | langkah 5 |

Kalau Node dinaikkan ke ≥ 20, langkah 4 bisa saya kerjakan lewat CLI setelah
`firebase login` dijalankan sekali oleh pemilik repo.
