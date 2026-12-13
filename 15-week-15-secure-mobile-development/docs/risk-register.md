# Risk Register — Week 15

Skala: **K**emungkinan dan **D**ampak 1–5. Risiko = K × D.
Ambang: ≥15 tinggi, 8–14 sedang, ≤7 rendah.

Register ini memuat **semua** risiko yang masih terbuka setelah hardening,
termasuk yang diterima secara sadar. Yang sudah ditutup ada di
`security-review.md`; yang di sini adalah sisa yang masih perlu diketahui
pembaca berikutnya.

---

## Ringkasan

| ID | Risiko | K | D | R | Keputusan |
|----|--------|---|---|---|-----------|
| R-01 | Kunci signing di disk pengembang | 2 | 5 | 10 | Diterima |
| R-02 | API key ter-commit di `06-.../google-services.json` | 5 | 4 | 20 | **Terbuka — perlu tindakan pemilik repo** |
| R-03 | Tanpa certificate pinning | 2 | 4 | 8 | Diterima |
| R-04 | Data catatan tersimpan tanpa enkripsi di SQLite | 3 | 4 | 12 | Diterima |
| R-05 | Emulator/OS yang sudah di-root di luar model ancaman | 2 | 5 | 10 | Diterima |
| R-06 | Isi catatan yang dikirim ke Gemini keluar dari perangkat | 5 | 3 | 15 | Diterima + dimitigasi di UI |
| R-07 | Build debug yang dibagikan memuat kernel Dart | 3 | 2 | 6 | Dimitigasi (prosedur) |
| R-08 | Tidak ada `google-services.json` → telemetry mati | 5 | 2 | 10 | Diterima |
| R-09 | `applicationId` masih `com.example.*` | 3 | 2 | 6 | Diterima |
| R-10 | Kunci API tidak bisa dicabut dari sisi aplikasi | 3 | 3 | 9 | Diterima |

---

## R-01 — Kunci signing di disk pengembang

**Kondisi.** `%USERPROFILE%\.android\keys\week14-beta.jks` dengan
kredensial di `android/key.properties`. Keduanya ter-ignore git
(`android/.gitignore`), jadi tidak masuk repo, tetapi berada di disk tanpa
passphrase manager dan tanpa pencadangan terkelola.

**Dampak.** Siapa pun yang menyalin berkas itu bisa menandatangani APK
dengan identitas aplikasi ini. Untuk aplikasi yang sudah terpasang,
Android akan menerima update itu.

**Mengapa diterima.** Membuat mekanisme penyimpanan kunci (vault/HSM)
adalah pekerjaan infrastruktur, bukan perubahan kode aplikasi, dan tidak
bisa diselesaikan dalam satu minggu praktikum. Menghapus kunci justru
memutus rantai update.

**Rekomendasi untuk pemilik repo.**
1. Pindahkan `.jks` ke password manager yang mendukung lampiran berkas.
2. Catat `storePassword`/`keyPassword` di sana, bukan di berkas teks.
3. Bila kunci pernah tersalin ke tempat yang tidak jelas, terbitkan kunci
   baru (Play App Signing bisa merotasi kunci upload tanpa mengganti
   identitas aplikasi).

---

## R-02 — API key ter-commit di berkas minggu 6 (TERBUKA)

**Kondisi.** `06-*/google-services.json` ter-commit ke repo dan memuat
`"api_key": [ { "current_key": "AIzaSyBQm…Rz90" } ]` (nilai dipotong di
dokumen ini; nilai utuh ada di berkas tersebut, baris 18).

**Dampak.** Nilai itu ada di riwayat git. Siapa pun yang pernah meng-clone
repo memilikinya, dan `git rm` tidak menghapusnya dari riwayat.

**Mengapa belum ditangani.** Itu berkas minggu lain. Menghapus atau
menulis ulang riwayat git akan mengubah pekerjaan minggu lain dan
menghapus jejak commit — tindakan yang harus diputuskan pemilik repo, bukan
diambil diam-diam oleh agen. Menyebutkannya di sini adalah tindakan yang
bisa dilakukan sekarang.

