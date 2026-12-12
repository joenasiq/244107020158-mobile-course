# Minggu 13 — CI/CD dan Otomatisasi

Pipeline GitHub Actions untuk project `week5_offline_notes` (basis Minggu 12):
format, analisis, test, lalu build APK/AAB yang bisa diunduh sebagai artefak.
Setiap klaim di dokumen ini punya bukti yang bisa dijalankan ulang mesin.

- **Project**: [`week5_offline_notes/`](week5_offline_notes/) — catatan offline-first + asisten AI
- **Basis**: salinan `12-week-12-testing-quality-assurance/week5_offline_notes` (124 test hijau)
- **Versi**: `1.1.0+13` (versionName `1.1.0`, versionCode `13`)
- **Workflow**: `.github/workflows/flutter-ci.yml` (baru) + `.github/workflows/ci.yml` (diperbaiki)
- **Toolchain dipin**: Flutter `3.47.4`, JDK `17`
- **Status CI**: hijau pada commit `b953ee5` — [Flutter CI](https://github.com/joenasiq/244107020158-mobile-course/actions/runs/48956087163) (409 s) dan [ci matriks](https://github.com/joenasiq/244107020158-mobile-course/actions/runs/48956087184) (112 s)

## Materi yang dipelajari (ringkas)

| Topik | Inti |
|---|---|
| CI vs CD | CI = cek otomatis saat push/PR; CD = otomatiskan penyiapan/pengiriman rilis |
| Alur pipeline | commit → checkout → setup Flutter → format/analyze/test → build → artefak |
| Event & permission | `pull_request` + `push` ke branch utama; `permissions: contents: read`; PR dari fork tidak dapat Secrets |
| Struktur workflow | `on`, `permissions`, `concurrency` (+ `cancel-in-progress`), `workflow_dispatch`, `defaults.run.working-directory` |
| Build & artefak | `flutter build apk --release` + `appbundle --release` → `actions/upload-artifact@v4` |
| Versioning | `1.1.0+13` = SemVer + build number; tag `v1.1.0` untuk commit yang lolos |
| Keamanan | secret hanya lewat GitHub Secrets; `--dart-define` **bukan** secret; keystore produksi tidak boleh di workflow PR |

Tujuan pembelajaran codelab: menjelaskan alur commit→artefak, membuat workflow
format/analisis/test/build Android, menyimpan APK/AAB sebagai artefak yang bisa
ditinjau, serta memakai versioning dan memahami batasan penyimpanan secret.

## Temuan pertama: CI repository ini **tidak pernah berjalan**

Sebelum menulis workflow baru, saya memeriksa apakah pipeline yang sudah ada
benar-benar aktif. Jawabannya tidak.

```
$ GET https://api.github.com/repos/joenasiq/244107020158-mobile-course/actions/runs?per_page=5
total_count = 0
```

Penyebabnya bug trigger, bukan bug kode:

```yaml
# .github/workflows/ci.yml pada commit 5227c41
on:
  pull_request:
  push:
    branches: [develop]     # ← branch utama repository adalah `main`
```

```
$ git branch -vv
* main 5227c41 [origin/main] commit week 12 assignment
```

Jadi workflow hanya mendengarkan `develop` yang tidak pernah menerima push,
sementara semua commit masuk ke `main`. `pull_request` juga tidak menolong
karena praktikum ini commit langsung ke `main`.

**Perbaikan:** `branches: [main, develop]` + `workflow_dispatch`, plus
`permissions: contents: read`, `concurrency`, pin Flutter, dan
`analyze --fatal-infos`. Bukti mentah: [`docs/evidence/ci-before.txt`](docs/evidence/ci-before.txt).

Temuan ini yang membuat minggu 13 punya isi nyata: bukan sekadar menyalin
template codelab, tetapi memperbaiki pipeline yang mati.

## Deliverables vs bukti

| # | Deliverable codelab | Yang dikerjakan | Bukti |
|---|---|---|---|
| 1 | Workflow format, analisis, test | Job `verify` di `flutter-ci.yml`; matriks 3 project di `ci.yml` | [`docs/evidence/workflow-lint.txt`](docs/evidence/workflow-lint.txt) |
| 2 | Build APK **dan** AAB, simpan sebagai artefak | Job `build-android` + `upload-artifact@v4` (`if-no-files-found: error`, retensi 7 hari) | [`docs/evidence/local-build.txt`](docs/evidence/local-build.txt) |
| 3 | Jalankan via PR/push + sertakan bukti & commit | Dijalankan lewat push ke `main` pada commit `b953ee5`; kedua workflow `success`, 2 artefak terbentuk | [run 48956087163](https://github.com/joenasiq/244107020158-mobile-course/actions/runs/48956087163) + [`ci-run.md`](docs/evidence/ci-run.md) + [`ci-runs.json`](docs/evidence/ci-runs.json) |
| 4 | Dokumentasikan versi, pemeriksaan, risiko keamanan | Tabel versi + `docs/pipeline.md` + `docs/security-review.md` | dokumen ini §Versi & §Risiko |
| 5 | Jalankan perintah yang sama di lokal sebelum push | Seluruh urutan CI dijalankan lokal, termasuk build release | `local-gate.txt`, `local-build.txt` |
| 6 | Jangan hapus pemeriksaan agar hijau | Tidak ada step dihapus/dilonggarkan; `--fatal-infos` justru ditambahkan | diff workflow |

## Pemeriksaan yang dijalankan pipeline

| Step | Perintah | Alasan |
|---|---|---|
| Dependensi | `flutter pub get` | `pubspec.lock` di-commit → versi tidak bergeser |
| Style | `dart format --output=none --set-exit-if-changed .` | Paling murah, paling sering gagal → dijalankan pertama |
| Statis | `flutter analyze --fatal-infos` | Info ikut memerahkan job, bukan hanya warning/error |
| Perilaku | `flutter test --coverage` | 124 test; `lcov.info` diunggah sebagai artefak |
| Build APK | `flutter build apk --release` | Untuk instalasi & uji internal |
| Build AAB | `flutter build appbundle --release` | Format distribusi Play |
| Verifikasi artefak | `test -s <apk>` dan `test -s <aab>` + `sha256sum` | `if-no-files-found` hanya gagal bila **tidak ada** berkas; satu berkas hilang bisa lolos |

## Gate lokal (apa adanya)

Dijalankan dengan urutan yang sama seperti CI, di folder project minggu 13:

```
$ flutter pub get
Resolving dependencies...
Got dependencies!

$ dart format --output=none --set-exit-if-changed .
Formatted 59 files (0 changed) in 0.25 seconds.

$ flutter analyze --fatal-infos
Analyzing week5_offline_notes...
No issues found! (ran in 7.1s)

$ flutter test --coverage
00:24 +124: All tests passed!

$ dart run tool/coverage_summary.dart
Coverage total: 815/1097 (74.29%) dari 35 file.
```

Coverage diukur ulang di Week 13 (bukan disalin dari laporan Week 12):
angka identik karena kode dan test-nya identik. Laporan lengkap:
[`docs/coverage.md`](docs/coverage.md); data mentah per file:
[`docs/metrics/coverage.json`](docs/metrics/coverage.json).

Build release:

```
$ flutter build apk --release
Running Gradle task 'assembleRelease'...                          521.9s
√ Built build\app\outputs\flutter-apk\app-release.apk (51.7MB)

$ flutter build appbundle --release
Running Gradle task 'bundleRelease'...                             85.4s
√ Built build\app\outputs\bundle\release\app-release.aab (50.5MB)
```

Validasi struktur workflow (tanpa jaringan):

```
$ python tool/validate_workflows.py
  catatan: ci.yml: OK (1 job)
  catatan: flutter-ci.yml: OK (2 job)

2 workflow valid secara struktur.
```

Validator ini diuji dengan kontrol negatif: workflow rusak yang disisipkan
(tanpa `permissions`, `needs` ke job tak ada, `uses` tanpa versi, `path`
artefak tanpa prefiks) menghasilkan **4 pelanggaran dan exit code 1** — jadi
"OK" di atas bukan karena validator selalu meloloskan.

Matriks `ci.yml` (minggu 7/11/12) juga dijalankan lokal dengan perintah yang
sama seperti CI, supaya run **pertama** tidak merah karena project lama:

```
07-... : analyze 0 isu · format 34 file (0 changed) · 30 test lulus
11-... : analyze 0 isu · format 53 file (0 changed) · 101 test lulus
12-... : analyze 0 isu · format 59 file (0 changed) · 124 test lulus
```

Bukti: [`docs/evidence/ci-matrix-preflight.txt`](docs/evidence/ci-matrix-preflight.txt).

## Bukti run remote (sudah terjadi)

Commit `b953ee5` ("commit week 13 assignment") di-`push` ke `main` dan
memicu **dua** workflow. Keduanya selesai dengan conclusion `success`.
Angka di bawah ditarik mesin dari GitHub REST API oleh
[`tool/fetch_ci_evidence.py`](../tool/fetch_ci_evidence.py); data mentah
tersimpan di [`docs/evidence/ci-runs.json`](docs/evidence/ci-runs.json).

| Workflow | Commit | Event | Conclusion | Durasi | URL |
|---|---|---|---|---:|---|
| `ci` (matriks 07/11/12) | `b953ee5` | push | **success** | 112 s | [run 48956087184](https://github.com/joenasiq/244107020158-mobile-course/actions/runs/48956087184) |
| `Flutter CI` (minggu 13) | `b953ee5` | push | **success** | 409 s | [run 48956087163](https://github.com/joenasiq/244107020158-mobile-course/actions/runs/48956087163) |

Job pada `Flutter CI` — semuanya `success`:

| Job | Durasi | Isi step yang berjalan |
|---|---:|---|
| `Format, analyze, test` | 107 s | `flutter --version`, `pub get`, `dart format`, `analyze --fatal-infos`, `test --coverage`, `upload-artifact` |
| `Build APK & AAB` | 296 s | `setup-java 17`, `build apk --release`, `build appbundle --release`, catat versi+hash, cek berkas, `upload-artifact` |

Job matriks `ci`: `07-...` 89 s, `11-...` 100 s, `12-...` 108 s — ketiganya
`success`, menjalankan `format` + `analyze --fatal-infos` + `test`.

Artefak yang benar-benar terbentuk (dari API):

| Nama | Ukuran | SHA-256 (digest ZIP artefak) | Kedaluwarsa |
|---|---:|---|---|
| `android-builds` | 77.745.356 B | `sha256:dd7ed1e3…63aaa4` | 2026-12-19 |
| `coverage-lcov` | 3.304 B | `sha256:0420f53b…ed217f9` | 2026-12-19 |

Dua hal yang **terbukti** oleh run ini dan sebelumnya hanya dugaan:

1. Jebakan path artefak (§4.2 `docs/pipeline.md`) nyata dan sudah benar —
   `upload-artifact` di job build **berhasil**, artinya prefiks
   `13-week-13-ci-cd-automation/week5_offline_notes/` memang diperlukan dan
   sudah dipakai.
2. `build-android` berjalan **setelah** `verify` hijau (`needs`), bukan paralel:
   job build mulai 09:10:58, yaitu 2 detik setelah `verify` selesai 09:10:56.

Yang **tidak** bisa saya buktikan dari sini: isi log step dan hash APK/AAB
individual, karena unduhan log job dan unduhan artefak lewat API mewajibkan
autentikasi (`403` dan `401` tanpa token). Hash APK/AAB tercetak di log step
**Catat versi dan hash artefak** dan bisa dibaca pemilik repo di tab Actions.

## Versi

| Sebelum | Sesudah | Alasan |
|---|---|---|
| `1.0.0+1` | `1.1.0+13` | Minor: penambahan pipeline CI/CD + dokumentasi mutu, tanpa perubahan yang merusak kompatibilitas. Build number 13 = minggu praktikum, dan wajib naik setiap unggahan baru. |

Diverifikasi dari artefak yang benar-benar dibangun, bukan dari `pubspec.yaml`:

```
$ aapt2 dump badging app-release.apk | head -1
package: name='com.example.week5_offline_notes' versionCode='13' versionName='1.1.0' ...
```

Tag `v1.1.0` direncanakan pada commit yang lolos CI. Pembuatan tag adalah
wewenang pemilik repo (sama seperti commit/push).

## Artefak

Build **lokal** (mesin pengembang):

| Berkas | Ukuran | SHA-256 |
|---|---:|---|
| `app-release.apk` | 54.166.185 B | `C16FBDBCC43E0C51AB4517A84343DB2F08E0047531B02C572F35B4A53642566C` |
| `app-release.aab` | 52.998.935 B | `AFD8D8769C39EA88C9B27D70B024EA19D494C04FFCB1DFC0B661F64C71D42120` |

Build **CI** (dari API, run 48956087163):

| Artefak | Ukuran | SHA-256 (digest ZIP) |
|---|---:|---|
| `android-builds` (berisi APK + AAB) | 77.745.356 B | `sha256:dd7ed1e306dcb7b99cd0058df53c202565274a7a9fbab65bb9a0e307af63aaa4` |
| `coverage-lcov` (`lcov.info`) | 3.304 B | `sha256:0420f53bd52b72361cceaf66d8fb9ad95a94ef685bcf6554adaf92587ed217f9` |

Dua hash di atas **tidak sebanding**: yang lokal adalah hash berkas APK/AAB
mentah, sedangkan yang CI adalah hash ZIP artefak yang dibuat GitHub. Build
Android juga tidak bit-reproducible, jadi hash berkasnya memang akan berbeda.
Yang sebanding dan sudah diperiksa: versi (`1.1.0+13`), keberadaan kedua
berkas (`test -s` lulus), dan hasil test. Hash APK/AAB versi CI tercetak di
log step **Catat versi dan hash artefak** (tidak dapat saya unduh tanpa token;
lihat §Batas pengambilan bukti di [`docs/evidence/ci-run.md`](docs/evidence/ci-run.md)).

## Risiko keamanan (ringkas)

Rincian + bukti di [`docs/security-review.md`](docs/security-review.md).

| # | Risiko | Status |
|---|---|---|
| 1 | APK/AAB ditandatangani **debug keystore** (`CN=Android Debug`) → tidak bisa dipakai Play Store | **Terbuka** — butuh upload keystore via Secrets pada workflow tag |
| 2 | Action dipin ke tag (`@v4`), bukan commit SHA | Terbuka (rendah) |
| 3 | Artefak dapat diunduh publik 7 hari | Terbuka (rendah), retensi dibatasi |
| 4 | Dependency tidak diaudit otomatis (belum ada Dependabot) | Terbuka (sedang) |
| 5 | Token default terlalu luas | **Dimitigasi**: `contents: read` |
| 6 | `pull_request_target` membocorkan secret ke fork | **Dihindari**: tidak dipakai |
| 7 | `--dart-define` dianggap secret | **Dokumentasi**: tidak dipakai untuk kredensial |

## Temuan yang belum terselesaikan

1. **Log job dan unduhan artefak tidak bisa ditarik tanpa token.** Run remote
   sudah ada dan hijau (commit `b953ee5`), tetapi `GET .../actions/jobs/{id}/logs`
   mengembalikan `403` dan `.../artifacts/{id}/zip` mengembalikan `401` tanpa
   autentikasi. Karena itu hash APK/AAB versi CI tidak saya kutip — hanya
   `digest` ZIP artefak dari API. Pemilik repo bisa membacanya di log step
   **Catat versi dan hash artefak**, atau menjalankan skrip dengan
   `GITHUB_TOKEN` untuk melengkapinya.
2. **Signing release masih debug.** Lihat risiko #1. Ini penghalang nyata
   untuk rilis Play, bukan detail kosmetik.
3. **Flaky test sekali teramati.** Pada satu run `flutter test` di Week 12,
   dua probe `rebuild_probe_test.dart` berakhir "did not complete"; tiga run
   berikutnya (isolasi 3×, penuh 2×, lalu di Week 13) hijau. Penyebab belum
   ditemukan. Risiko: CI merah acak. Mitigasi sementara: `fail-fast: false` di
   matriks dan log run tersimpan; penyelidikan lanjutan perlu
   `--concurrency=1` atau timeout lebih longgar pada test tersebut.
4. **Tidak ada cache Gradle eksplisit.** `flutter-action` meng-cache SDK
   Flutter, tetapi build Android pertama masih ±9 menit (521,9 s di lokal).
   `actions/cache` untuk `~/.gradle` bisa memangkasnya; belum diukur.
5. **Matriks `ci.yml` tidak menguji build.** Tiga project lama hanya diuji,
   tidak dibangun. Disengaja (hemat waktu), tetapi berarti kerusakan khusus
   Android pada project lama tidak tertangkap CI.

## Struktur

```
13-week-13-ci-cd-automation/
├── README.md                        # dokumen ini
├── docs/
│   ├── pipeline.md                  # alur, keputusan, jebakan path artefak
│   ├── security-review.md           # 8 risiko + bukti + yang belum ditangani
│   ├── ai-log.md                    # prompt, saran AI, terima/tolak, kesalahan
│   ├── coverage.md                  # 74,29% diukur ulang di Week 13
│   ├── screenshots-manifest.txt     # hash + dimensi + ukuran 18 PNG
│   ├── evidence/
│   │   ├── ci-before.txt            # bukti CI tidak pernah jalan (API + trigger)
│   │   ├── ci-matrix-preflight.txt  # week 7/11/12: format + analyze + test
│   │   ├── ci-run.md                # dihasilkan tool/fetch_ci_evidence.py
│   │   ├── ci-runs.json             # dump mentah API (run, job, step, artefak)
│   │   ├── local-gate.txt           # format + analyze --fatal-infos + test
│   │   ├── local-build.txt          # build APK/AAB + hash + versi
│   │   └── workflow-lint.txt        # validator struktur workflow
│   └── metrics/                     # metrik minggu 11 (dibutuhkan test grafik)
├── screenshots/                     # 18 PNG hasil test (bukan klaim visual)
└── week5_offline_notes/
    └── ...                          # salinan project minggu 12, versi 1.1.0+13
```

File workflow berada di root repository (GitHub hanya membaca
`.github/workflows/`):

```
.github/workflows/ci.yml            # matriks 07/11/12 — trigger diperbaiki
.github/workflows/flutter-ci.yml    # minggu 13: verify + build + artefak
tool/validate_workflows.py          # validator struktur, tanpa jaringan
tool/fetch_ci_evidence.py           # tarik bukti run dari GitHub API
```

## Cara mereproduksi

```powershell
# 1. Validasi workflow (tanpa jaringan, tanpa Flutter)
python tool/validate_workflows.py

# 2. Gerbang yang sama dengan CI
cd 13-week-13-ci-cd-automation/week5_offline_notes
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage

# 3. Build artefak
flutter build apk --release
flutter build appbundle --release

# 4. Cek versi & tanda tangan artefak
aapt2 dump badging build/app/outputs/flutter-apk/app-release.apk | Select-Object -First 1
apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk

# 5. Setelah push: tarik bukti run dari GitHub
cd ../..
python tool/fetch_ci_evidence.py
```

Catatan: `build/` dan `coverage/` adalah artefak build (gitignored) dan
dihapus setelah pengukuran. Kalau `dart format .` gagal dengan
`PathNotFoundException`, hapus `build/` lebih dulu — penyebabnya transform
Android, bukan kode Dart.

## Refleksi

**1. Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?**

Jawaban untuk minggu ini punya dua lapis. **Sebelum perbaikan**, jawabannya
"tidak ada" — workflow tidak pernah berjalan sama sekali (`total_count: 0`),
dan itu sendiri masalah terbesar yang ditemukan. **Setelah perbaikan**, push
`b953ee5` membuktikan pipeline benar-benar jalan: tiga project lama diuji
(30 + 101 + 124 test), project minggu 13 diformat, dianalisis
(`--fatal-infos`), diuji (124 test), lalu dibangun jadi APK + AAB. Jadi yang
kini tertangkap otomatis adalah: file yang belum diformat, info/warning
analyzer, regresi test perilaku, dan build Android yang rusak — empat jenis
kesalahan yang paling membosankan untuk diperiksa manual dan paling mahal
kalau lolos ke `main`.

Yang perlu ditegaskan: hijau pada run pertama berarti **tidak ada** masalah
yang ditemukan, bukan bahwa pipeline menemukan sesuatu. Nilai CI di sini
adalah untuk commit-commit berikutnya, dan itu belum bisa dibuktikan hari ini.

**2. Informasi apa yang Anda butuhkan untuk menyelidiki build yang gagal?**

Empat hal, dan pipeline sudah menyediakannya: (a) **commit SHA** yang memicu
run, (b) **step mana** yang merah beserta log-nya, (c) **versi toolchain**
(`flutter --version` dicetak sebagai step, Flutter dipin 3.47.4), dan
(d) **artefak/log yang bisa diunduh** untuk direproduksi lokal. Tanpa (c),
kegagalan "kemarin hijau, hari ini merah" tanpa perubahan kode tidak bisa
dijelaskan. Tanpa (d), investigasi berhenti di tebakan.

**3. Bagian mana yang masih perlu persetujuan atau pemeriksaan manual sebelum rilis?**

Tiga lapis. **Pertama**, signing: artefak saat ini bertanda tangan debug
(`CN=Android Debug`) — rilis Play butuh upload keystore yang disimpan sebagai
Secret, dan itu keputusan pemilik akun. **Kedua**, keputusan produk: naikkan
versi & buat tag `v1.1.0` hanya pada commit yang sudah lolos CI; tag pada commit
yang belum diuji membuat riwayat rilis menyesatkan. **Ketiga**, verifikasi
perangkat: CI membuktikan APK terbangun, bukan bahwa aplikasi berjalan benar di
HP nyata — uji instalasi, izin, dan alur utama tetap manual. CI memindahkan
pekerjaan, bukan menghapus tanggung jawab.

## Batasan

1. **Log job & unduhan artefak butuh token.** Run remote sudah terjadi dan
   hijau, tetapi isi log dan berkas artefak tidak dapat saya unduh tanpa
   autentikasi. Yang saya kutip hanya metadata API (status, durasi, ukuran,
   digest).
2. **Build tidak bit-reproducible.** Hash artefak lokal ≠ hash artefak CI.
   Yang sebanding: versi, ukuran dalam orde sama, dan hasil test.
3. **Build memakai debug keystore.** Artefak untuk uji internal, bukan rilis.
4. **Emulator/perangkat tidak dipakai di CI.** `integration_test` butuh
   perangkat; ia tetap dijalankan manual (bukti minggu 12), tidak di pipeline.
5. **18 PNG di `screenshots/` bukan klaim verifikasi visual.** 16 dihasilkan
   `test/screenshot_test.dart` dan 2 grafik oleh
   `test/performance/profile_chart_test.dart`; yang dibuktikan mesin adalah
   file ter-render (dimensi + ukuran + SHA-256 di
   [`docs/screenshots-manifest.txt`](docs/screenshots-manifest.txt)).
6. **Commit/push dilakukan pemilik repo, bukan asisten.** Commit `b953ee5`
   dibuat dan di-push oleh pemilik repository.

## Dokumen terkait

- [`docs/pipeline.md`](docs/pipeline.md) — alur job, keputusan, tiga jebakan path
- [`docs/security-review.md`](docs/security-review.md) — risiko keamanan + bukti
- [`docs/ai-log.md`](docs/ai-log.md) — prompt, saran AI, keputusan, kesalahan
- [`docs/screenshots-manifest.txt`](docs/screenshots-manifest.txt) — hash/dimensi/ukuran PNG
- [`docs/evidence/ci-before.txt`](docs/evidence/ci-before.txt) — bukti CI tidak pernah jalan
- [`docs/evidence/ci-matrix-preflight.txt`](docs/evidence/ci-matrix-preflight.txt) — pre-flight matriks week 7/11/12
- [`docs/evidence/ci-run.md`](docs/evidence/ci-run.md) — bukti run remote (dihasilkan mesin, run `b953ee5` hijau)
- [`docs/evidence/ci-runs.json`](docs/evidence/ci-runs.json) — dump mentah API: run, job, step, artefak
- [`docs/evidence/local-gate.txt`](docs/evidence/local-gate.txt) — gate lokal apa adanya
- [`docs/evidence/local-build.txt`](docs/evidence/local-build.txt) — build APK/AAB + hash
- [`docs/evidence/workflow-lint.txt`](docs/evidence/workflow-lint.txt) — validator workflow
