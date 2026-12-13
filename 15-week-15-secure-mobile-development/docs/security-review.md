# Security Review — Week 15

Aplikasi: `week5_offline_notes` v1.3.0+15
Rentang: dari salinan `14-week-14-deployment-monitoring` (v1.2.0+14) ke
hasil hardening v1.3.0+15
Rujukan: OWASP Mobile Top 10 (2024), STRIDE (lihat `threat-model.md`)

Dokumen ini adalah hasil review: apa yang ditemukan, apa yang diubah, apa
yang dibuktikan, dan apa yang **tidak** bisa dibuktikan dalam sesi ini.

---

## Ringkasan

Sembilan temuan ditangani dengan kode/konfigurasi; dua temuan (T10, T11)
berada di luar cakupan yang boleh diubah minggu ini dan dilaporkan terbuka.

| ID | Temuan | Status | Bukti utama |
|----|--------|--------|-------------|
| SEC-001 | API key di query string | **Diperbaiki** | `api_key_wire_test.dart` (socket nyata) |
| SEC-002 | Pesan error server tampil di UI | **Diperbaiki** | `api_key_transport_test.dart` + device-after |
| SEC-003 | Secure storage jalur lama (CBC) | **Diperbaiki** | `secure_storage_config_test.dart` + berkas perangkat |
| SEC-004 | Backup/transfer data aplikasi | **Diperbaiki** | `check_android_hardening.py` A1–A3 + flag paket |
| SEC-005 | Log HTTP tanpa syarat | **Diperbaiki** | `dio_logging_test.dart` + probe perangkat |
| SEC-006 | Cleartext / CA pengguna dipercaya | **Diperbaiki** | `check_android_hardening.py` A4–A5 |
| SEC-007 | Permission iklan diminta | **Diperbaiki** | `aapt2 dump badging` sebelum/sesudah |
| SEC-008 | Build rilis tanpa obfuscation | **Diperbaiki** | `static-after.txt` (simbol + hash) |
| SEC-009 | Kredensial di pesan log aplikasi | **Diperbaiki** | `main.dart` hanya mencetak tipe error |
| SEC-010 | Kunci signing di disk pengembang | **Diterima** | `risk-register.md` R-01 |
| SEC-011 | API key ter-commit (minggu 6) | **Terbuka** | `risk-register.md` R-02 |

---

## Temuan dan perbaikan

### SEC-001 — API key dikirim di query string

**Sebelum** (`lib/ai/ai_service.dart`):

```dart
final url = Uri.parse(
  '$_kGeminiApiBase/$model:generateContent?key=$apiKey',
);
```

**Kenapa berbahaya.** Query string lebih mudah tercatat daripada header:
log proxy, riwayat URL alat network, `LogInterceptor` yang mencetak `uri:`,
dan pesan error yang menyertakan URL. Key di URL juga bisa ikut tersalin
saat pengguna membagikan tangkapan layar log.

**Sesudah:**

```dart
final url = Uri.parse('$_kGeminiApiBase/$model:generateContent');

response = await _httpClient.post(
  url,
  headers: {
    'Content-Type': 'application/json',
    'x-goog-api-key': apiKey,
  },
  body: jsonEncode(request.toJson()),
);
```

**Bukti.** Dua lapis:

1. `test/security/api_key_transport_test.dart` — memeriksa objek
   permintaan (`MockClient`).
2. `test/security/api_key_wire_test.dart` — **server HTTP lokal
   sungguhan**. `AiService` dihubungkan ke `HttpServer` di 127.0.0.1;
   yang diubah hanya tujuan koneksi. Test membaca request line dan header
   apa adanya dari socket, lalu menuntut: key ada di `x-goog-api-key`,
   URI tidak memuat `?`, tidak memuat `key=`, tidak memuat key.

Lapis kedua ditambahkan karena `MockClient` memotong permintaan sebelum
diserialisasi — ia membuktikan objek Dart, bukan byte yang dikirim.

**Batas.** Ini bukan pengamatan jaringan pasif (butuh root/mitmproxy di
perangkat). Yang dibuktikan adalah isi permintaan yang keluar dari
`http.Client`.

---

### SEC-002 — Pesan error server diteruskan ke UI

**Sebelum.** `_messageForStatus(status, body)` memanggil
`_extractApiMessage(body)` dan mengembalikan `error.message` dari respons
Gemini. Test lama (`HTTP 400 memakai pesan error dari API`) justru
**mengunci** perilaku ini sebagai benar.

