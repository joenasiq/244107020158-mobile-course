# AI Review — Week 15

Dokumen ini menilai pekerjaan **AI-assisted** pada minggu ini: apa yang
dikerjakan agen, di mana agen salah, dan bagaimana kesalahannya tertangkap.
Tujuannya bukan membela hasil, melainkan membuat pekerjaan itu bisa
diperiksa dan dipercaya sebagian-sebagian.

Aturan yang dipakai sepanjang minggu ini:

1. Setiap klaim keamanan harus punya bukti yang bisa dijalankan ulang.
2. Setiap "0 hasil" (grep/uji) harus disertai kontrol positif.
3. Dugaan yang gugur dicatat sebagai dugaan yang gugur, bukan dihapus.
4. Tidak ada klaim verifikasi visual tanpa artefak (dimensi + hash).

---

## 1. Pembagian kerja

| Dikerjakan agen | Dikerjakan manusia |
|---|---|
| Menyalin basis minggu 14, memverifikasi 0 beda hash | Menentukan cakupan: 6 perbaikan inti, bukan rename paket/pinning |
| Menulis threat model, review, register, README | Menentukan bahwa commit/push dilakukan pemilik repo |
| Menulis 17 test keamanan + 4 harness probe | Menyediakan emulator, keystore, lingkungan build |
| Menjalankan gate, membangun APK/AAB, memasang di emulator | Memutuskan untuk tidak menyentuh berkas minggu lain |
| Menyusun bukti statis dan dinamis | |

Pembagian ini penting: agen tidak memutuskan apa yang **boleh** diubah. Ia
mengerjakan cakupan yang diberikan.

---

## 2. Kesalahan agen yang tertangkap (dan bagaimana)

### 2.1 Dugaan "log bocor di build rilis" — SALAH

**Dugaan awal.** `LogInterceptor(requestBody: true)` yang dipasang tanpa
syarat membuat isi permintaan tercetak di logcat **pada build rilis**.

**Cara diuji.** Satu APK rilis dengan empat jalur dan penanda berbeda di
query string, ditambah dua penanda langsung (`print`, `debugPrint`) sebagai
kontrol alat.

**Hasil.** Pada build rilis: `print`/`debugPrint` **tertangkap** (1
kemunculan masing-masing), tetapi jalur produksi, jalur paksa, dan jalur
lama **tidak menulis apa pun**. Hanya jalur yang mengganti `logPrint`
dengan fungsi biasa yang menulis.

**Penyebab, dibaca dari sumber.** dio 5.11.1, `log.dart` baris 180:

```dart
void _debugPrint(Object? object) {
  assert(() {
    print(object);
    return true;
  }());
}
```

`print` dibungkus `assert`; `assert` dibuang di build rilis.

**Koreksi yang dilakukan.** Komentar di `dio_client.dart` dan di
`test/security/dio_logging_test.dart` ditulis ulang. Alasan perbaikan
diubah dari "menutup kebocoran rilis" menjadi "menghapus kebocoran pada
build debug dan menghapus ketergantungan pada detail internal pustaka".

**Mengapa ini penting dicatat.** Kalau dugaan awal dipakai apa adanya,
laporan akan memuat klaim yang **salah** tetapi terdengar meyakinkan. Yang
menyelamatkan adalah kebiasaan menguji dugaan di perangkat, bukan
mempercayainya karena masuk akal. Bukti lengkapnya, termasuk hipotesis
yang gugur, ada di `docs/evidence/device-logging-probe.txt`.

### 2.2 Dugaan "API key tersimpan sebagai plaintext" — SALAH

**Dugaan awal.** Sebelum perbaikan, API key tersimpan tanpa enkripsi.

**Hasil di perangkat.** Bahkan pada jalur lama, **nilai** API key sudah
terenkripsi (`AES/CBC/PKCS7Padding`). Yang terbaca hanyalah **nama kunci**
(base64 dari `"This is the prefix for a secure storage\n" + "ai_api_key"`).

**Koreksi.** Laporan menyatakan yang sebenarnya: yang berubah adalah
algoritma (CBC tanpa MAC → GCM) dan nama kunci yang kini ikut terenkripsi.
Klaim "dulu plaintext" dihapus dari semua dokumen.

