# Log Penggunaan AI — Minggu 13

Merekam **saran AI**, **keputusan manusia**, **kesalahan yang diperbaiki**,
dan **bukti verifikasi** untuk pekerjaan pipeline CI/CD. Tujuannya agar
pembaca bisa menilai mana yang benar-benar dikerjakan.

Kebijakan codelab minggu 13 tidak mengatur penggunaan AI secara khusus, tetapi
prinsip yang sama berlaku: workflow yang "terlihat benar" belum berarti
berjalan. Semua klaim di sini diuji mesin.

## 1. Prompt yang dipakai

1. "Pelajari codelab Week 13 CI/CD Automation, rangkum, identifikasi tugas,
   susun rencana."
2. "Kerjakan langsung semua urut dari fase 0 sampai fase 6."
3. "Sudah saya push" → tarik bukti run dari API dan lengkapi dokumentasi.

Keputusan manusia sebelum eksekusi:

| Pertanyaan | Pilihan manusia |
|---|---|
| Basis project | Salin Week 12 (124 test hijau) + `docs/metrics` |
| Struktur workflow | `ci.yml` (matriks) diperbaiki + `flutter-ci.yml` (minggu 13) |
| Versi & SDK | `1.1.0+13`, pin Flutter `3.47.4` |
| Bukti run remote | Siapkan semua → pemilik push → bukti ditarik dari API |

## 2. Saran AI dan statusnya

| # | Saran AI | Status | Bukti |
|---|---|---|---|
| 1 | Periksa dulu apakah CI yang sudah ada benar-benar berjalan, sebelum menulis workflow baru | **Diterima** | API → `total_count: 0`; trigger lama hanya `develop` |
| 2 | Perbaiki trigger `ci.yml` ke `main` + `develop` + `workflow_dispatch` | **Diterima** | `docs/evidence/ci-before.txt` vs `ci.yml` baru |
| 3 | Pin `flutter-version: '3.47.4'` alih-alih hanya `channel: stable` | **Diterima** | `flutter --version` lokal = 3.47.4; dicatat sebagai deviasi codelab |
| 4 | Pakai `path` artefak berprefiks folder minggu 13 | **Diterima** | Simulasi path dari root repo: keduanya ada, > 50 MB |
| 5 | Tambahkan `test -s` sebelum upload artefak | **Diterima** | `if-no-files-found: error` hanya gagal bila tidak ada berkas sama sekali |
| 6 | Buat validator YAML sendiri (`tool/validate_workflows.py`) karena `actionlint` tidak tersedia | **Diterima** | Lolos 2 workflow; kontrol negatif menghasilkan 4 pelanggaran, exit 1 |
| 7 | Cetak `flutter --version`, versi pubspec, dan `sha256sum` di log run | **Diterima** | Step "Catat versi dan hash artefak" |
| 8 | Buat skrip `tool/fetch_ci_evidence.py` agar bukti run tidak diketik manual | **Diterima** | Menulis `docs/evidence/ci-run.md` dari API; setelah push berisi 2 run `success` |
| 9 | Pisahkan job `verify` dan `build-android` dengan `needs` | **Diterima** | `flutter-ci.yml`; build tidak jalan kalau test merah |
| 10 | Pakai `pull_request_target` agar bisa akses secret saat PR | **Ditolak** | Memberi akses secret ke kode dari fork — pola kebocoran yang dikenal. Workflow ini tidak butuh secret sama sekali |
| 11 | Tambahkan keystore produksi sekarang agar artefak "siap rilis" | **Ditolak** | Material rahasia jangka panjang; keputusan pemilik akun Play. Dibuat diam-diam = menambah risiko. Dicatat sebagai risiko terbuka #1 |
| 12 | Hapus step yang gagal agar workflow hijau | **Ditolak** | Dilarang codelab. Justru `analyze` diperketat ke `--fatal-infos` |
| 13 | Masukkan minggu 13 ke matriks `ci.yml` juga | **Ditolak** | Setiap push akan menguji kode yang sama dua kali; `flutter-ci.yml` sudah mencakup |
| 14 | Naikkan versi ke `2.0.0` karena "banyak perubahan" | **Ditolak** | Tidak ada perubahan yang merusak kompatibilitas; `1.1.0` sesuai semver |
| 15 | Jalankan integration test di CI dengan emulator | **Ditolak** | Butuh runner KVM/emulator, jauh lebih lambat dan rapuh; tetap manual dengan bukti minggu 12 |
| 16 | Setelah push, tarik bukti run dari API dan tulis apa adanya, bukan diketik manual | **Diterima** | `tool/fetch_ci_evidence.py` → `ci-run.md` + `ci-runs.json`; 2 run `success` |
| 17 | Tampilkan `digest` artefak dari API sebagai bukti integritas | **Diterima** | `android-builds` `sha256:dd7ed1e3…`, `coverage-lcov` `sha256:0420f53b…` |
| 18 | Unduh log job & artefak untuk mengutip hash APK versi CI | **Gagal, dicatat** | API mengembalikan `403` (logs) dan `401` (artifact zip) tanpa token; tidak diklaim berhasil |
| 19 | Ubah ceklis `needs: verify` menjadi "terbukti" karena run hijau | **Ditolak** | Run hijau hanya membuktikan urutan, bukan penolakan saat `verify` merah. Ceklis dibiarkan kosong |

