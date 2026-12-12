# Catatan Penggunaan AI — Minggu 14

Codelab minggu 14 meminta tiga hal: **catat penggunaan AI**, **tunjukkan
konteks log yang disamarkan**, dan **jelaskan cara memverifikasi saran AI**.
Dokumen ini menjawab ketiganya, termasuk saran AI yang saya tolak dan yang
gagal.

Konteks: agen AI (OpenCode) mengerjakan minggu 14 bersama pemilik repo.
Pemilik repo yang memutuskan, meng-commit, dan memegang kredensial.

---

## 1. Aturan yang saya pegang

| Aturan | Alasan |
|---|---|
| Tidak ada kredensial, token, email, atau data pengguna yang dikirim ke AI | Codelab: sanitasi dulu, baru minta analisis |
| Setiap saran AI harus punya bukti yang bisa dijalankan mesin | Saran yang tidak bisa diverifikasi bukan bukti |
| Klaim "sudah diperbaiki" hanya boleh setelah test/gate membuktikannya | Menghindari perbaikan yang hanya terasa benar |
| AI tidak boleh menyimpulkan dari dashboard yang tidak ia lihat | Risiko terbesar minggu ini |

---

## 2. Saran AI dan keputusannya

| # | Saran | Keputusan | Alasan / bukti |
|---|---|---|---|
| 1 | Salin project minggu 13 sebagai basis minggu 14 | **Diterima** | 206 berkas, 0 beda hash; gate 124 hijau di lokasi baru |
| 2 | Taruh telemetry di balik `interface Telemetry`, bukan panggil Firebase langsung di widget | **Diterima** | Memungkinkan test negatif tanpa perangkat; 7 test di `test/telemetry/` |
| 3 | Default provider = `NoopTelemetry` | **Diterima** | Test lain tidak menyentuh platform channel; dibuktikan test `provider default adalah NoopTelemetry` |
| 4 | Bungkus `Firebase.initializeApp()` dengan `try/catch` agar aplikasi tetap jalan | **Diterima** | Dibuktikan di emulator: `Firebase tidak tersedia; telemetry dimatikan`, proses tetap hidup |
| 5 | Kirim event **setelah** simpan berhasil, bukan saat tombol ditekan | **Diterima** | Kalau saat tombol, angka dashboard menghitung simpanan yang gagal. Test `penyimpanan gagal tidak menghasilkan event apa pun` |
| 6 | Matikan koleksi Crashlytics/Analytics di debug (`!kDebugMode`) | **Diterima** | Noise hot reload akan mengaburkan sinyal tester |
| 7 | Buat signing **kondisional**: keystore beta bila `key.properties` ada, jika tidak debug | **Diterima** | CI tanpa secret tetap hijau; build lokal tetap bertanda tangan beta |
| 8 | Terapkan plugin Firebase hanya bila `google-services.json` ada | **Diterima** | Tanpa ini, build gagal dengan pesan Gradle yang tidak ramah |
| 9 | Buat workflow `beta-release.yml` terpisah dari `flutter-ci.yml` | **Diterima** | Artefak tiap minggu tetap bisa ditelusuri; bukti run minggu 13 tidak terganggu |
| 10 | Generalisasi `tool/validate_workflows.py` jadi peta prefiks per workflow | **Diterima** | Konstanta tunggal akan menolak workflow minggu 14 secara salah |
| 11 | Tambah kontrol negatif untuk validator (path artefak & `working-directory`) | **Diterima** | Tanpa kontrol negatif, "validator lolos" tidak membuktikan apa pun |
| 12 | Bekukan jam di test screenshot agar hash stabil | **Diterima** | Terbukti: 3 berkas berubah tiap run sebelum perbaikan, 0 setelah |
| 13 | **Sarankan** memasang `firebase-tools` versi terbaru | **Gagal** | CLI butuh Node ≥ 20; mesin ini Node 18.8 → `ERR_REQUIRE_ESM`. Saya coba versi 13, tetap gagal. Dicatat sebagai penghalang, bukan disembunyikan |
| 14 | Pakai `--dart-define=TELEMETRY_SELF_TEST` untuk memicu error non-fatal | **Diterima** | Default mati, sehingga build beta tidak membawa jalur crash buatan |
| 15 | Sarankan memasukkan project minggu 14 ke matriks `ci.yml` | **Ditolak** | Akan menguji kode yang sama dua kali per push; `beta-release.yml` sudah memverifikasi |
| 16 | Sarankan mengganti `applicationId` agar bisa masuk Play Console | **Ditolak (belum)** | Tidak perlu selama jalur distribusinya App Distribution; perubahan appId hanya kalau Play Console benar-benar dipakai |
| 17 | Sarankan menandai ceklis "distribusi" dan "dashboard" sebagai selesai | **Ditolak** | Keduanya belum terjadi. Mencentangnya akan menjadi bukti palsu |
| 18 | Sarankan mengutip hash AAB CI sebagai hash artefak distribusi | **Ditolak** | Artefak CI debug-signed dan dibangun dari commit berbeda; hash-nya memang tidak sama |
| 19 | Sarankan menyamakan angka coverage minggu 14 dengan minggu 13 (74,29%) | **Ditolak** | Angka sebenarnya 73,53% karena `telemetry.dart` dan `main.dart` menambah baris tak tercakup |

