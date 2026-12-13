# Threat Model — Week 15 (Secure Mobile Development)

Aplikasi: `week5_offline_notes` v1.3.0+15 (`com.example.week5_offline_notes`)
Basis: salinan `14-week-14-deployment-monitoring/week5_offline_notes`
Metode: STRIDE dipetakan ke OWASP Mobile Top 10 (2024), dibatasi pada aset
yang benar-benar ada di aplikasi ini — bukan daftar generik.

Dokumen ini disusun **sebelum** perbaikan, lalu dipakai sebagai daftar
periksa. Status akhir tiap kontrol ada di `security-review.md`; dokumen ini
menyimpan penalaran dan risiko awalnya.

---

## 1. Ruang lingkup dan batasan

Yang termasuk:

- Aplikasi Flutter (`lib/`) dan konfigurasi Android (`android/`).
- Artefak rilis yang dihasilkan: APK dan AAB, termasuk cara keduanya
  dibangun dan ditandatangani.
- Data yang tersimpan di perangkat dan data yang keluar ke jaringan.

Yang tidak termasuk (dan karenanya tidak diklaim aman):

- Sisi server Google (Gemini API) dan `jsonplaceholder.typicode.com`.
- Play Store, Play Console, dan proses distribusi.
- Perangkat yang sudah di-root atau terinfeksi malware dengan izin
  aksesibilitas. Model ancaman di sini mengasumsikan OS Android utuh.
- Kode native plugin pihak ketiga di luar perilaku yang bisa dibaca dari
  kode sumber dan diukur di perangkat.

---

## 2. Aset

Diberi peringkat berdasarkan dampak bila bocor atau berubah.

| ID | Aset | Di mana | Mengapa bernilai |
|----|------|---------|------------------|
| A1 | API key Gemini | `flutter_secure_storage` (`ai_api_key`) | Kredensial berbayar. Bocor = pemakaian atas biaya pemilik, dan kuota pemilik habis. |
| A2 | Isi catatan pengguna | SQLite `offline_notes.db` (`notes.title`, `notes.body`) | Data pribadi yang ditulis sendiri oleh pengguna. Tidak ada server; perangkat adalah satu-satunya salinan. |
| A3 | Riwayat percakapan AI | Memori proses (tidak dipersistensi) | Bisa memuat isi catatan yang ditempel pengguna ke prompt. |
| A4 | Kunci signing rilis | `%USERPROFILE%\.android\keys\week14-beta.jks` (di luar repo) | Bocor = penyerang bisa menerbitkan update yang dipercaya perangkat. |
| A5 | Telemetri (Crashlytics/Analytics) | Dikirim ke Firebase bila `google-services.json` ada | Memuat peristiwa pemakaian dan laporan crash; bisa memuat potongan data bila tidak disaring. |
| A6 | Cache postingan | SQLite `cached_posts.payload` | Data publik (`jsonplaceholder`), nilai rendah; tetap masuk daftar karena ikut tersimpan. |

Catatan kejujuran: A6 sengaja diberi nilai rendah. Memasukkannya ke daftar
aset bukan berarti ia sensitif — ia hanya perlu disebut agar batas
"data yang disimpan" jelas.

---

## 3. Aktor

| Aktor | Kemampuan | Motivasi |
|-------|-----------|----------|
| Pemilik perangkat sah | Akses penuh, termasuk `adb` bila mengaktifkan USB debugging | Tidak ada niat jahat; sumber kebocoran tak sengaja (screenshot, backup, berbagi build debug). |
| Penyerang dengan akses fisik singkat | Memegang perangkat tak terkunci, bisa membuka aplikasi | Membaca catatan, menyalin API key. |
| Penyerang dengan akses fisik + ADB | USB debugging aktif, bisa `adb backup`/`adb pull` bila diizinkan manifest | Mengekstrak seluruh data aplikasi. |
| Malware lain di perangkat yang sama | Proses tanpa hak root; bisa membaca SD card, tidak bisa membaca data dir aplikasi lain | Mencuri data yang salah tempat (mis. tertulis ke penyimpanan bersama). |
| Penyadap jaringan (MITM) | Menguasai Wi-Fi/proxy, bisa memasang CA pengguna | Membaca/mengubah lalu lintas, mencuri API key. |
| Pihak yang menemukan artefak di repo | Akses ke git history dan berkas yang ter-commit | Mencari kredensial yang tidak sengaja ter-commit. |
| Penguji/QA penerima build | Memasang build debug yang dibagikan | Bukan penyerang; tetapi logcat di perangkatnya bisa dibaca siapa pun yang memegang perangkat. |

---

## 4. Jalur serangan dan kontrol

Format: **STRIDE / OWASP** → jalur → kontrol → sisa risiko.

### T1 — API key bocor lewat URL permintaan
**STRIDE:** Information Disclosure · **OWASP M5** (Insecure Communication)

Kode minggu 14 membentuk URL `...:generateContent?key=<API_KEY>`
(`ai_service.dart`). Query string jauh lebih mudah tercatat daripada
header: log proxy, riwayat URL alat network, pesan error yang menyertakan
URL, dan `LogInterceptor` yang mencetak `uri:`.