### 2.3 Kesalahan pertama pada bukti merah — lemah, lalu diperbaiki

**Kesalahan.** Bukti merah pertama hanyalah **kegagalan kompilasi**
(`No named parameter with the name 'enableLogging'`). Itu membuktikan API
belum ada, bukan bahwa perilaku lama tidak aman.

**Perbaikan.** Dibuat `tool/probes/red_baseline_test.dart` yang
**merekonstruksi kode minggu 14 apa adanya** (URL `?key=`, opsi storage
default, interceptor tanpa syarat) lalu menguji klaim keamanan terhadapnya.
Hasilnya 4 kegagalan asersi yang masing-masing menampilkan perilaku lama
yang sebenarnya. Berkas diletakkan di `tool/probes/` supaya gate tidak
selalu merah.

### 2.4 Kesalahan pada skrip pemeriksa — bug sendiri

`tool/check_android_hardening.py` versi pertama gagal pada A3/A5 karena
`resolve()` membentuk path `res/data_extraction_rules.xml` (tanpa folder
`xml/`). Gejalanya terlihat sebagai "berkas tidak ada" padahal berkasnya
ada. Diperbaiki dengan memisahkan `kind`/`name` dari referensi `@xml/foo`.

Yang menyelamatkan: menjalankan skrip pada kondisi **sesudah** perbaikan
dan membandingkan dengan isi folder `res/xml` yang jelas ada. Kalau hanya
menjalankan "sebelum" (yang memang gagal semua), bug ini tidak akan
terlihat.

### 2.5 Kontrol negatif menemukan bug, bukan hanya formalitas

Kontrol negatif (`hardening-check-negative.txt`) sengaja merusak manifest:
`allowBackup="true"`, `usesCleartextTraffic="true"`, CA pengguna
ditambahkan, satu `tools:node="remove"` dihapus. Skrip menangkap keempatnya
(A1, A4, A5, A6 gagal). Ini memastikan skrip tidak sekadar "selalu lolos".

---

## 3. Kejujuran yang dipertahankan

Hal-hal berikut **tidak** diklaim, walaupun akan membuat laporan terlihat
lebih lengkap:

1. **Tidak ada pengamatan jaringan pasif.** Bukti SEC-001 adalah isi
   permintaan di lapisan `http.Client` (server HTTP lokal), bukan tangkapan
   paket. Menyebutnya "traffic interception" akan berlebihan.
2. **`adb backup` 0 byte tidak dipakai sebagai bukti.** Kedua versi
   menghasilkan 0 byte karena dialog konfirmasi tidak diklik. Bukti backup
   memakai flag `ALLOW_BACKUP` yang hilang dari `dumpsys`.
3. **Migrasi secure storage tidak diuji.** Setiap pemasangan didahului
   `uninstall`, jadi jalur "pengguna lama upgrade" tidak terverifikasi.
4. **Jalur sukses AI tidak diuji di perangkat** (tidak ada API key sah).
   Yang diuji di perangkat adalah jalur gagal (HTTP 400) — dan justru itu
   yang membuktikan sanitasi pesan error.
5. **Tidak ada analisis statis APK dengan MobSF/jadx.** Alat tidak
   tersedia; inspeksi memakai `aapt2`, `apkanalyzer`, `apksigner`, `unzip`.
6. **Distribusi Firebase tidak dijalankan** (tidak ada
   `google-services.json`, CLI gagal `ERR_REQUIRE_ESM`).
7. **Screenshot tidak "diverifikasi secara visual" sebagai klaim.**
   Yang diklaim adalah: berkas ada, dimensinya sekian, ukurannya sekian,
   SHA-256-nya sekian (`docs/screenshots-manifest.md`).