Ringkas: **13 diterima, 4 ditolak, 2 gagal/bermasalah**.

---

## 3. Log yang disamarkan (contoh nyata dari sesi ini)

Tidak ada log yang saya kirim ke AI tanpa penyaringan. Berikut bentuk
sebelum/sesudah pada kasus yang benar-benar muncul minggu ini.

### 3.1 Kegagalan Firebase saat start

**Mentah (dari `adb logcat`):**

```
I flutter : Firebase tidak tersedia; telemetry dimatikan: PlatformException(
  Exception, java.lang.Exception: Failed to load FirebaseOptions from resource.
  Check that you have defined values.xml correctly., Cause: null, Stacktrace:
  java.lang.Exception: Failed to load FirebaseOptions from resource...
```

**Yang dikirim ke AI:** hanya baris itu. Tidak ada API key, tidak ada
`google_app_id`, tidak ada `mobilesdk_app_id`, tidak ada path profil pengguna.
**Yang tetap saya buang:** ID proyek Firebase, nomor proyek, dan API key dari
`google-services.json` minggu 6 — semuanya tidak relevan untuk diagnosis dan
tidak perlu keluar dari mesin ini.

### 3.2 Kegagalan CLI

**Mentah:**

```
Error [ERR_REQUIRE_ESM]: require() of ES Module C:\laragon\bin\nodejs\node-v18\
node_modules\firebase-tools\node_modules\universal-analytics\node_modules\uuid\
dist-node\index.js ... not supported.
```

**Yang dikirim ke AI:** versi Node, versi `firebase-tools`, dan nama error.
**Yang dibuang:** path absolut berisi nama pengguna Windows (`C:\Users\...`).
Untuk diagnosis, yang penting hanya "Node 18.8 vs butuh ≥ 20".

### 3.3 Test yang bocor data

**Mentah (sengaja dibuat):**

```
judul bocor: {screen_name: notes, note_title: RahasiaPasienA}
```

Ini **data uji buatan**, bukan data pengguna, dan justru itu intinya: nilainya
dipilih agar mudah dicari kalau bocor. Tidak ada data nyata yang pernah masuk
ke payload telemetry selama pengujian.

### 3.4 Yang tidak pernah dikirim ke AI sama sekali

- Isi `android/key.properties` (password keystore).
- Isi `~/.android/keys/week14-beta.jks`.
- `google-services.json` milik minggu 6 (berisi `api_key`, `project_number`,
  `mobilesdk_app_id`).
- Isi catatan yang saya ketik di emulator (hanya judul contoh `Rapat tim pagi`,
  yang memang saya karang untuk uji).