Kontrol: kirim key di header `x-goog-api-key` (mekanisme resmi Gemini
REST), URL bersih tanpa query.

Bukti: `test/security/api_key_wire_test.dart` (server HTTP lokal sungguhan
membaca request line dan header) + `test/security/api_key_transport_test.dart`.

### T2 — Pesan error server tampil di UI
**STRIDE:** Information Disclosure · **OWASP M4** (Insufficient Input/Output Validation)

`_messageForStatus(status, body)` meneruskan `error.message` dari respons
Gemini apa adanya. Bila server atau proxy di tengah memantulkan nilai
sensitif (potongan key, header, stack trace), teks itu muncul di layar dan
ikut di screenshot.

Kontrol: pesan error seluruhnya berasal dari daftar tetap milik aplikasi;
body respons tidak lagi dibaca untuk menyusun pesan.

Bukti: `test/security/api_key_transport_test.dart` (grup SEC-002) +
`test/ai/ai_service_test.dart` (test lama yang mengunci perilaku berbahaya
sudah dibalik, dengan komentar penjelasan).

### T3 — Penyimpanan API key memakai jalur lama plugin
**STRIDE:** Information Disclosure / Tampering · **OWASP M9** (Insecure Data Storage)

`const FlutterSecureStorage()` pada flutter_secure_storage 9.2.4 berarti
`encryptedSharedPreferences = false`: kunci RSA-2048 (`RSA/ECB/PKCS1Padding`)
membungkus kunci AES, nilai dienkripsi `AES/CBC/PKCS7Padding` — CBC tanpa
autentikasi, dan PKCS#1 v1.5 punya riwayat serangan padding oracle.

Kontrol: `AndroidOptions(encryptedSharedPreferences: true)` → Jetpack
Security, AES256-SIV untuk nama kunci, AES256-GCM untuk nilai, master key
di Android Keystore.

Bukti: `test/security/secure_storage_config_test.dart` (konfigurasi) +
`docs/evidence/device-secure-storage-{before,after}.txt` (isi berkas
`shared_prefs` di perangkat, dengan kontrol positif).

Catatan penting: nilai API key **sudah** terenkripsi pada jalur lama. Yang
berubah adalah algoritmanya, dan nama kunci yang tadinya terbaca sebagai
teks base64 kini ikut terenkripsi. Klaim "dulu plaintext" tidak dipakai.

### T4 — Data aplikasi ikut cloud backup / transfer perangkat
**STRIDE:** Information Disclosure · **OWASP M8** (Security Misconfiguration)

Manifest minggu 14 tidak menyetel `allowBackup`, sehingga default Android
(`true`) berlaku. `adb shell dumpsys package` pada build minggu 14
menunjukkan flag `ALLOW_BACKUP` aktif. Akibatnya `offline_notes.db`
(seluruh catatan pengguna) dan `shared_prefs` bisa tersalin ke Google Drive
pengguna atau ke perangkat baru.

Kontrol: `allowBackup="false"`, `fullBackupContent="false"`,
`dataExtractionRules` (Android 12+) yang mengecualikan `root`, `database`,
`sharedpref`, `file`, `external` dari cloud-backup **dan** device-transfer.

Bukti: `tool/check_android_hardening.py` (A1–A3), `dumpsys package` di
`docs/evidence/device-after.txt`, `aapt2 dump xmltree` di `static-after.txt`.

### T5 — Lalu lintas bisa turun ke HTTP polos, atau dipercaya lewat CA pengguna
**STRIDE:** Tampering / Information Disclosure · **OWASP M5**

Tanpa `networkSecurityConfig`, aplikasi menerima CA yang dipasang pengguna.
Di jaringan yang dikuasai penyerang, memasang CA + proxy sudah cukup untuk
membaca seluruh HTTPS. `usesCleartextTraffic` juga tidak diset.

Kontrol: `usesCleartextTraffic="false"` + `network_security_config.xml`
dengan `cleartextTrafficPermitted="false"` dan `trust-anchors` hanya
`system` (tanpa `debug-overrides`).

Konsekuensi yang diterima: debugging HTTPS dengan mitmproxy menjadi tidak
mungkin di build mana pun. Itu disengaja; dicatat di `risk-register.md`.

Bukti: `tool/check_android_hardening.py` (A4–A5) + kontrol negatif
`hardening-check-negative.txt` (CA pengguna ditambahkan → A5 gagal).

### T6 — Permission iklan diminta tanpa kebutuhan
**STRIDE:** Information Disclosure · **OWASP M6** (Inadequate Privacy Controls)

`play-services-measurement` (dependensi `firebase_analytics`) membawa
`AD_ID`, `ACCESS_ADSERVICES_ATTRIBUTION`, `ACCESS_ADSERVICES_AD_ID`.
APK minggu 14 membuktikannya lewat `aapt2 dump badging`. Aplikasi tidak
menampilkan iklan; meminta advertising ID berarti mengumpulkan identifier
yang tidak diperlukan.

Kontrol: entri `<uses-permission ... tools:node="remove" />` di manifest
utama sehingga manifest merger mencabutnya.

