# Tinjauan Keamanan — Minggu 14 (Deployment & Monitoring)

Codelab menegaskan: **distribusi internal tetap rilis aplikasi**. Tester
diundang, signing key dilindungi, dan data pribadi tidak boleh masuk log.
Dokumen ini memeriksa kode dan konfigurasi minggu 14 terhadap tiga hal itu,
dengan bukti yang bisa dijalankan ulang.

Berkas yang diperiksa: `lib/main.dart`, `lib/core/telemetry.dart`,
`lib/features/notes/presentation/pages/notes_page.dart`,
`android/app/build.gradle.kts`, `android/settings.gradle.kts`,
`android/.gitignore`, `pubspec.yaml`, `.github/workflows/beta-release.yml`.

---

## 1. Ringkasan risiko

| # | Risiko | Tingkat | Status |
|---|---|---|---|
| R1 | Password keystore tersimpan plaintext di `key.properties` | Sedang | Diterima + dibatasi (lihat §2.1) |
| R2 | Keystore memakai format JKS (legacy) | Rendah | Dicatat; perbaikan disarankan (§2.2) |
| R3 | Artefak CI ditandatangani debug, bisa disalahartikan sebagai rilis | Sedang | **Tertutup** oleh dokumentasi + nama job (§2.3) |
| R4 | Data pribadi bocor ke Analytics | **Tinggi** | **Tertutup** oleh desain + test negatif (§2.4) |
| R5 | Data pribadi bocor lewat pesan error ke Crashlytics | Sedang | Sebagian tertutup; sisa risiko dicatat (§2.5) |
| R6 | `--dart-define` dianggap rahasia | Rendah | Ditegaskan bukan rahasia (§2.6) |
| R7 | `TELEMETRY_SELF_TEST` aktif di build yang didistribusikan | Rendah | Default mati + dibuktikan (§2.7) |
| R8 | `google-services.json` dianggap secret / di-ignore | Rendah | Klarifikasi (§2.8) |
| R9 | Pengujian hanya di emulator, bukan perangkat nyata | Sedang | Dicatat sebagai batasan (§2.9) |

---

## 2. Rincian

### 2.1 R1 — Password keystore di `key.properties`

**Fakta:** `android/key.properties` berisi `storePassword` dan `keyPassword`
dalam teks biasa. Berkas ini ada di disk dan dipakai build lokal.

**Kenapa tetap diterima:** Gradle memang membaca kredensial signing dari
berkas semacam ini; alternatifnya (environment variable / secret manager)
tidak tersedia untuk build lokal di mesin ini. Yang penting adalah berkasnya
**tidak masuk repository**.

**Bukti ter-ignore (dengan kontrol positif):**

```
$ git check-ignore -v 14-.../android/key.properties
14-week-14-deployment-monitoring/week5_offline_notes/android/.gitignore:12:key.properties

$ git check-ignore -v 14-.../lib/main.dart
(exit 1 = TIDAK ter-ignore, sesuai harapan)
```

**Bukti keystore di luar repo:**

```
$ Get-ChildItem -Recurse -Include *.jks,*.keystore
(0 hasil di dalam repository)
```

Keystore ada di `%USERPROFILE%\.android\keys\week14-beta.jks` — di luar
repository, di profil pengguna.

**Sisa risiko:** siapa pun yang bisa membaca disk ini bisa membaca password.
Untuk praktikum, keystore ini **sekali pakai dan bukan keystore produksi**.
Kalau nanti ada rilis sungguhan, keystore dan password harus dibuat ulang dan
disimpan di secret manager, bukan di berkas.

### 2.2 R2 — Format JKS

`keytool` mencetak peringatan saat membuat keystore:

```
Warning: The JKS keystore uses a proprietary format. It is recommended to
migrate to PKCS12 which is an industry standard format...
```

Tidak saya perbaiki sekarang karena keystore ini hanya untuk satu siklus
praktikum, dan migrasi berarti membangun ulang artefak (hash berubah lagi).
Dicatat sebagai utang teknis.

### 2.3 R3 — Artefak CI debug-signed

