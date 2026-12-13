# Minggu 15 — Secure Mobile Development

Security review dan hardening nyata untuk project `week5_offline_notes`
(basis Minggu 14): versi `1.3.0+15`, sembilan temuan keamanan ditutup
dengan kode dan konfigurasi, masing-masing dengan bukti yang bisa
dijalankan ulang.

**Status keseluruhan: SELESAI untuk bagian yang bisa dibuktikan.**
Semua gate hijau, APK/AAB rilis bertanda tangan berhasil dibangun dan
diuji di emulator. Yang **tidak** terverifikasi dinyatakan terbuka di
[§7](#7-yang-tidak-terverifikasi).

- **Project**: [`week5_offline_notes/`](week5_offline_notes/)
- **Basis**: salinan `14-week-14-deployment-monitoring/week5_offline_notes`
  (189 berkas, **0 beda SHA-256**)
- **Versi**: `1.3.0+15` (versionName `1.3.0`, versionCode `15`)
- **Signing**: keystore beta `CN=Week14 Beta` (kelanjutan kunci minggu 14)
- **Jumlah test**: **148** (131 dari Minggu 14 + 17 test keamanan)
- **Coverage**: 832/1115 baris (**74,62%**) pada gate terakhir; rentang
  831–833 (74,5–74,7%) antar-run; naik dari 73,53% di Minggu 14.
  Rincian dan alasannya: [`coverage-runs.txt`](docs/evidence/coverage-runs.txt)
- **APK rilis**: 52.041.154 B, `sha256 5896E10B…91666`, `--obfuscate`
- **AAB rilis**: 51.827.513 B, `sha256 8933581E…A515`

APK, AAB, dan berkas simbol **tidak** di-commit (ukurannya puluhan MB).
Salinan hasil build sesi ini ada di `%USERPROFILE%\w15-artifacts\`
(`w15-release.apk`, `w15-release.aab`, `symbols/`). Untuk membangun ulang
dari sumber, lihat [§4](#4-bukti-yang-bisa-dijalankan-ulang); hash di atas
bisa dicocokkan dengan `Get-FileHash`.

---

## 1. Materi yang dipelajari (ringkas)

| Topik | Inti |
|---|---|
| Threat modeling | STRIDE dipetakan ke OWASP Mobile Top 10, dibatasi pada aset yang benar-benar ada — bukan daftar generik |
| Insecure communication | API key tidak boleh di URL; query string lebih mudah tercatat daripada header |
| Insecure data storage | `flutter_secure_storage` default 9.x **bukan** jalur terenkripsi modern; harus eksplisit |
| Security misconfiguration | `allowBackup` default `true`; manifest tanpa `networkSecurityConfig` menerima CA pengguna |
| Privacy controls | Permission iklan yang tidak dipakai harus dicabut lewat `tools:node="remove"` |
| Binary protection | Build rilis perlu `--obfuscate` + `--split-debug-info` |
| Verifikasi | Klaim keamanan tanpa bukti yang bisa dijalankan ulang adalah opini |

**Tujuan pembelajaran:** menemukan masalah keamanan pada aplikasi sendiri,
memperbaikinya dengan perubahan yang bisa diverifikasi, dan melaporkan
dengan jujur apa yang belum terbukti.

---

## 2. Deliverables vs bukti

| # | Deliverable | Yang dikerjakan | Status | Bukti |
|---|---|---|---|---|
| 1 | `docs/threat-model.md` | 11 jalur serangan (T1–T11), 6 aset, 7 aktor, matriks risiko awal | **Selesai** | [`docs/threat-model.md`](docs/threat-model.md) |
| 2 | `docs/security-review.md` | 11 temuan: 9 diperbaiki, 1 diterima, 1 terbuka | **Selesai** | [`docs/security-review.md`](docs/security-review.md) |
| 3 | `docs/risk-register.md` | 10 risiko sisa dengan alasan penerimaan | **Selesai** | [`docs/risk-register.md`](docs/risk-register.md) |
| 4 | Hardening nyata + gate hijau | 6 perbaikan inti, 17 test baru, skrip pemeriksa | **Selesai** | [`tests-red.txt`](docs/evidence/tests-red.txt), [`tests-green.txt`](docs/evidence/tests-green.txt) |
| 5 | Build rilis ter-hardening | APK + AAB `1.3.0+15`, obfuscated, bertanda tangan | **Selesai** | [`build-apk.txt`](docs/evidence/build-apk.txt), [`static-after.txt`](docs/evidence/static-after.txt) |
| 6 | Verifikasi di perangkat | Emulator Pixel_7: alur catatan, API key, chat AI | **Selesai** | [`device-after.txt`](docs/evidence/device-after.txt) |
| 7 | `docs/ai-review.md` | Pembagian kerja, 5 kesalahan agen yang tertangkap, 7 batas bukti | **Selesai** | [`docs/ai-review.md`](docs/ai-review.md) |
| 8 | Screenshot + manifest | 27 berkas (18 dari test, 9 dari perangkat) dengan dimensi + SHA-256 | **Selesai** | [`docs/screenshots-manifest.md`](docs/screenshots-manifest.md) |

---

## 3. Enam perbaikan inti

| ID | Perbaikan | Sebelum → Sesudah |
|---|---|---|
| SEC-001 | API key lewat header | `…:generateContent?key=<KEY>` → header `x-goog-api-key` |
| SEC-002 | Pesan error tidak memantulkan server | `error.message` dari Gemini → daftar tetap milik aplikasi |
| SEC-003 | Secure storage modern | `AndroidOptions()` default (CBC) → `encryptedSharedPreferences: true` (GCM) |
| SEC-004 | Backup ditutup | `allowBackup` default `true` → `false` + `dataExtractionRules` |
| SEC-005 | Log hanya di debug | `LogInterceptor` tanpa syarat → `enableLogging ?? kDebugMode` |
| SEC-006 | TLS ketat | tanpa konfigurasi → `cleartextTrafficPermitted="false"` + hanya CA sistem |

Ditambah dua perbaikan kecil: pencabutan 4 permission iklan
(SEC-007) dan obfuscation build rilis (SEC-008).

---

## 4. Bukti yang bisa dijalankan ulang

```bash
cd week5_offline_notes

# 1. Gate
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage

# 2. Konfigurasi Android (8 pemeriksaan, keluar 1 bila ada pelanggaran)
python tool/check_android_hardening.py

# 3. Bukti MERAH (memang gagal: menguji rekonstruksi kode minggu 14)
flutter test tool/probes/red_baseline_test.dart

# 4. Build rilis
flutter build apk --release --obfuscate --split-debug-info=build/symbols
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
```

Harness probe (tidak dirilis, tidak diimpor `lib/main.dart`):

```bash
# Isi shared_prefs: produksi vs legacy (kontrol negatif)
flutter build apk --debug -t tool/probes/secure_storage_probe.dart
flutter build apk --debug -t tool/probes/legacy_secure_storage_probe.dart

# Perilaku log pada build rilis
flutter build apk --release -t tool/probes/logging_probe.dart
```

---

## 5. Hasil gate (apa adanya)

```
$ dart format --output=none --set-exit-if-changed .
Formatted 70 files (0 changed) in 0.58 seconds.        exit=0

$ flutter analyze --fatal-infos
Analyzing week5_offline_notes...
No issues found! (ran in 109.9s)                       exit=0

$ flutter test --coverage
00:31 +148: All tests passed!                          exit=0
Coverage: LF=1115 LH=832 = 74.62%
(lihat coverage-runs.txt: LH bergerak 831–833 antar-run karena jalur
 async; LF tetap. Baseline minggu 14: 825/1122 = 73,53%)

$ python tool/check_android_hardening.py
[PASS] A1 … A8  →  Ringkasan: 8 lolos, 0 gagal         exit=0
```

Kontrol negatif skrip (`hardening-check-negative.txt`): manifest sengaja
dirusak → A1, A4, A5, A6 **gagal** (4 lolos, 4 gagal). Skrip tidak
"selalu lolos".

---

## 6. Temuan yang mengubah kesimpulan awal

Bagian ini sengaja ditonjolkan karena paling mudah untuk tidak ditulis.

### 6.1 "Log bocor di build rilis" — dugaan awal SALAH

Dugaan awal: `LogInterceptor` tanpa syarat mencetak isi permintaan di
build **rilis**. Eksperimen perangkat menunjukkan sebaliknya:

| Build | Jalur produksi (`createDio()`) | `print` polos |
|---|---|---|
| Rilis | **0** baris `*** Request ***` | **1** (tertangkap) |
| Debug | **4** baris `*** Request ***` (A, B, C, D) + URI + header | — |

Pada build debug, penanda `A-default` (jalur produksi) muncul **2×**:
sekali di `*** Request ***` dan sekali di `*** Response ***`.

Penyebabnya dibaca dari sumber: dio 5.11.1 membungkus `print` milik
`logPrint` bawaannya di dalam `assert` (`log.dart:180`), dan `assert`
dibuang saat rilis. Kontrol D membuktikannya: mengganti `logPrint` dengan
satu fungsi biasa sudah cukup membuatnya mencetak lagi di rilis.

**Kesimpulan yang benar:** perbaikan tetap dilakukan, tetapi alasannya
"menghapus kebocoran pada build **debug** dan menghapus ketergantungan
pada detail internal pustaka" — bukan "menutup kebocoran rilis".

Bukti lengkap: [`device-logging-probe.txt`](docs/evidence/device-logging-probe.txt).

### 6.2 "API key tersimpan plaintext" — dugaan awal SALAH

Nilai API key **sudah** terenkripsi pada jalur lama (AES-CBC). Yang
terbaca hanyalah **nama kunci**. Yang berubah: CBC tanpa MAC → GCM, dan
nama kunci kini ikut terenkripsi. Lihat
[`device-secure-storage-before.txt`](docs/evidence/device-secure-storage-before.txt).

### 6.3 Kontrol positif menyelamatkan dua kesimpulan

- Nilai dummy **tidak ditemukan** di `FlutterSecureStorage.xml`, tetapi
  **ditemukan** di `FlutterSharedPreferences.xml` → `grep` memang bekerja.
- Tidak ada log HTTP di build rilis, tetapi `print`/`debugPrint` polos
  **tertangkap** → logcat memang merekam.

Tanpa kontrol, kedua hasil "0" itu tidak bisa disimpulkan apa pun.

---

## 7. Yang tidak terverifikasi

Dinyatakan terbuka, bukan disembunyikan:

| Hal | Sebab |
|---|---|
| Distribusi Firebase App Distribution | Tidak ada `google-services.json`, tidak ada sesi `firebase login`, CLI gagal (`ERR_REQUIRE_ESM`, Node 18.8.0 < 20) |
| Dashboard Crashlytics/Analytics | Bergantung pada distribusi di atas; di perangkat telemetry memang mati (`Firebase tidak tersedia`) |
| Migrasi secure storage lama → baru | Setiap pemasangan di sesi ini didahului `uninstall`; butuh upgrade berurutan `1.2.0` → `1.3.0` |
| `adb backup` sebagai bukti | Berkas 0 byte pada **kedua** versi karena dialog konfirmasi tidak diklik. Bukti backup memakai flag `ALLOW_BACKUP` yang hilang dari `dumpsys` |
| Jalur sukses AI (HTTP 200) di perangkat | Tidak ada API key Gemini yang sah. Jalur sukses diuji di unit test dengan server lokal |
| Pengamatan jaringan pasif | Butuh root/mitmproxy. Bukti SEC-001 adalah isi permintaan di lapisan `http.Client` |
| Analisis statis APK (MobSF/jadx) | Alat tidak tersedia. Inspeksi memakai `aapt2`, `apkanalyzer`, `apksigner`, `unzip` |
| Perangkat fisik | Hanya emulator `Pixel_7` (Android 13, API 33, image `google_apis_playstore` → tidak bisa di-root) |

---

## 8. Struktur folder

```
15-week-15-secure-mobile-development/
├── README.md
├── week5_offline_notes/            # project (salinan minggu 14 + hardening)
│   ├── lib/ai/ai_service.dart      # SEC-001 (header), SEC-002 (pesan tetap)
│   ├── lib/ai/storage/api_key_store.dart   # SEC-003
│   ├── lib/features/posts/data/dio_client.dart  # SEC-005
│   ├── lib/main.dart               # SEC-009 (log tanpa detail)
│   ├── android/app/src/main/AndroidManifest.xml  # SEC-004/006/007
│   ├── android/app/src/main/res/xml/             # aturan backup + TLS
│   ├── test/security/              # 17 test keamanan (4 berkas)
│   ├── tool/check_android_hardening.py           # 8 pemeriksaan + kontrol negatif
│   └── tool/probes/                # 4 harness verifikasi (tidak dirilis)
├── docs/
│   ├── threat-model.md
│   ├── security-review.md
│   ├── risk-register.md
│   ├── ai-review.md
│   ├── screenshots-manifest.md
│   └── evidence/                   # keluaran mentah gate, build, perangkat
└── screenshots/                    # 27 PNG (18 test + 9 perangkat)
```

---

## 9. Refleksi

**Apa yang paling mengejutkan?**
Dua dugaan awal saya tentang kebocoran ternyata salah, dan keduanya hanya
terbantah karena diuji di perangkat. Yang paling berbahaya bukan bug yang
tidak ditemukan, melainkan temuan yang **terlihat benar** dan lolos ke
laporan tanpa diuji.

**Perbaikan mana yang paling berdampak?**
`allowBackup="false"` (SEC-004). Ini satu baris, tetapi menutup jalur
keluarnya **seluruh catatan pengguna** ke cloud backup — data yang menurut
desain aplikasi tidak pernah meninggalkan perangkat. Sebelumnya flag
`ALLOW_BACKUP` aktif pada build minggu 14; sekarang hilang.

**Apa yang akan saya lakukan berbeda?**
Menulis kontrol positif **sebelum** menulis test, bukan setelah hasilnya
mencurigakan. Dua kali di minggu ini saya hampir menyimpulkan "aman" dari
hasil "0" yang belum tentu bermakna.