8. **Berkas bukti pernah salah-encode, dan perbaikannya dicatat di sini.**
   PowerShell 5.1 di mesin ini memakai code page OEM 437 untuk menangkap
   keluaran proses. Akibatnya em dash (`—`) pada nama test tersimpan
   sebagai `ΓÇö`, dan sebagian berkas tersimpan sebagai UTF-16. Yang
   dilakukan: (a) gate dan bukti merah/hijau direkam ulang dengan
   `[Console]::OutputEncoding = UTF8`; (b) berkas baseline yang tidak bisa
   direkam ulang diperbaiki secara mekanis dengan kebalikan persis dari
   kesalahan itu (encode CP437 → decode UTF-8), lalu disimpan sebagai
   UTF-8. Yang berubah hanya representasi karakter; tidak ada perintah,
   angka, nama test, atau hash yang diubah. Cara memeriksa: setiap berkas
   di `docs/evidence/` valid UTF-8, dan `grep -c 'Γ'` pada semuanya = 0.

---

## 4. Pola yang terbukti berguna

### 4.1 Kontrol positif wajib untuk setiap hasil negatif

Tiga contoh nyata di minggu ini:

| Uji | Hasil negatif | Kontrol positif yang dipakai |
|---|---|---|
| Nilai API key tidak ada di `shared_prefs` | tidak ditemukan | nilai yang sama ditulis ke SharedPreferences biasa → **ditemukan** |
| Tidak ada log HTTP di build rilis | 0 baris `***` | `print`/`debugPrint` polos → **tertangkap** |
| Tidak ada key di URL | URI tanpa `key=` | header `x-goog-api-key` → **ada**, isinya benar |

Tanpa kontrol, ketiganya bisa berarti "alatnya rusak", bukan "aman".

### 4.2 Dua lapis bukti untuk satu klaim

Untuk SEC-001 ada `MockClient` (cepat, di VM) **dan** server HTTP lokal
(socket sungguhan). Yang pertama mudah ditulis, yang kedua lebih sulit
dipalsukan. Keduanya dipertahankan karena menguji hal berbeda.

### 4.3 Membaca sumber pustaka, bukan dokumentasi

Dua temuan paling penting minggu ini datang dari membaca kode paket yang
terpasang, bukan dari dokumentasi:

- `flutter_secure_storage-9.2.4/lib/options/android_options.dart` →
  `encryptedSharedPreferences = false` secara default.
- `dio-5.11.1/lib/src/interceptors/log.dart` baris 180 → `print` di dalam
  `assert`.

Dokumentasi keduanya tidak menyebut implikasi ini.

---

## 5. Sisa risiko pada pekerjaan ini

| Risiko | Dampak |
|---|---|
| Harness probe menambah kode yang tidak dirilis | Harus dijaga agar tidak diimpor `lib/main.dart`; sudah diperiksa (`rg` tidak menemukan rujukan). |
| Test keamanan mengunci perilaku pustaka | `secure_storage_config_test.dart` menguji `AndroidOptions.toMap()`; pembaruan besar plugin bisa mengubah bentuk API-nya dan memaksa test ditinjau — itu memang tujuannya. |
| `device-logging-probe.txt` bergantung pada versi dio | Kesimpulan "rilis tidak mencetak" bisa berubah bila dio mengganti `_debugPrint`. Karena itu kontrol D disertakan: ia menguji mekanismenya, bukan hanya hasilnya. |
| Emulator `google_apis_playstore` tidak bisa di-root | Beberapa pembuktian (isi data dir rilis) tidak mungkin; sudah dinyatakan. |
| `week5_offline_notes/README.md` menautkan `docs/ai-log.md`, `docs/ai_prompt.md`, `docs/grep_verification.md` yang tidak ikut tersalin | Berkas README itu **identik** dengan minggu 14 (SHA-256 `B93DBD0B…`), jadi tautan rusak ini warisan, bukan akibat hardening. Dibiarkan agar riwayat minggu lain tidak diubah; dokumen Week 15 ada di `15-week-15-secure-mobile-development/docs/`. |

---

## 6. Kesimpulan

Yang bisa dipercaya dari pekerjaan ini adalah bagian yang punya bukti yang
bisa dijalankan ulang: 17 test keamanan, 4 harness probe, 1 skrip
pemeriksa dengan kontrol negatif, dan keluaran perangkat yang disimpan apa
adanya. Yang tidak bisa dipercaya tanpa memeriksa ulang adalah klaim yang
tidak punya artefak — dan sengaja tidak ada klaim seperti itu di sini.

Dua dugaan awal agen **salah** dan keduanya tercatat. Itu bukan cacat
laporan; itu bagian dari laporan.