`android/app/build.gradle.kts` memakai keystore beta **hanya bila**
`key.properties` ada; kalau tidak, ia jatuh ke `signingConfigs.getByName("debug")`.
Itu disengaja supaya CI tanpa secret tetap hijau.

**Risiko:** orang bisa mengunduh `release-aab` dari tab Actions dan
mengiranya sebagai rilis bertanda tangan.

**Mitigasi yang sudah ada:**
- Nama workflow `Beta Release`, nama artefak `release-aab`, retensi 14 hari.
- Komentar panjang di kepala `beta-release.yml` dan di `build.gradle.kts`.
- `docs/release-report.md` §3 memisahkan artefak CI dari artefak distribusi
  dan menyebut bahwa hash-nya memang berbeda.
- Bukti bahwa artefak lokal **bukan** debug:
  `Signer #1 certificate DN: CN=Week14 Beta, ...` (bukan `CN=Android Debug`).

**Sisa risiko:** tidak ada pagar teknis yang mencegah salah pakai. Pagar
teknis yang benar adalah menaruh keystore di GitHub Secrets — dan itu berarti
CI memegang kunci rilis, yang punya risikonya sendiri. Untuk praktikum,
pemisahan lewat dokumentasi + nama dianggap cukup.

### 2.4 R4 — Data pribadi ke Analytics

Ini risiko paling serius di minggu 14, karena Analytics mengirim data **keluar
dari perangkat**.

**Kontrol desain:**

1. Hanya **satu** event: `note_saved`.
2. Parameternya hanya `screen_name`, nilainya konstanta `'notes'`.
3. Konstanta nama event/parameter didefinisikan di satu berkas
   (`lib/core/telemetry.dart`), sehingga penambahan field baru harus melewati
   berkas itu.
4. Event dikirim setelah simpan berhasil, dari `notes_page.dart`, dan tidak
   menerima objek `Note` sama sekali — jadi judul/isi tidak punya jalur masuk.

**Bukti mesin (dua arah):**

```
$ flutter test test/telemetry/telemetry_test.dart
00:03 +7: All tests passed!
```

Termasuk assertion negatif dengan nilai yang sengaja mudah dicari:

```
judul bocor: {screen_name: notes, note_title: RahasiaPasienA}
```

Baris di atas adalah keluaran saat saya **sengaja** membocorkan judul untuk
membuktikan test-nya bekerja. Pada kode yang benar, test itu hijau.
Log lengkap: `docs/evidence/red-before-telemetry.txt`.

**Sisa risiko:** kalau nanti ada developer menambah `parameters` baru, test
negatif yang ada hanya memeriksa `note_saved`. Event baru perlu test baru.
Ini keterbatasan yang wajar, tetapi perlu disebut.

### 2.5 R5 — Pesan error ke Crashlytics

`FlutterError.onError` diarahkan ke `recordFlutterFatalError`, dan
`PlatformDispatcher.instance.onError` ke `recordError(..., fatal: true)`.
Keduanya mengirim **pesan error** ke Crashlytics.

**Risiko:** kalau suatu saat ada kode yang menulis
`throw Exception('Gagal menyimpan "${note.title}"')`, judul catatan akan ikut
terkirim. Saat ini tidak ada.

**Bukti tidak ada pencetakan data di `lib/`:**

```
$ rg -n "debugPrint|print\(|developer\.log" lib
lib\main.dart:45:    debugPrint('Firebase tidak tersedia; telemetry dimatikan: $error');
lib\main.dart:75:    debugPrint('TELEMETRY_SELF_TEST aktif: error non-fatal dikirim.');
```

Hanya dua baris, keduanya pesan tetap (yang pertama menyertakan objek error
Firebase, bukan data pengguna). Kontrol positif: 39 berkas `.dart` diperiksa.

**Sisa risiko:** tidak ada aturan yang mencegah pesan exception baru memuat
data pengguna. Mitigasi yang disarankan untuk rilis nyata: larangan
menginterpolasi data pengguna ke pesan exception, ditulis di panduan
kontribusi.

### 2.6 R6 — `--dart-define` bukan rahasia

