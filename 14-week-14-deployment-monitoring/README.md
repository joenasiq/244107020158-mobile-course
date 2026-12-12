# Minggu 14 — Deployment dan Monitoring

Kandidat rilis beta untuk project `week5_offline_notes` (basis Minggu 13):
versi `1.2.0+14`, AAB bertanda tangan keystore beta, telemetry
(Crashlytics + satu event Analytics) di balik antarmuka yang bisa diuji.

**Status keseluruhan: TAHAN.** Kandidat lolos semua pemeriksaan dan sudah
diuji di emulator, tetapi **belum didistribusikan** dan **telemetry belum
terverifikasi di dashboard**. Alasannya di [§6](#6-keputusan-tahan) dan
[`docs/release-report.md`](docs/release-report.md).

- **Project**: [`week5_offline_notes/`](week5_offline_notes/)
- **Basis**: salinan `13-week-13-ci-cd-automation/week5_offline_notes` (124 test hijau)
- **Versi**: `1.2.0+14` (versionName `1.2.0`, versionCode `14`)
- **Signing**: keystore beta `CN=Week14 Beta` — **bukan** debug signing
- **Workflow baru**: `.github/workflows/beta-release.yml` (verify → build AAB → artefak)
- **Jumlah test**: **131** (124 dari Minggu 13 + 7 telemetry)
- **Coverage**: 825/1122 baris (73,53%) dari 36 berkas

---

## 1. Materi yang dipelajari (ringkas)

| Topik | Inti |
|---|---|
| CI → rilis beta | Build yang lolos cek dijadikan kandidat yang **bisa ditelusuri**: commit + versi + AAB + hasil gate |
| Track pengujian | Play Internal testing untuk lingkaran kecil; tanpa Play Console → **Firebase App Distribution** atau metode privat yang disetujui |
| Versioning | `1.2.0+14` = versionName + build number; build number **wajib naik** tiap unggahan; kaitkan ke commit/tag + catatan rilis |
| Gate sebelum rilis | `pub get` → `format --set-exit-if-changed` → `analyze --fatal-infos` → `test` → `build appbundle --release`, pada commit yang akan dirilis |
| Crashlytics | `firebase_crashlytics` + `firebase_analytics`; handler `FlutterError.onError` dan `PlatformDispatcher.instance.onError` dipasang **setelah** `Firebase.initializeApp()` |
| Analytics | Satu event **non-sensitif** (`note_saved`, param `screen_name`); dilarang mengirim isi formulir, email, token, ID pengguna |
| Verifikasi telemetry | Event muncul di dashboard dengan versi benar; error non-fatal buatan diterima; crash fatal hanya di perangkat uji |
| Triage | Bandingkan crash-free users/sessions, issue baru, pengguna terdampak, versi, laporan tester. Data agregat = **sinyal**, bukan bukti akar masalah |
| AI + log | Sanitasi dulu (token, email, ID, URL privat); minta hipotesis + bukti + langkah reproduksi; verifikasi dengan kode/test/perangkat |
| Keamanan | Distribusi internal **tetap rilis**: tester diundang, signing key dilindungi, `--dart-define` **bukan** secret |

**Tujuan pembelajaran:** menjelaskan alur kandidat rilis → beta; menyiapkan
versi + AAB untuk pengujian internal; mengonfigurasi Crashlytics & Analytics;
meninjau sinyal rilis dan menentukan tindak lanjut **berdasarkan bukti**;
memakai AI secara bertanggung jawab saat menganalisis log.

---

## 2. Deliverables vs bukti

| # | Deliverable codelab | Yang dikerjakan | Status | Bukti |
|---|---|---|---|---|
| 1 | Kandidat beta: versi, commit, AAB, hasil pemeriksaan | `1.2.0+14`, AAB 55.114.937 B, gate 131 hijau | **Sebagian** — commit belum ada | [`release-candidate.txt`](docs/evidence/release-candidate.txt), [`local-gate.txt`](docs/evidence/local-gate.txt) |
| 2 | Distribusi ke Internal testing / App Distribution + uji di perangkat | Diuji di **emulator** Pixel_7; App Distribution **belum** dijalankan | **Sebagian** | [`device-test.txt`](docs/evidence/device-test.txt), §5 |
| 3 | Crashlytics + satu event Analytics, **verifikasi di dashboard** | Terpasang & teruji mesin; dashboard **belum** dibuka | **Belum** | §4, `test/telemetry/telemetry_test.dart` |
| 4 | `docs/release-report.md` | Ada, memuat bukti distribusi, hasil uji, temuan, dampak, keputusan, langkah berikutnya | **Selesai** | [`docs/release-report.md`](docs/release-report.md) |
| 5 | Log AI: penggunaan, log disamarkan, cara verifikasi | 19 saran + 6 kesalahan + contoh sanitasi nyata | **Selesai** | [`docs/ai-log.md`](docs/ai-log.md) |
| 6 | Kejujuran bukti bila layanan tidak tersedia | Ditulis eksplisit: distribusi & dashboard tidak terjadi; alternatif adb didokumentasikan dengan hash | **Selesai** | §5, §6 |
| 7 | Refleksi 3 pertanyaan | Dijawab dengan angka, bukan opini | **Selesai** | §9 |

Tiga deliverable berstatus **Sebagian/Belum**. Itu bukan kelalaian yang
disamarkan — penyebabnya di §5 dan §6, dan langkah penutupnya di §10.

---

## 3. Versi dan signing

| Item | Nilai | Alasan |
|---|---|---|
| versionName | `1.2.0` | Naik **minor** dari `1.1.0`: ada penambahan kemampuan (telemetry, alur beta), tanpa perubahan yang merusak kompatibilitas |
| versionCode | `14` | Codelab: build number naik tiap unggahan; angka = minggu praktikum |
| applicationId | `com.example.week5_offline_notes` | Tidak diubah; awalan `com.example` memang **ditolak** Play Store, jadi jalur Play tertutup (lihat §7 R-Play) |
| Keystore | `%USERPROFILE%\.android\keys\week14-beta.jks` | Di luar repository |
| `key.properties` | `android/key.properties` | Ter-ignore (`git check-ignore` → cocok), berisi password plaintext — lihat [`security-review.md` §2.1](docs/security-review.md) |
| Fallback CI | debug signing bila `key.properties` tidak ada | Supaya CI tanpa secret tetap hijau |

**Bukti artefak distribusi bukan debug:**

```
$ apksigner verify --print-certs app-release.apk
Signer #1 certificate DN: CN=Week14 Beta, OU=Pemrograman Mobile, O=Polinema, L=Malang, ST=Jawa Timur, C=ID
Signer #1 certificate SHA-256 digest: 8ba3835ac31e7410a1d593620c2c844d242c8458634dfe65a02a53b2d0c63b70
```

APK dan AAB memakai kunci yang sama (sidik jari AAB identik). Ini menutup
risiko #1 yang tercatat di minggu 13 (artefak debug-signed).

---

## 4. Telemetry: desain dan batas data

### 4.1 Kenapa ada antarmuka, bukan panggilan langsung

`lib/core/telemetry.dart` mendefinisikan `Telemetry` (kontrak),
`FirebaseTelemetry` (implementasi), `NoopTelemetry` (default), dan
`telemetryProvider` (Riverpod). Tiga alasan:

1. **Bisa diuji tanpa perangkat.** `flutter test` tidak punya Firebase native.
2. **Aplikasi tetap jalan tanpa konfigurasi.** `main.dart` memakai
   `NoopTelemetry` bila `Firebase.initializeApp()` gagal — catatan offline
   tidak boleh bergantung pada analitik.
3. **Batas data di satu tempat.** Nama event dan parameter adalah konstanta di
   berkas itu, jadi field baru harus melewatinya.

### 4.2 Satu event, satu parameter

| Nama event | Kapan | Parameter | Arti | Tidak dikirim |
|---|---|---|---|---|
| `note_saved` | Setelah catatan **benar-benar tersimpan** | `screen_name` = `notes` | "Pengguna menyimpan catatan dari layar daftar catatan" | judul, isi, panjang teks, id catatan, waktu, identitas |

Dipilih karena ada di alur utama, pasti terjadi, dan bermakna tanpa data
pribadi. Dikirim **setelah** simpan berhasil, bukan saat tombol ditekan —
supaya angka dashboard berarti "tersimpan", bukan "mencoba menyimpan".

### 4.3 Bukti batas data (dua arah)

```
$ flutter test test/telemetry/telemetry_test.dart
00:03 +7: All tests passed!
```

Tujuh test mencakup: event tepat satu, parameter tepat `{screen_name: notes}`,
**judul/isi tidak ikut** (assertion negatif dengan nilai `RahasiaPasienA` /
`NomorKontak081234567890`), simpan gagal → nol event, `NoopTelemetry` aman,
provider default Noop, dan `FirebaseTelemetry` tidak melempar walau SDK absen.

Test ini punya gigi. Saya sengaja membocorkan judul ke parameter:

```
judul bocor: {screen_name: notes, note_title: RahasiaPasienA}
```

Merah, lalu dikembalikan, lalu hijau. Log:
[`docs/evidence/red-before-telemetry.txt`](docs/evidence/red-before-telemetry.txt).

### 4.4 Yang belum terbukti

Tidak ada dashboard di dokumen ini, dan tidak akan ada sampai Firebase
terkonfigurasi. Yang bisa dibuktikan hari ini hanya **sisi klien**: payload
benar dan tidak membocorkan data. Sisi penerimaan (event/crash muncul di
dashboard dengan versi `1.2.0 (14)`) **belum** terverifikasi.

---

## 5. Distribusi — apa yang terjadi dan apa yang tidak

| Hal | Status |
|---|---|
| AAB terbangun & bertanda tangan beta | **Ya** |
| APK dipasang di emulator Pixel_7 | **Ya**, hash identik byte demi byte |
| Alur utama dijalankan & diambil tangkapan layar | **Ya**, 8 skenario |
| Unggahan ke Firebase App Distribution | **Tidak** |
| Undangan tester | **Tidak** |

**Tiga penghalang, semuanya di luar kendali saya:**

1. `google-services.json` untuk `com.example.week5_offline_notes` belum ada.
2. Tidak ada sesi `firebase login` di mesin ini.
3. `firebase` CLI **tidak bisa berjalan**: `ERR_REQUIRE_ESM` karena butuh
   Node ≥ 20, mesin ini Node 18.8.0 (dicoba `firebase-tools` 15 dan 13,
   keduanya gagal). Bukti: [`docs/evidence/toolchain.txt`](docs/evidence/toolchain.txt).

**Demonstrasi alternatif (yang benar-benar dilakukan):** memasang APK yang
byte-identik ke emulator dan membuktikannya dengan menarik kembali APK dari
perangkat:

```
adb pull /data/app/.../base.apk  → 55.415.210 byte
sha256 (dari perangkat) = 8369B7F33F21D073FD5460CE69478E27FDDD8ECE71AD8FF82576DAAB3C48C486
sha256 (lokal)          = 8369B7F33F21D073FD5460CE69478E27FDDD8ECE71AD8FF82576DAAB3C48C486
```

Itu membuktikan **artefak mana** yang diuji, tetapi tetap **bukan**
distribusi: tidak ada tester, tidak ada riwayat unggahan.

---

## 6. Keputusan: TAHAN

**Jangan perluas distribusi sekarang.** Tiga alasan, berurutan bobot:

1. **Tidak ada telemetry yang bisa diamati.** Mengirim build ke orang lain
   tanpa Crashlytics berarti kalau mereka mengalami crash, saya tidak akan
   tahu. Rilis beta tanpa kemampuan mendengar keluhan tester adalah latihan
   tanpa umpan balik.
2. **Artefak belum terkait commit.** AAB dibangun dari working tree di atas
   `e3628d3`; belum ada commit yang bisa ditunjuk sebagai "ini yang dirilis".
3. **Jalur distribusi belum pernah dicoba sekali pun.** Jalur yang belum
   pernah berhasil bukan jalur yang layak dipercaya.

Yang **boleh** lanjut: uji internal di emulator (sudah), dan penambahan tester
**setelah** tiga syarat ini terpenuhi: `note_saved` terlihat di dashboard
dengan versi `1.2.0 (14)`, satu error non-fatal terlihat di Crashlytics, dan
AAB benar-benar terunggah serta terinstal oleh satu tester.

---

## 7. Risiko keamanan (ringkas)

Rincian lengkap + bukti: [`docs/security-review.md`](docs/security-review.md).

| # | Risiko | Status |
|---|---|---|
| R1 | Password keystore plaintext di `key.properties` | Diterima + dibatasi (di luar repo, ter-ignore) |
| R2 | Keystore format JKS (legacy) | Dicatat sebagai utang teknis |
| R3 | Artefak CI debug-signed bisa disalahartikan sebagai rilis | Tertutup oleh dokumentasi + nama job |
| R4 | Data pribadi bocor ke Analytics | **Tertutup** oleh desain + test negatif |
| R5 | Data pribadi bocor lewat pesan error | Sebagian; sisa risiko dicatat |
| R6 | `--dart-define` dianggap rahasia | Ditegaskan bukan rahasia; tidak dipakai untuk kredensial |
| R7 | `TELEMETRY_SELF_TEST` aktif di build distribusi | Default mati + dibuktikan dari log |
| R8 | `google-services.json` dianggap secret | Klarifikasi: identifier klien, bukan secret |
| R9 | Uji hanya di emulator | Dicatat sebagai batasan, bukan klaim |
| R-Play | `com.example.*` ditolak Play Store | Jalur Play tertutup; App Distribution dipilih |
| R-Build | Plugin Gradle Crashlytics baru akan **diterapkan** saat `google-services.json` ada; perilakunya (termasuk kemungkinan menuntut kredensial unggah simbol) **belum diuji** | Risiko terbuka — akan diuji di langkah berikutnya #2, bukan diasumsikan aman |

---

## 8. Temuan selama pengerjaan

| # | Temuan | Bukti | Tindakan |
|---|---|---|---|
| T1 | Screenshot halaman Pengaturan **tidak deterministik** — hash berubah tiap run karena `markOpenedNow()` mengisi jam sungguhan | [`screenshot-determinism.txt`](docs/evidence/screenshot-determinism.txt) | Diperbaiki: `_FrozenClockPrefsRepository`; dua run → **0** berkas berubah |
| T2 | Firebase tidak terkonfigurasi → telemetry mati total, aplikasi tetap normal | [`telemetry-unavailable.txt`](docs/evidence/telemetry-unavailable.txt) | Perilaku dipertahankan (disengaja), status ditulis apa adanya |
| T3 | `firebase` CLI tidak jalan di Node 18.8 (`ERR_REQUIRE_ESM`) | [`toolchain.txt`](docs/evidence/toolchain.txt) | Jalur CLI dinyatakan tertutup; alternatif: unggah lewat Console |
| T4 | Ukuran APK naik 52,8 MB → 55,4 MB (+2,6 MB) karena SDK Firebase | `release-candidate.txt` vs minggu 13 | Dicatat sebagai biaya; tidak diklaim "lebih ringan" |
| T5 | Coverage turun 74,29% → 73,53% | `local-gate.txt` + `coverage/lcov.info` | **Dilaporkan apa adanya**, bukan dibulatkan ke atas |
| T6 | Validator workflow sebelumnya hardcode prefiks minggu 13 | `tool/validate_workflows.py` | Digeneralisasi + 2 kontrol negatif baru |

T1 adalah jenis bug yang tidak membuat apa pun merah, tetapi membuat bukti
visual tidak bisa dipakai membandingkan dua build. Itu sebabnya saya
membandingkan hash dua run, bukan hanya "test lulus".

---

## 9. Refleksi

**1. Bukti apa yang diperlukan sebelum memperluas distribusi beta?**

Empat hal, dan **ketiganya harus ada, bukan sebagian**:

- **Artefak yang bisa ditunjuk.** Satu commit, satu versi, satu AAB, satu hash.
  Tanpa itu, "tester melaporkan bug" tidak bisa dijawab dengan "di build mana?".
- **Sinyal yang benar-benar terbaca.** Satu event `note_saved` muncul di
  dashboard dengan versi `1.2.0 (14)`, dan satu error non-fatal buatan
  diterima Crashlytics. Kalau saya tidak bisa melihat keduanya, saya buta.
- **Bukti instalasi pada orang lain.** Bukan hanya "berhasil di emulator saya".
  Minimal satu tester menginstal dan menjalankan alur utama.
- **Definisi berhenti.** Sebelum memperluas, harus jelas: sinyal apa yang
  membuat saya menarik rilis? Untuk aplikasi ini: crash pada alur simpan
  catatan, atau kehilangan data lokal.

Minggu ini saya punya nomor 1 (sebagian, karena belum commit) dan bukti
instalasi di emulator, tetapi **tidak** punya nomor 2 dan 3. Karena itu
keputusannya tahan.

**2. Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?**

Dengan membuat syaratnya **sebelum** melihat hasilnya, supaya keputusan tidak
dipengaruhi keinginan agar minggu ini "selesai". Syarat yang saya tulis di
[`release-report.md` §6.3](docs/release-report.md): dashboard Analytics,
dashboard Crashlytics, dan unggahan App Distribution. Ketiganya belum
terpenuhi → **tahan**.

Yang membuat keputusan ini terasa tidak nyaman: semua angka yang **bisa** saya
ukur hijau (131 test, 0 isu, AAB terbangun, aplikasi jalan di emulator). Mudah
saja menyimpulkan "berhasil". Tetapi hijau di tempat yang bisa saya ukur tidak
menggantikan bukti di tempat yang tidak bisa saya ukur. Data agregat juga
hanya sinyal: kalau nanti crash-free 99%, itu belum memberi tahu **penyebab**
crash yang tersisa 1% — tetap harus direproduksi dan dicocokkan dengan stack
trace.

**3. Data apa yang tidak perlu dikirim ke layanan monitoring?**

Semua yang bisa mengidentifikasi orang atau isi pikirannya:

- **Isi dan judul catatan.** Ini data pribadi paling sensitif di aplikasi ini.
  Tidak ada alasan analitik yang membenarkan pengirimannya.
- **Panjang teks atau jumlah catatan.** Terlihat tidak berbahaya, tetapi cukup
  untuk menyimpulkan pola (mis. catatan panjang setiap malam).
- **Email, nama, ID pengguna.** Aplikasi ini tidak pernah mengumpulkannya, dan
  tidak boleh mulai mengumpulkannya lewat jalur telemetry.
- **API key Gemini.** Rahasia; disimpan di secure storage perangkat.
- **Token/kredensial apa pun.** Tidak ada di jalur telemetry, dan tidak boleh
  masuk log.

Yang **perlu** dikirim hanya dua: nama event (untuk tahu fitur dipakai) dan
stack trace error (untuk memperbaiki bug). Itu sebabnya payload `note_saved`
hanya berisi `screen_name`, dan ada test yang gagal kalau judul catatan ikut
terkirim.

---

## 10. Langkah berikutnya

| # | Langkah | Pemilik |
|---|---|---|
| 1 | Daftarkan app Android `com.example.week5_offline_notes` di proyek `campusnotify-26c41`, unduh `google-services.json` | Pemilik repo |
| 2 | Taruh di `android/app/`, build ulang AAB, verifikasi versi & tanda tangan | Saya |
| 3 | Commit + push, pastikan workflow `Beta Release` hijau | Pemilik repo |
| 4 | Unggah AAB ke App Distribution (lewat Console; CLI butuh Node ≥ 20) + undang tester | Pemilik repo |
| 5 | Verifikasi dashboard, lalu perbarui `release-report.md` dan ubah keputusan §6 | Saya / pemilik repo |

---

## 11. Struktur dokumentasi

| Berkas | Isi |
|---|---|
| [`docs/release-report.md`](docs/release-report.md) | Deliverable #4: bukti distribusi, hasil uji, temuan, dampak, keputusan, langkah berikutnya |
| [`docs/ai-log.md`](docs/ai-log.md) | Deliverable #5: 19 saran, 6 kesalahan, contoh log disamarkan, cara verifikasi |
| [`docs/security-review.md`](docs/security-review.md) | 9 risiko + 1 risiko platform, dengan bukti |
| [`docs/screenshots-manifest.txt`](docs/screenshots-manifest.txt) | 26 PNG: dimensi + ukuran + SHA-256 dari berkas |
| [`docs/evidence/baseline.txt`](docs/evidence/baseline.txt) | Salinan minggu 13 → 14: 206 berkas, 0 beda hash |
| [`docs/evidence/local-gate.txt`](docs/evidence/local-gate.txt) | Gate apa adanya (format/analyze/test/coverage) |
| [`docs/evidence/release-candidate.txt`](docs/evidence/release-candidate.txt) | AAB + APK: ukuran, hash, versi, tanda tangan |
| [`docs/evidence/device-test.txt`](docs/evidence/device-test.txt) | Uji emulator: properti perangkat, hash yang terpasang, 8 skenario |
| [`docs/evidence/telemetry-unavailable.txt`](docs/evidence/telemetry-unavailable.txt) | Bukti aplikasi tetap jalan tanpa Firebase |
| [`docs/evidence/red-before-telemetry.txt`](docs/evidence/red-before-telemetry.txt) | Kontrol negatif: test batas data benar-benar bisa gagal |
| [`docs/evidence/screenshot-determinism.txt`](docs/evidence/screenshot-determinism.txt) | Sebelum/sesudah perbaikan jam beku |
| [`docs/evidence/workflow-lint.txt`](docs/evidence/workflow-lint.txt) | Validator 3 workflow + 2 kontrol negatif |
| [`docs/evidence/audit-pii.txt`](docs/evidence/audit-pii.txt) | Audit jalur telemetry: 1 event, 1 parameter, 0 data pribadi (dengan kontrol positif) |
| [`docs/evidence/toolchain.txt`](docs/evidence/toolchain.txt) | Flutter/JDK/Node/Firebase CLI: apa yang tersedia dan apa yang tidak |