**Catatan penting tentang tingkat bahaya.** API key Firebase di
`google-services.json` adalah **identifier**, bukan rahasia: ia memang
dikirim di setiap permintaan aplikasi. Yang membatasi penyalahgunaan
adalah aturan keamanan backend (Firestore Rules, App Check), bukan
kerahasiaan nilai ini. Jadi "bocor" di sini bukan berarti "langsung bisa
dipakai". Namun tetap tidak higienis, dan nilainya tidak boleh dipakai
sebagai satu-satunya kontrol.

**Rekomendasi.**
1. Rotasi/ batasi key di Google Cloud Console (HTTP referrer / API
   restriction).
2. Aktifkan App Check untuk Firebase.
3. Putuskan bersama pemilik repo apakah riwayat perlu dibersihkan
   (`git filter-repo`), dan lakukan dengan sadar.

---

## R-03 — Tanpa certificate pinning

**Kondisi.** `network_security_config.xml` hanya mempercayai CA sistem.
Tidak ada `<pin-set>`.

**Dampak.** Penyerang yang bisa menanam CA di store sistem (perangkat
yang sudah di-root, atau CA yang diterbitkan otoritas yang dikompromikan)
masih bisa melakukan MITM. CA pengguna sudah ditolak, jadi jalur yang lebih
umum tertutup.

**Mengapa diterima.** Kedua endpoint adalah domain pihak ketiga
(`generativelanguage.googleapis.com`, `jsonplaceholder.typicode.com`) yang
sertifikatnya dirotasi tanpa kendali kita. Pinning tanpa rencana rotasi
membuat aplikasi berhenti total saat sertifikat berganti — kegagalan yang
lebih mungkin terjadi daripada MITM itu sendiri. Codelab minggu 15
memperingatkan hal ini secara eksplisit.

**Rekomendasi bila kelak dibutuhkan.** Pin ke SPKI (bukan sertifikat),
sertakan minimal dua pin (satu cadangan), dan siapkan jalur pembaruan
aplikasi sebelum pin lama kedaluwarsa.

---

## R-04 — Catatan tersimpan tanpa enkripsi di SQLite

**Kondisi.** `offline_notes.db` menyimpan `notes.title` dan `notes.body`
sebagai teks biasa di data dir aplikasi. Tidak ada enkripsi tingkat
aplikasi (mis. SQLCipher).

**Dampak.** Pada perangkat yang di-root atau lewat backup yang diizinkan,
isi catatan terbaca. Pada perangkat normal, data dir aplikasi tidak bisa
dibaca aplikasi lain.

**Mengapa diterima.** Enkripsi basis data berarti memilih dan mengelola
kunci, menangani migrasi, dan menanggung biaya performa — perubahan besar
yang mengubah arsitektur layer data. Yang dilakukan minggu ini adalah
menutup jalur yang paling mungkin (backup, cleartext, CA pengguna), bukan
mengubah model penyimpanan.

**Yang sudah dikerjakan.** `allowBackup="false"` + aturan ekstraksi
menutup jalur backup. Ini menurunkan K dari 4 ke 3.

---

## R-05 — Perangkat yang sudah di-root

**Kondisi.** Model ancaman mengasumsikan OS Android utuh.

**Dampak.** Dengan root, penyerang bisa membaca memori proses (termasuk
API key yang sedang dipakai) dan data dir mana pun. Tidak ada kontrol
aplikasi yang menghentikan ini.

**Mengapa diterima.** Ini batas model ancaman, bukan cacat aplikasi.
Menyembunyikan kenyataan ini akan menyesatkan pembaca.

---

## R-06 — Isi catatan yang dikirim ke Gemini keluar dari perangkat

**Kondisi.** Bila pengguna menempelkan isi catatan ke prompt AI, teks itu
dikirim ke `generativelanguage.googleapis.com` dan diproses Google.

