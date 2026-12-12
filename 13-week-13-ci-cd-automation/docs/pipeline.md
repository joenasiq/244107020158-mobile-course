# Pipeline CI/CD — Minggu 13

Dokumen ini menjelaskan **apa yang dijalankan** pipeline, **mengapa** urutannya
begitu, dan **di mana** jebakannya. Tujuannya agar pembaca bisa memeriksa
workflow tanpa harus mempercayai narasi README.

## 1. Dua workflow, satu pembagian tugas

| File | Lingkup | Isi | Menghasilkan artefak? |
|---|---|---|---|
| `.github/workflows/ci.yml` | Matriks lintas-project: minggu 7, 11, 12 | `pub get` → `dart format` → `analyze --fatal-infos` → `test` | Tidak |
| `.github/workflows/flutter-ci.yml` | Project minggu 13 | `verify` (format/analyze/test+coverage) lalu `build-android` (APK+AAB) | Ya: `coverage-lcov`, `android-builds` |

Kenapa dipisah: `ci.yml` lahir di minggu 8 sebagai "penolak PR kotor" untuk
tiga project lama. Menambahkan build Android ke matriks itu berarti tiga
build release untuk setiap push — lambat dan boros tanpa menambah informasi.
Project minggu 13 mendapat workflow penuh sendiri. Minggu 13 **sengaja tidak**
dimasukkan ke matriks `ci.yml` supaya tidak diuji dua kali.

## 2. Alur commit → artefak

```
commit / PR / workflow_dispatch
        │
        ▼
┌─────────────────────────────────────────────┐
│ job: verify                                 │
│ 1. checkout                                 │
│ 2. setup Flutter 3.47.4 (cache aktif)       │
│ 3. flutter pub get                          │
│ 4. dart format --set-exit-if-changed .      │
│ 5. flutter analyze --fatal-infos            │
│ 6. flutter test --coverage                  │
│ 7. upload-artifact: coverage-lcov           │
└───────────────────┬─────────────────────────┘
                    │ needs: verify (hijau)
                    ▼
┌─────────────────────────────────────────────┐
│ job: build-android                          │
│ 1. checkout + Flutter 3.47.4 + JDK 17       │
│ 2. flutter pub get                          │
│ 3. flutter build apk --release              │
│ 4. flutter build appbundle --release        │
│ 5. catat versi + sha256 ke log              │
│ 6. pastikan APK & AAB tidak kosong          │
│ 7. upload-artifact: android-builds (7 hari) │
└─────────────────────────────────────────────┘
```

## 3. Keputusan yang bisa dipertanyakan (dan alasannya)

### 3.1 Urutan: format → analyze → test

Codelab menaruh format sebelum analisis. Urutan ini juga yang paling hemat:
`dart format` selesai dalam waktu kurang dari satu detik, sedangkan
`flutter test` ±25 detik (angka persis tiap run ada di
`docs/evidence/local-gate.txt`).
Kegagalan style jadi terlihat lebih dulu, sebelum runner menghabiskan waktu
untuk kompilasi.

### 3.2 `--fatal-infos` pada analyze

Tanpa flag ini, `flutter analyze` keluar dengan kode 0 meskipun ada `info`.
Info yang menumpuk adalah utang teknis yang tidak pernah dilunasi karena
tidak pernah memerahkan CI. Semua project di repo ini sudah 0 isu, jadi
flag ini tidak memecah apa pun — ia hanya menjaga agar tetap begitu.

### 3.3 `flutter-version: '3.47.4'` bukan `channel: stable`

Codelab memakai `channel: stable`. Itu berarti build besok bisa berbeda dari
build hari ini hanya karena Flutter merilis versi baru — dan kegagalan yang
muncul bukan karena kode kita. Versi dipin ke versi yang dipakai di mesin
pengembang (dibuktikan `flutter --version` → 3.47.4). Ini **deviasi sadar**
dari codelab; kalau ingin kembali ke perilaku literal, hapus baris
`flutter-version`.

### 3.4 JDK 17 eksplisit

Gradle 9.x menolak JDK di bawah 17. Image `ubuntu-latest` saat ini sudah
memenuhi, tetapi `actions/setup-java` membuat job tidak bergantung pada
kebetulan isi image.