**Kenapa berbahaya.** Body respons adalah data yang tidak dipercaya. Server
atau proxy di tengah bisa memantulkan nilai sensitif; teks itu muncul di
layar pengguna, ikut di tangkapan layar, dan (sebelum SEC-005) bisa ikut
ke log.

**Sesudah.** `_messageForStatus(int status)` tidak menerima body sama
sekali. Semua pesan berasal dari daftar tetap milik aplikasi. `_extractApiMessage`
dihapus.

**Bukti.**

- `test/security/api_key_transport_test.dart` grup SEC-002: HTTP 400
  dengan pesan server, HTTP 400 yang memantulkan API key, HTTP 500 berisi
  HTML/stack trace.
- Test lama dibalik, dengan komentar yang menjelaskan mengapa.
- **Dinamis:** build rilis dengan API key dummy menghasilkan HTTP 400.
  Yang tampil di layar adalah "Permintaan AI tidak valid. Periksa model
  dan coba lagi." — bukan "API key not valid. Please pass a valid key."
  (`docs/evidence/device-after.txt` bagian 6c,
  `screenshots/device-after-ai-error-sanitized.png`).

---

### SEC-003 — Secure storage memakai jalur lama

**Sebelum:**

```dart
const FlutterSecureStorage()
```

Pada `flutter_secure_storage` 9.2.4, `AndroidOptions()` default:

```dart
bool encryptedSharedPreferences = false;            // default
KeyCipherAlgorithm keyCipherAlgorithm =
    KeyCipherAlgorithm.RSA_ECB_PKCS1Padding;        // default
StorageCipherAlgorithm storageCipherAlgorithm =
    StorageCipherAlgorithm.AES_CBC_PKCS7Padding;    // default
```

Artinya: kunci RSA-2048 membungkus kunci AES, nilai dienkripsi AES-CBC
**tanpa autentikasi**, dan padding PKCS#1 v1.5 (riwayat Bleichenbacher).

**Sesudah:**

```dart
const kAndroidSecureStorageOptions = AndroidOptions(
  encryptedSharedPreferences: true,
);
```

Jetpack Security: AES256-SIV untuk nama kunci, AES256-GCM untuk nilai,
master key di Android Keystore.

**Yang harus dinyatakan jujur.** Nilai API key **sudah** terenkripsi pada
jalur lama. Klaim "sebelumnya plaintext" salah dan tidak dipakai. Yang
berubah dan bisa dibuktikan:

| | Sebelum | Sesudah |
|---|---|---|
| Nama kunci | base64 dari `"This is the prefix for a secure storage\n" + "ai_api_key"` — terbaca | base64 acak (`ATFNMGnY6nEvq+rpk7R0Vd6...`) |
| Algoritma nilai | AES-CBC (tanpa MAC) | AES-GCM (terautentikasi) |
| Keyset | satu entri | dua keyset Tink (`AesSivKey`, `AesGcmKey`) |

**Bukti.**

- `test/security/secure_storage_config_test.dart` — mengunci konfigurasi
  agar tidak kembali ke default tanpa ketahuan (analyzer tidak akan
  menangkapnya).
- `docs/evidence/device-secure-storage-before.txt` dan
  `-after.txt` — isi `shared_prefs` di perangkat, dengan **kontrol
  positif**: nilai dummy yang sama ditulis ke SharedPreferences biasa dan
  terbaca sebagai teks, membuktikan `cat`/`grep` memang melihat isi
  berkas. Tanpa kontrol itu, "tidak ditemukan" tidak bisa disimpulkan.

**Batas.** Migrasi otomatis (`checkAndMigrateToEncrypted`) **tidak diuji**
di sesi ini: butuh pemasangan berurutan 1.2.0 → 1.3.0 dengan data yang
sama, sementara setiap pemasangan di sesi ini didahului `uninstall`.

---

### SEC-004 — Data aplikasi ikut backup

**Sebelum.** `AndroidManifest.xml` tidak menyetel `allowBackup`. Default
Android `true`. `dumpsys package` pada build 1.2.0:
`pkgFlags=[ HAS_CODE ALLOW_CLEAR_USER_DATA ALLOW_BACKUP ]`.

**Kenapa berbahaya.** `offline_notes.db` berisi seluruh catatan pengguna —
data yang menurut desain aplikasi tidak pernah meninggalkan perangkat.
Dengan `ALLOW_BACKUP`, isinya bisa tersalin ke Google Drive pengguna atau
ke perangkat baru.

**Sesudah.**

```xml
android:allowBackup="false"
android:fullBackupContent="false"
android:dataExtractionRules="@xml/data_extraction_rules"
```