---

## 4. Cara saya memverifikasi saran AI

Empat lapis, dipakai sesuai jenis saran:

| Jenis saran | Cara verifikasi | Contoh nyata |
|---|---|---|
| Perubahan kode | Test harus **merah dulu**, lalu hijau | Saya bocorkan judul ke parameter → 2 test merah dengan pesan `judul bocor: {...RahasiaPasienA}` → dikembalikan → 7 test hijau |
| Klaim "lebih aman" | Assertion **negatif**, bukan hanya "tidak error" | `expect(dikirim.contains(judul), isFalse)` — memeriksa ketiadaan, bukan keberadaan |
| Konfigurasi build | Periksa artefak, bukan konfigurasi | `aapt2 dump badging` untuk versi; `apksigner verify --print-certs` untuk tanda tangan |
| Perilaku runtime | Jalankan di emulator dan baca `logcat` | `Firebase tidak tersedia...` + `pidof` masih hidup |
| Struktur workflow | Validator + **kontrol negatif** | Path artefak sengaja diarahkan ke folder minggu 13 → validator menolak (exit 1); `working-directory` salah ketik → ditolak juga |
| Klaim determinisme | Dua run berturut-turut, bandingkan hash | 3 berkas berubah sebelum perbaikan, 0 sesudah |

Prinsipnya: **saran AI diperlakukan sebagai hipotesis, bukan hasil.** Yang
menentukan benar atau tidak adalah perintah yang bisa dijalankan ulang.

---

## 5. Kesalahan AI yang tercatat minggu ini

| # | Kesalahan | Bagaimana ketahuan | Perbaikan |
|---|---|---|---|
| 1 | Versi pertama `README` menulis "tidak ada yang ditemukan otomatis" padahal setelah push ada run | Dibaca ulang saat menyusun laporan | Ditulis dua lapis: sebelum/sesudah perbaikan |
| 2 | Menyarankan `firebase-tools` terbaru tanpa memeriksa versi Node | Perintah dijalankan → `ERR_REQUIRE_ESM` | Dicatat sebagai penghalang di `toolchain.txt`; jalur CLI dinyatakan tertutup |
| 3 | Menulis `path` artefak minggu 14 ke folder minggu 13 di workflow baru | Validator menolak (setelah generalisasi) | Dikembalikan; kontrol negatif disimpan sebagai bukti |
| 4 | Mengira screenshot deterministik | Dua run menghasilkan hash berbeda | Ditambahkan `_FrozenClockPrefsRepository`; dibuktikan 0 perubahan |
| 5 | Menyebut "diuji di perangkat" padahal emulator | Membaca `ro.kernel.qemu = 1` | Semua dokumen menyebut **emulator** |
| 6 | Build pertama (18:11) dicatat, lalu `main.dart` berubah dan build ulang (18:15) | Hash berbeda antara catatan dan berkas | Build lama ditandai `SUPERSEDED` di `release-candidate.txt`, bukan dihapus diam-diam |

Kesalahan #4 dan #6 adalah jenis yang paling berbahaya: keduanya **tidak**
membuat apa pun merah, hanya membuat bukti jadi tidak bisa dipercaya. Itu
sebabnya saya membandingkan hash dua run, bukan sekadar "test lulus".

---

## 6. Batas peran AI di minggu ini

Yang **tidak** saya lakukan dan tidak akan saya klaim:

- Membuka dashboard Crashlytics/Analytics (tidak ada akses, tidak ada proyek).
- Mengunggah AAB ke App Distribution (tidak ada kredensial, CLI rusak).
- Meng-commit atau push (wewenang pemilik repo).
- Menyimpulkan akar masalah dari data agregat yang belum ada.

Yang saya lakukan dan bisa diperiksa ulang: menulis kode, menjalankan gate,
membangun artefak, menguji di emulator, dan mencatat semuanya apa adanya —
termasuk yang gagal.