### 3.5 `concurrency` + `cancel-in-progress`

Push berturut-turut (mis. memperbaiki typo 3 kali) tanpa ini akan meninggalkan
3 run yang mengantre. Yang dibatalkan hanya run **ref yang sama**; PR berbeda
tetap berjalan paralel.

### 3.6 `permissions: contents: read`

Workflow ini hanya membaca kode dan mengunggah artefak (artefak tidak butuh
token tulis). Tanpa blok `permissions`, token mewarisi default repository
yang bisa lebih luas.

## 4. Tiga jebakan yang sudah ditangani

### 4.1 Test grafik butuh `../docs/metrics`

`test/performance/profile_chart_test.dart` membaca
`../docs/metrics/before-run1.json` dan `after-run1.json`, lalu
`expect(before, isNotNull)`. Folder itu **ikut di-commit** (bukan artefak
build) sehingga checkout CI sudah membawanya. Kalau suatu saat folder itu
dibersihkan, dua test akan merah dengan pesan yang jelas — bukan gagal
misterius.

### 4.2 `path` artefak relatif ke ROOT repo, bukan `working-directory`

`defaults.run.working-directory` hanya berlaku untuk step `run:`. Step
`uses: actions/upload-artifact@v4` membaca `path` relatif terhadap root
checkout. Karena itu path-nya:

```
13-week-13-ci-cd-automation/week5_offline_notes/build/app/outputs/flutter-apk/app-release.apk
13-week-13-ci-cd-automation/week5_offline_notes/build/app/outputs/bundle/release/app-release.aab
```

Tanpa prefiks folder minggu 13, `if-no-files-found: error` akan mematikan job
setelah build 10 menit — kegagalan yang mahal dan membingungkan.

Diperiksa lokal: kedua path ada dan berukuran > 50 MB (lihat
`docs/evidence/local-build.txt`).

### 4.3 `dart format .` menelusuri `build/`

Di mesin pengembang, `build/` hasil build Android berisi transform dengan
path yang rusak; `dart format .` pernah gagal `PathNotFoundException`. Di
runner hal ini tidak terjadi karena format dijalankan **sebelum** build. Di
lokal, urutannya harus sama: format dulu, build kemudian. `analysis_options.yaml`
juga sudah mengecualikan `build/**`.

## 5. Artefak

| Nama | Isi | Retensi | Kenapa |
|---|---|---|---|
| `coverage-lcov` | `coverage/lcov.info` (±11,9 KB) | 7 hari | Menelusuri angka 74,29% di dokumentasi ke run tertentu |
| `android-builds` | `app-release.apk` (51,7 MB) + `app-release.aab` (50,5 MB) | 7 hari | Bisa diunduh & dipasang untuk uji internal; AAB untuk alur Play |

Retensi 7 hari cukup untuk peninjauan tugas. Menyimpan lebih lama berarti
memakan kuota artefak repository (lihat risiko #5 di
[`security-review.md`](security-review.md)).

## 6. Cara memverifikasi tanpa menunggu GitHub

```powershell
# dari root repository
python tool/validate_workflows.py        # struktur workflow
```

Skrip ini memeriksa: `permissions` dideklarasikan dan `contents: read`,
`needs` menunjuk job yang ada, setiap step punya `uses` atau `run` (tidak
keduanya), `uses` punya versi `@`, dan `path` artefak diawali folder project
minggu 13. Kontrol negatif sudah diuji: workflow rusak yang disisipkan
menghasilkan 4 pelanggaran dan exit code 1.

Matriks `ci.yml` (minggu 7, 11, 12) juga dijalankan lokal dengan perintah yang
sama seperti CI — `analyze --fatal-infos`, `dart format --set-exit-if-changed`,
dan `flutter test` — agar run pertama tidak merah karena project lama. Hasil:
0 isu analyzer di ketiganya, 0 file perlu diformat, dan 30 + 101 + 124 test
lulus. Bukti mentah: `docs/evidence/ci-matrix-preflight.txt`.

Perintah yang dijalankan CI bisa direproduksi persis di lokal:

```powershell
cd 13-week-13-ci-cd-automation/week5_offline_notes
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage
flutter build apk --release
flutter build appbundle --release
```