`res/xml/data_extraction_rules.xml` mengecualikan `root`, `database`,
`sharedpref`, `file`, `external` dari **cloud-backup** dan
**device-transfer**. Dua lapis: kalau `allowBackup` diubah kelak, aturan
ekstraksi tetap mengecualikan.

**Bukti.**

- `tool/check_android_hardening.py` A1–A3 (dengan kontrol negatif: A1
  diubah ke `true` → gagal).
- `dumpsys package` build 1.3.0: `pkgFlags=[ HAS_CODE
  ALLOW_CLEAR_USER_DATA ]` — `ALLOW_BACKUP` **hilang**.
- `aapt2 dump xmltree` pada `res/4j.xml` di dalam APK jadi: 5 `exclude`
  di cloud-backup, 5 di device-transfer.

**Batas.** Percobaan `adb backup` menghasilkan berkas 0 byte pada **kedua**
versi karena perintah menunggu konfirmasi di layar perangkat dan sesi ini
tidak mengkliknya. Karena itu ukuran berkas **tidak** dipakai sebagai
bukti; yang dipakai adalah flag paket.

---

### SEC-005 — Log HTTP dipasang tanpa syarat

**Sebelum.**

```dart
dio.interceptors.add(LogInterceptor(requestBody: true, responseBody: false));
```

**Temuan yang mengoreksi dugaan awal.** Audit awal mengira ini membocorkan
isi permintaan pada build **rilis**. Eksperimen perangkat menunjukkan
sebaliknya, dan itu dicatat apa adanya di
`docs/evidence/device-logging-probe.txt`:

- build **debug**: jalur produksi ini mencetak `*** Request ***`, URI,
  header, dan body ke logcat. **Ini kebocoran nyata** — build debug adalah
  build yang dipegang penguji dan dipakai saat demo.
- build **rilis**: tidak mencetak. Tetapi bukan karena ada kontrol di
  aplikasi: dio 5.11.1 membungkus `print` milik `logPrint` bawaannya di
  dalam `assert` (`log.dart` baris 180), dan `assert` dibuang di rilis.
  Kontrol D pada evidence menunjukkan mengganti `logPrint` dengan satu
  fungsi biasa sudah cukup membuatnya mencetak lagi di rilis.

**Sesudah.**

```dart
final shouldLog = enableLogging ?? kDebugMode;
if (shouldLog) {
  dio.interceptors.add(
    LogInterceptor(requestBody: true, responseBody: false),
  );
}
```

**Alasan yang benar:** menghapus kebocoran pada build debug/profile, dan
menghapus ketergantungan pada detail internal pustaka. Bukan "menutup
kebocoran rilis".

**Bukti.** `test/security/dio_logging_test.dart` (dua cabang + default
mengikuti `kDebugMode`) dan probe perangkat dengan **kontrol alat**
(`print`/`debugPrint` polos tertangkap = 1), sehingga hasil "0" pada jalur
produksi sah disimpulkan.

---

### SEC-006 — Cleartext dan CA pengguna

**Sebelum.** Tidak ada `networkSecurityConfig`, tidak ada
`usesCleartextTraffic`. Aplikasi menerima CA yang dipasang pengguna.

**Sesudah.** `usesCleartextTraffic="false"` +
`res/xml/network_security_config.xml`:

```xml
<base-config cleartextTrafficPermitted="false">
    <trust-anchors>
        <certificates src="system" />
    </trust-anchors>
</base-config>
```

Tanpa `debug-overrides`. Konsekuensi yang disengaja: membaca trafik
aplikasi ini lewat mitmproxy/Charles **tidak bisa**, bahkan pada build
debug. Memudahkan debugging HTTPS berarti memudahkan MITM.

Certificate pinning sengaja **tidak** dipakai — lihat R-03 di
`risk-register.md`.

**Bukti.** `check_android_hardening.py` A4–A5, kontrol negatif (CA
pengguna ditambahkan → A5 gagal), dan `aapt2 dump xmltree` pada
`res/8G.xml` di APK jadi.

---

### SEC-007 — Permission iklan

**Sebelum.** APK 1.2.0 memuat `AD_ID`,
`ACCESS_ADSERVICES_ATTRIBUTION`, `ACCESS_ADSERVICES_AD_ID` (dibawa
`play-services-measurement`).

**Sesudah.** Empat entri `<uses-permission ... tools:node="remove" />` di
manifest utama, sehingga manifest merger mencabutnya dari hasil gabungan.

**Bukti.** `aapt2 dump badging` pada APK jadi:
`static-before.txt` (8 permission, 3 di antaranya iklan) vs
`static-after.txt` (5 permission, tanpa iklan).