Bukti: `aapt2 dump badging` APK jadi di `static-after.txt` (sebelum/sesudah
berdampingan).

### T7 — Isi permintaan tercetak ke logcat
**STRIDE:** Information Disclosure · **OWASP M8 / M6**

`createDio()` memasang `LogInterceptor(requestBody: true)` tanpa syarat.
Diukur di perangkat, bukan diperkirakan (`device-logging-probe.txt`):

- build **debug**: jalur produksi mencetak `*** Request ***`, URI, header,
  dan body ke logcat — build inilah yang dipegang penguji;
- build **rilis**: tidak mencetak, tetapi hanya karena dio 5.11.1 membungkus
  `print` bawaannya di dalam `assert` (dibuang saat rilis). Kontrol D
  menunjukkan mengganti `logPrint` sudah cukup untuk membocorkan lagi.

Kontrol: interceptor hanya dipasang bila `enableLogging` true; default
mengikuti `kDebugMode`.

Bukti: `test/security/dio_logging_test.dart` + `device-logging-probe.txt`
(termasuk kontrol alat `print`/`debugPrint` agar hasil "0" sah).

### T8 — Kode rilis mudah dibaca (tanpa obfuscation)
**STRIDE:** Information Disclosure · **OWASP M7** (Insufficient Binary Protection)

Build minggu 14 tanpa `--obfuscate --split-debug-info`. Nama kelas/metode
Dart dan string tetap terbaca setelah `unzip` APK.

Kontrol: build rilis memakai `--obfuscate --split-debug-info=build/symbols`;
berkas simbol disimpan agar stack trace produksi tetap bisa disimbolkan.

Bukti: `docs/evidence/static-after.txt` (berkas simbol + hash).

### T9 — Build debug dibagikan membawa kernel Dart
**STRIDE:** Information Disclosure · **OWASP M7**

Terbukti saat verifikasi: pada build debug, string literal aplikasi
(termasuk nilai dummy uji) ditemukan di `app_flutter/flutter_assets/kernel_blob.bin`
oleh `grep` di perangkat. Build rilis tidak memuat berkas itu.

Kontrol: bukan perubahan kode — ini konsekuensi build debug. Yang dilakukan:
hanya build rilis yang dipakai untuk distribusi, dan temuan ini dicatat agar
tidak ada yang membagikan build debug berisi data uji.

### T10 — Kunci signing bocor
**STRIDE:** Spoofing · **OWASP M8**

Bila `.jks` dan kata sandinya bocor, penyerang bisa menandatangani APK
dengan identitas aplikasi ini.

Kontrol: `android/key.properties` dan `*.jks` ter-ignore git
(`android/.gitignore`), signing bersifat kondisional di
`build.gradle.kts` (tanpa berkas kunci, build tetap jalan tanpa signing
rilis). Repo tidak memuat kunci.

Sisa risiko: kunci berada di disk pengembang tanpa passphrase manager.
Dicatat di `risk-register.md` sebagai risiko yang diterima.

### T11 — Kredensial ter-commit di repo
**STRIDE:** Information Disclosure · **OWASP M8**

Ditemukan pada audit: `06-.../google-services.json` (dari minggu 6)
ter-commit dan memuat API key (`AIza...`). Itu berkas minggu lain dan bukan
bagian aplikasi minggu 15, jadi tidak diubah di sini.

Tindakan: dicatat di `risk-register.md` sebagai temuan terbuka dengan
rekomendasi rotasi + pembersihan riwayat oleh pemilik repo. Tidak ada
penghapusan berkas minggu lain tanpa izin pemilik.

---

## 5. Matriks risiko awal (sebelum perbaikan)

Skala: Kemungkinan (K) dan Dampak (D) 1–5; Risiko = K × D.
Ambang: ≥15 tinggi, 8–14 sedang, ≤7 rendah.

| ID | Temuan | K | D | R | Tingkat |
|----|--------|---|---|---|---------|
| T1 | API key di query string | 4 | 5 | 20 | Tinggi |
| T2 | Pesan error server ke UI | 3 | 3 | 9 | Sedang |
| T3 | Secure storage jalur lama (CBC) | 3 | 4 | 12 | Sedang |
| T4 | `allowBackup` default (catatan ikut backup) | 4 | 4 | 16 | Tinggi |
| T5 | Tanpa network security config | 3 | 5 | 15 | Tinggi |
| T6 | Permission iklan diminta | 3 | 2 | 6 | Rendah |
| T7 | Log HTTP tanpa syarat | 4 | 3 | 12 | Sedang |
| T8 | Tanpa obfuscation | 4 | 2 | 8 | Sedang |
| T9 | Kernel Dart di build debug | 3 | 2 | 6 | Rendah |
| T10 | Kunci signing di disk | 2 | 5 | 10 | Sedang |
| T11 | API key ter-commit (minggu 6) | 5 | 4 | 20 | Tinggi |

Setelah perbaikan, T1–T9 turun; T10 dan T11 tetap terbuka karena berada di
luar cakupan yang boleh diubah minggu ini. Rincian status ada di
`security-review.md`, dan alasan penerimaan ada di `risk-register.md`.