`TELEMETRY_SELF_TEST` dibaca dengan `bool.fromEnvironment`. Ini **bukan**
mekanisme rahasia: nilai `--dart-define` dikompilasi ke dalam aplikasi dan
bisa dibaca siapa pun yang punya APK-nya.

Karena itu saya **tidak** memakai `--dart-define` untuk API key, token, atau
kredensial apa pun. API key Gemini di aplikasi ini disimpan di secure storage
perangkat oleh fitur minggu 6-10, bukan di `--dart-define`.

### 2.7 R7 — `TELEMETRY_SELF_TEST` di build distribusi

Kalau flag ini aktif di build yang dikirim ke tester, Crashlytics akan menerima
error buatan setiap kali aplikasi dibuka — merusak sinyal.

**Kontrol:** `bool.fromEnvironment('TELEMETRY_SELF_TEST')` default `false`.
Build yang diuji di emulator (dan AAB di `docs/evidence/release-candidate.txt`)
dibangun **tanpa** flag ini, sehingga jalur error buatan tidak ada di artefak.

**Bukti:** log start aplikasi tidak memuat
`TELEMETRY_SELF_TEST aktif: error non-fatal dikirim.`
(lihat `docs/evidence/telemetry-unavailable.txt`).

### 2.8 R8 — `google-services.json`

Berkas ini berisi **identifier klien** (`project_id`, `mobilesdk_app_id`,
`api_key` yang dibatasi per aplikasi). Ia **bukan** rahasia dan memang
dirancang untuk ikut dalam artefak aplikasi.

Karena itu ia **tidak** saya masukkan ke `.gitignore`. Yang perlu dilakukan
di sisi Firebase Console (bukan di repo): batasi API key agar hanya menerima
pemanggilan dari package `com.example.week5_offline_notes` dengan sidik jari
sertifikat yang benar.

Saat dokumen ini ditulis, berkas tersebut **belum ada**, sehingga Firebase
mati dan aplikasi memakai `NoopTelemetry`.

### 2.9 R9 — Pengujian hanya di emulator

Emulator tidak membuktikan: perilaku pada perangkat dengan Play Services
sungguhan, sidik jari sertifikat perangkat, atau kebijakan Play Integrity.

**Kontrol:** semua dokumen menyebut **emulator**, dan `ro.kernel.qemu = 1`
dikutip sebagai bukti. Tidak ada klaim "diuji di HP".

---

## 3. Yang tidak dikirim ke layanan monitoring

Daftar ini adalah aturan yang saya pegang, bukan sekadar niat:

| Data | Dikirim? | Alasan |
|---|---|---|
| Judul catatan | **Tidak** | Data pribadi pengguna; tidak diperlukan untuk mengukur pemakaian |
| Isi catatan | **Tidak** | idem |
| Jumlah catatan / panjang teks | **Tidak** | Bisa dipakai mengidentifikasi pola pengguna |
| Email / nama | **Tidak** | Tidak pernah dikumpulkan aplikasi |
| API key Gemini | **Tidak** | Rahasia; disimpan di secure storage perangkat |
| Token / kredensial | **Tidak** | Tidak ada di jalur telemetry |
| Nama layar (`screen_name`) | **Ya** | Tidak mengidentifikasi orang; diperlukan untuk tahu fitur mana yang dipakai |
| Stack trace error | **Ya** | Diperlukan untuk memperbaiki bug; tidak memuat data pengguna saat ini |

---

## 4. Ceklis sebelum rilis nyata

- [x] Keystore di luar repository, `key.properties` ter-ignore (dengan kontrol positif)
- [x] Artefak distribusi bukan debug-signed (`apksigner` + `keytool`)
- [x] Tidak ada event yang membawa judul/isi catatan (test negatif)
- [x] `--dart-define` tidak dipakai untuk rahasia
- [x] Jalur error buatan default mati
- [ ] `google-services.json` terpasang + API key dibatasi per package
- [ ] Keystore dimigrasi ke PKCS12 dan password disimpan di secret manager
- [ ] Diuji minimal sekali di perangkat fisik
- [ ] Aturan "jangan interpolasi data pengguna ke pesan exception" ditulis di panduan kontribusi