---

### SEC-008 — Obfuscation

**Sebelum.** Build minggu 14 tanpa `--obfuscate --split-debug-info`.

**Sesudah.** Build rilis:

```
flutter build apk --release --obfuscate --split-debug-info=build/symbols
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
```

Berkas simbol (3 arsitektur, ~2,5–3,0 MB) disimpan agar stack trace
produksi tetap bisa disimbolkan.

**Bukti.** `docs/evidence/static-after.txt` (nama + ukuran + SHA-256
berkas simbol), `build-apk.txt`, `build-aab.txt`.

Efek sampingnya terlihat di perangkat: pesan Firebase pada build rilis
kini hanya `telemetry dimatikan (hca)` — nama kelas sudah di-obfuscate.

---

### SEC-009 — Pesan log aplikasi memuat detail error

**Sebelum.**

```dart
debugPrint('Firebase tidak tersedia; telemetry dimatikan: $error');
```

Pesan Firebase memuat project id, app id, dan stack trace Java lengkap.

**Sesudah.**

```dart
debugPrint(
  'Firebase tidak tersedia; telemetry dimatikan (${error.runtimeType}).',
);
```

**Bukti.** Build 1.2.0 di perangkat mencetak `PlatformException(Exception,
java.lang.Exception: Failed to load FirebaseOptions ... Stacktrace: ...)`;
build 1.3.0 mencetak `(hca)`. Keduanya tercatat di `device-after.txt`
bagian 5.

---

## Yang tidak diubah, dan alasannya

| Hal | Alasan tidak diubah |
|-----|---------------------|
| Nama paket `com.example.week5_offline_notes` | Mengganti applicationId memutus rantai update dari versi minggu sebelumnya; pengguna harus uninstall. Di luar cakupan hardening minggu ini. |
| Pagar signing (verifikasi sertifikat saat build) | Sudah berjalan (signing kondisional). Yang kurang adalah manajemen passphrase — lihat R-01. |
| Certificate pinning | Lihat R-03. |
| `google-services.json` minggu 6 | Berkas minggu lain; menghapusnya mengubah riwayat minggu lain tanpa izin pemilik repo. Lihat R-02. |
| `SharedPreferences` untuk `dark_mode`/`last_opened_at` | Tidak sensitif; mengenkripsinya menambah biaya tanpa manfaat. |

---

## Gate akhir

```
$ dart format --output=none --set-exit-if-changed .
Formatted 70 files (0 changed) in 0.58 seconds.        exit=0

$ flutter analyze --fatal-infos
No issues found! (ran in 109.9s)                       exit=0

$ flutter test --coverage
00:31 +148: All tests passed!                          exit=0

Coverage: LF=1115  LH=832  = 74.62%
(baseline 825/1122 = 73,53%. LH bergerak 831–833 antar-run karena jalur
 async; LF tetap. Lihat docs/evidence/coverage-runs.txt.)
```

```
$ python tool/check_android_hardening.py
[PASS] A1..A8 -> Ringkasan: 8 lolos, 0 gagal              exit=0
```

---

## Batas pembuktian sesi ini

Dinyatakan apa adanya, bukan disembunyikan:

1. **Tidak ada pengamatan jaringan pasif.** Bukti SEC-001 adalah isi
   permintaan di lapisan `http.Client`, bukan tangkapan paket.
2. **Tidak ada perangkat fisik.** Semua verifikasi dinamis di emulator
   `Pixel_7` (Android 13, API 33), image `google_apis_playstore`
   (`ro.build.type=user`), sehingga `adb root` dan `run-as` pada build
   rilis ditolak.
3. **Migrasi secure storage tidak diuji** (butuh upgrade berurutan).
4. **`adb backup` tidak dikonfirmasi**; bukti backup memakai flag paket.
5. **Jalur sukses AI (HTTP 200) tidak diuji di perangkat** karena tidak
   ada API key Gemini yang sah. Jalur sukses diuji di unit test dengan
   server lokal.
6. **Tidak ada analisis statis APK dengan MobSF/jadx/APKTool** — alat itu
   tidak tersedia. Inspeksi memakai `aapt2`, `apkanalyzer`, `apksigner`,
   dan `unzip`.
7. **Distribusi Firebase App Distribution tidak dijalankan**: tidak ada
   `google-services.json`, tidak ada sesi `firebase login`, dan CLI
   Firebase gagal (`ERR_REQUIRE_ESM`, Node 18.8.0 < 20). Karena itu tidak
   ada dashboard Crashlytics/Analytics yang bisa ditampilkan.