**Dampak.** Data pribadi meninggalkan perangkat dan tunduk pada kebijakan
pihak ketiga.

**Mitigasi yang ada.** Peringatan merah di layar Pengaturan:
"Privasi: isi chat dikirim apa adanya ke Google Gemini. Jangan mengetik
data pribadi (NIK, alamat, nomor telepon, password, atau token) — aplikasi
ini tidak menyaringnya."

**Mengapa diterima.** Fitur AI tidak mungkin berfungsi tanpa mengirim
teks. Yang bisa dilakukan aplikasi adalah memberi tahu pengguna dengan
jelas, dan itu sudah ada. Penyaringan otomatis (mis. deteksi NIK) akan
memberi rasa aman palsu karena tidak lengkap.

---

## R-07 — Build debug membawa kernel Dart

**Kondisi.** Terbukti di perangkat: pada build debug, `grep` menemukan
string literal aplikasi di
`app_flutter/flutter_assets/kernel_blob.bin`.

**Dampak.** Build debug yang dibagikan ke orang lain membocorkan isi kode
dan string apa pun yang tertanam (termasuk nilai uji).

**Mitigasi.** Bukan perubahan kode: hanya build rilis yang dipakai untuk
distribusi, dan build rilis memakai `--obfuscate`. Prosedur ini dicatat di
README.

---

## R-08 — Telemetry mati karena tidak ada `google-services.json`

**Kondisi.** `lib/main.dart` menangkap kegagalan `Firebase.initializeApp()`
dan memakai `NoopTelemetry`. Di perangkat, pesan
`Firebase tidak tersedia; telemetry dimatikan (hca)` muncul.

**Dampak.** Tidak ada data crash/analytics dari build ini. Untuk praktikum
ini dapat diterima; untuk produksi berarti kehilangan visibilitas.

**Mengapa diterima.** Menambahkan `google-services.json` asli berarti
memasukkan kredensial proyek Firebase ke repo — bertentangan dengan tujuan
minggu ini. Aplikasi tetap berfungsi penuh tanpa telemetry (itu desain
`NoopTelemetry` sejak minggu 14).

---

## R-09 — `applicationId` masih `com.example.*`

**Kondisi.** `com.example.week5_offline_notes`.

**Dampak.** `com.example.*` tidak bisa dipakai di Play Store, dan
menggantinya memutus rantai update.

**Mengapa diterima.** Mengganti applicationId adalah perubahan rilis yang
membuat build minggu 15 tidak bisa dipasang sebagai update dari minggu 14
— justru merusak salah satu hal yang ingin dibuktikan minggu ini
(`dumpsys` sebelum/sesudah pada paket yang sama). Dicatat sebagai
pekerjaan sebelum rilis publik.

---

## R-10 — API key tidak bisa dicabut dari sisi aplikasi

**Kondisi.** API key Gemini adalah kredensial pengguna. Aplikasi bisa
menghapusnya dari secure storage (tombol "Hapus"), tetapi tidak bisa
membatalkannya di sisi Google.

**Dampak.** Bila key bocor, penghapusan lokal tidak menolong; key tetap
valid sampai dicabut di Google AI Studio.

**Mengapa diterima.** Pencabutan adalah tindakan di konsol Google, di luar
kendali aplikasi. Yang bisa dilakukan: menyimpan key di secure storage
(SEC-003), tidak menaruhnya di URL (SEC-001), tidak mencetaknya ke log
(SEC-005), dan tidak memantulkannya ke UI (SEC-002). Semua sudah
dikerjakan.

---

## Cara membaca register ini

- **Diterima** berarti risiko diketahui, dianalisis, dan sengaja tidak
  ditangani sekarang — bukan berarti "tidak masalah".
- **Terbuka** berarti perlu tindakan, dan tindakan itu berada di tangan
  pemilik repo (R-02), bukan di kode.
- Setiap risiko punya alasan. Risiko tanpa alasan bukan register, hanya
  daftar kekhawatiran.
