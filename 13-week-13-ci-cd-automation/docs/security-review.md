# Tinjauan Keamanan Pipeline — Minggu 13

Codelab minggu 13 meminta "risiko keamanan yang masih perlu ditangani".
Dokumen ini memisahkan **yang sudah dimitigasi** dari **yang masih terbuka**,
dan menyebut bukti untuk masing-masing. Tidak ada klaim "aman" tanpa syarat.

## 1. Ringkasan

| # | Risiko | Status | Bukti / mitigasi |
|---|---|---|---|
| 1 | Artefak ditandatangani **debug keystore** | **TERBUKA** | `apksigner verify --print-certs` → `CN=Android Debug` |
| 2 | Action dipanggil lewat tag (`@v4`), bukan commit SHA | **TERBUKA (rendah)** | `ci.yml`, `flutter-ci.yml` memakai `@v4`/`@v2` |
| 3 | `--dart-define` bisa diekstrak dari APK | **Dokumentasi** | Tidak dipakai untuk secret di repo ini |
| 4 | PR dari fork tidak mendapat secret | **Aman by design** | Tidak ada secret di workflow |
| 5 | Artefak dapat diunduh publik selama 7 hari | **TERBUKA (rendah)** | `retention-days: 7` |
| 6 | `pull_request_target` memberi secret ke kode fork | **Dihindari** | Tidak dipakai sama sekali |
| 7 | Token default terlalu luas | **Dimitigasi** | `permissions: contents: read` |
| 8 | Dependency berubah tanpa terlihat | **Terbuka (sedang)** | `pubspec.lock` di-commit; belum ada `dependabot` |

## 2. Yang sudah dimitigasi

### 2.1 Permission minimum

Kedua workflow mendeklarasikan:

```yaml
permissions:
  contents: read
```

Tanpa blok ini, `GITHUB_TOKEN` mewarisi default repository. Workflow ini hanya
membaca kode dan mengunggah artefak — mengunggah artefak tidak memerlukan
token tulis, jadi `contents: read` sudah cukup. Tidak ada `write` di mana pun;
diverifikasi `python tool/validate_workflows.py`.

### 2.2 Tidak ada secret sama sekali

`flutter-ci.yml` tidak memakai `secrets.*`. Artinya:

- PR dari fork tidak "kehilangan" apa pun — memang tidak ada yang dibutuhkan.
- Tidak ada nilai sensitif yang bisa tercetak ke log.
- Risiko #4 dan #6 (kebocoran secret ke kode dari fork) tidak berlaku.

API key AI pada aplikasi **tidak** dikompilasi ke build: `ApiKeyStore` menyimpannya
di `flutter_secure_storage` saat runtime. Build release tidak membawa kredensial.

### 2.3 `pull_request_target` tidak dipakai

`pull_request_target` berjalan dengan konteks branch dasar dan mendapat akses
secret, padahal kodenya berasal dari PR (termasuk fork). Ini pola kebocoran
yang dikenal. Workflow di repo ini memakai `pull_request` biasa.

### 2.4 Konkurensi membatasi run yang menumpuk

`concurrency` dengan `cancel-in-progress: true` membatalkan run lama pada ref
yang sama. Efek sampingnya juga mengurangi permukaan: run yang tidak lagi
relevan tidak menghabiskan kuota dan tidak meninggalkan artefak usang.

## 3. Yang masih terbuka

### 3.1 Artefak release ditandatangani debug keystore — RISIKO UTAMA

`android/app/build.gradle.kts` masih berisi:

```kotlin
release {
    // TODO: Add your own signing config for the release build.
    // Signing with the debug keys for now, so `flutter run --release` works.
    signingConfig = signingConfigs.getByName("debug")
}
```

Bukti dari artefak yang benar-benar dibangun:

```
$ apksigner verify --print-certs app-release.apk
Signer #1 certificate DN: C=US, O=Android, CN=Android Debug
Signer #1 certificate SHA-256 digest: 279c7840dae0117907ed1ad2ffa783a6fee23211a6b775022fa393a77b79c4c
```

**Konsekuensi:** APK/AAB ini **hanya untuk uji internal**. Google Play menolak
aplikasi bertanda tangan debug, dan debug key bersifat publik (siapa pun bisa
memilikinya) sehingga integritas rilis tidak terjamin.

**Mitigasi yang benar (belum dikerjakan, sengaja):** buat upload keystore,
simpan sebagai base64 di GitHub Actions Secrets (`KEYSTORE_BASE64`,
`KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`), lalu injeksikan **hanya pada
workflow rilis yang dibatasi** (`on: push: tags: ['v*']`) — bukan pada
`pull_request`. Keystore produksi tidak boleh masuk repository.

Kenapa belum dikerjakan sekarang: membuat keystore produksi adalah keputusan
pemilik akun Play dan menyangkut material rahasia jangka panjang. Membuatnya
diam-diam lalu menyimpannya di repo akan **menambah** risiko, bukan mengurangi.
Yang benar adalah mendokumentasikannya sebagai pekerjaan yang harus dilakukan
sebelum rilis pertama.

### 3.2 Action dipanggil lewat tag, bukan SHA

`actions/checkout@v4`, `subosito/flutter-action@v2`,
`actions/upload-artifact@v4`, `actions/setup-java@v4` mengacu ke tag yang bisa
dipindahkan pemilik action. Praktik hardening: pin ke commit SHA
(`actions/checkout@11bd71901bbe5b1630ceea73d27597364c9af683`).

Belum dikerjakan karena tag mayor dari action resmi GitHub dipelihara dengan
baik dan ini portofolio praktikum, bukan layanan produksi. Dicatat sebagai
utang, bukan dianggap selesai.

### 3.3 Artefak dapat diunduh selama 7 hari

Untuk repository publik, artefak bisa diunduh siapa pun yang bisa melihat run.
Ini bukan dugaan lagi: run `b953ee5` menghasilkan `android-builds` (77,7 MB)
dan `coverage-lcov` (3,3 KB) yang terdaftar di API publik dan kedaluwarsa
2026-12-19. Isinya APK/AAB yang tidak memuat kredensial (lihat 2.2), tetapi
memuat kode aplikasi. `retention-days: 7` membatasi jendelanya. Kalau nanti ada
build yang memuat konfigurasi sensitif, retensi harus dipersingkat atau
artefak tidak diunggah untuk PR dari fork.

### 3.4 Dependency belum diaudit otomatis

`pubspec.lock` di-commit sehingga versi tidak bergeser diam-diam. Tetapi belum
ada `dependabot.yml` maupun `flutter pub outdated` di pipeline, jadi
ketergantungan yang punya kerentanan baru tidak akan memerahkan CI. Ini
pekerjaan lanjutan yang jelas, bukan sesuatu yang sudah tertangani.

## 4. Yang tidak boleh disalahpahami

- **`--dart-define` bukan secret.** Nilai yang dikompilasi bisa diekstrak dari
  APK. Codelab menyebut ini eksplisit; repo ini tidak memakai `--dart-define`
  untuk apa pun yang sensitif.
- **CI hijau ≠ siap rilis.** Yang dibuktikan pipeline: kode terformat, lolos
  analisis, test lulus, APK/AAB terbangun. Yang **tidak** dibuktikan: signing
  produksi, izin aplikasi, perilaku di perangkat nyata, dan kebijakan Play.
- **Test lulus ≠ aplikasi benar.** 124 test memeriksa perilaku tertentu; tidak
  ada test yang memeriksa kebocoran data atau penyalahgunaan izin.