## 3. Kesalahan yang ditemukan dan diperbaiki

| Kesalahan | Dampak | Perbaikan |
|---|---|---|
| `tool/fetch_ci_evidence.py` versi pertama hanya menampilkan detail run pertama (yang kebetulan `ci`), sehingga job build & artefak `Flutter CI` tidak terlihat | Bukti artefak hilang dari laporan padahal run-nya ada | Skrip diubah: detail untuk **setiap** run + dump mentah `ci-runs.json` |
| Skrip menimpa `docs/evidence/ci-run.md` yang berisi prosedur + ceklis | Prosedur hilang, hanya tersisa status | Prosedur dipindah ke `docs/pipeline.md` §7; `ci-run.md` sekarang murni hasil mesin |
| Rencana awal menaruh bukti run sebagai tabel kosong untuk diisi tangan | Rawan diisi dari build lokal (hash berbeda) | Diganti skrip yang membaca API; klaim "hijau" hanya bisa muncul dari data nyata |
| Angka durasi di README sempat disalin dari run lama (format 0,33 s, analyze 6,2 s) padahal `local-gate.txt` mencatat run berikutnya | README tidak cocok dengan berkas bukti | Disamakan dengan isi `local-gate.txt` terakhir (0,25 s / 7,1 s / 00:24) |
| `Get-Content` PowerShell menampilkan mojibake pada file UTF-8 | Sempat tampak file rusak | Diverifikasi ulang dengan pembaca UTF-8; file benar, konsol yang salah decode |
| `dart format .` gagal `PathNotFoundException` bila `build/` ada | Gate lokal tidak bisa dijalankan | Urutan CI: format **sebelum** build; `build/` dihapus setelah pengukuran |

## 3a. Yang dibuktikan run `b953ee5` (dan yang tidak)

| Klaim | Status |
|---|---|
| Kedua workflow berjalan pada push ke `main` | **Terbukti** — `ci` 112 s, `Flutter CI` 409 s, keduanya `success` |
| Trigger lama (`develop`) memang penyebab CI mati | **Terbukti** — push pertama ke `main` langsung menghasilkan 2 run |
| Path artefak berprefiks folder minggu 13 benar | **Terbukti** — `upload-artifact` `success`; tanpa prefiks akan "no files found" |
| APK **dan** AAB terbangun | **Terbukti** — step build keduanya `success`, artefak 77,7 MB terdaftar |
| `build-android` menunggu `verify` | **Terbukti untuk urutan** (build mulai 2 detik setelah `verify` selesai) |
| `build-android` batal saat `verify` merah | **Belum diuji** — perlu run sengaja gagal |
| Versi APK CI `1.1.0+13` | **Sebagian** — commit berisi `1.1.0+13`, tetapi APK-nya tidak dapat saya unduh untuk `aapt2` |
| Isi log step | **Tidak terbukti** — log butuh autentikasi |

## 4. Flaky test yang teramati (jujur)

Pada satu run `flutter test` di Week 12, dua probe
`test/performance/rebuild_probe_test.dart` berakhir "did not complete".
Tiga run berikutnya hijau (isolasi 3×, penuh 2×), dan gate Week 13 hijau lagi.
Penyebab **belum ditemukan**; dicatat sebagai temuan terbuka #3 di README.
Tidak diklaim sudah beres.

## 5. Verifikasi yang bisa diulang pembaca

```powershell
# dari root repository
python tool/validate_workflows.py     # struktur workflow
python tool/fetch_ci_evidence.py      # bukti run (setelah push)

cd 13-week-13-ci-cd-automation/week5_offline_notes
flutter analyze --fatal-infos
dart format --output=none --set-exit-if-changed .
flutter test --coverage
```

| File | Isi |
|---|---|
| `docs/evidence/ci-before.txt` | API `total_count: 0` + trigger lama + branch utama |
| `docs/evidence/ci-matrix-preflight.txt` | week 7/11/12: analyze + format + 30/101/124 test |
| `docs/evidence/workflow-lint.txt` | validator: 2 workflow OK |
| `docs/evidence/local-gate.txt` | format 0 changed, analyze 0 isu, 124 test |
| `docs/evidence/local-build.txt` | build APK/AAB + ukuran + SHA-256 + versi |
| `docs/evidence/ci-run.md` | hasil mesin dari GitHub API: 2 run `success` + artefak |
| `docs/evidence/ci-runs.json` | dump mentah API (run, job, step, artefak, digest) |