## 7. Setelah push: mengambil bukti run

`docs/evidence/ci-run.md` **dihasilkan mesin**, bukan ditulis tangan:

```powershell
python tool/fetch_ci_evidence.py
```

Skrip membaca GitHub REST API dan menulis status run terakhir (commit, job,
step, artefak). Kalau belum ada run, berkas itu menyatakan "BELUM ADA RUN" —
bukan dikosongkan, dan bukan diklaim hijau. Bila API kena rate limit, set
`GITHUB_TOKEN` lebih dulu.

### 7.1 Usulan perintah commit (dijalankan pemilik repo)

Asisten tidak melakukan commit/push. Perintah berikut disiapkan agar yang
di-commit hanya berkas yang relevan:

```powershell
git add .github/workflows/ci.yml .github/workflows/flutter-ci.yml
git add tool/validate_workflows.py tool/fetch_ci_evidence.py
git add 13-week-13-ci-cd-automation README.md
git status --short          # periksa: tidak ada build/, coverage/, .dart_tool/
git commit -m "ci: workflow format/analyze/test/build + artefak Android (minggu 13)"
git push origin main
```

Setelah push, jalankan `python tool/fetch_ci_evidence.py` untuk mengisi
`docs/evidence/ci-run.md`, lalu buat tag **hanya** pada commit yang sudah lolos:

```powershell
git tag -a v1.1.0 -m "Rilis 1.1.0: pipeline CI/CD + artefak Android"
git push origin v1.1.0
```

Ceklis yang harus dibuktikan dari run nyata — **status per 12 Des 2026, run
`b953ee5`**:

- [x] Job `verify` benar-benar menjalankan `dart format`,
      `analyze --fatal-infos`, dan `flutter test` — ketiga step muncul di
      daftar step job `Format, analyze, test` dengan conclusion `success`.
- [x] `build-android` berjalan **setelah** `verify` hijau, bukan paralel:
      job build mulai 09:10:58, `verify` selesai 09:10:56.
- [ ] `build-android` **tidak** berjalan ketika `verify` merah (`needs: verify`) —
      belum diuji dengan run sengaja gagal. Yang ada baru bukti urutan pada
      run hijau, bukan bukti penolakan.
- [x] Kedua artefak terbentuk dan terdaftar di API: `android-builds`
      (77.745.356 B) dan `coverage-lcov` (3.304 B).
- [ ] `aapt2 dump badging` pada APK hasil CI menunjukkan `versionCode='13'`,
      `versionName='1.1.0'` — **belum dapat dibuktikan dari sini**: unduhan
      artefak lewat API mengembalikan `401` tanpa token. Yang bisa dipastikan:
      commit `b953ee5` berisi `version: 1.1.0+13` (`git show`), dan build
      berjalan dari commit itu.
- [ ] Log step "Catat versi dan hash artefak" mencetak `sha256sum` kedua
      berkas — step-nya `success`, tetapi isi log tidak dapat diunduh tanpa
      autentikasi (`403`).

Untuk melengkapi dua butir terakhir, jalankan skrip dengan token:

```powershell
$env:GITHUB_TOKEN="ghp_..."     # scope: public_repo cukup untuk repo publik
python tool/fetch_ci_evidence.py
```

Catatan jujur: ceklis di atas dibuktikan lewat **metadata API** (status job,
step, waktu, ukuran, digest), bukan lewat membaca isi log. Perbedaannya nyata
dan tidak saya samarkan.

Kalau run merah, perbaiki penyebabnya — jangan menghapus pemeriksaan:

| Gejala | Penyebab paling mungkin |
|---|---|
| `dart format` gagal | Ada file belum diformat → `dart format .` lalu commit |
| `analyze --fatal-infos` gagal | Info/warning baru → perbaiki, jangan turunkan flag |
| `flutter test` merah di `profile_chart_test` | `13-.../docs/metrics/*.json` tidak ikut ter-commit |
| `upload-artifact`: "no files found" | `path` artefak lupa prefiks folder minggu 13 |
| Gradle gagal di runner | Versi JDK (workflow sudah memakai JDK 17) |
| `flutter pub get` gagal | `pubspec.lock` tidak sinkron dengan `pubspec.yaml` |
