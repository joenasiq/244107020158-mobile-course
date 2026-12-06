# WEEK 8: Mid Project Review & Code Review

---

## Status Paruh Semester (per 6 Des 2026)

Review tengah semester atas project Minggu 5–7 (`week5_offline_notes` hasil
refactor Clean Architecture Minggu 7). Yang dinilai bukan banyaknya fitur,
melainkan **fondasi yang bisa dipercaya untuk paruh kedua**.

| Gerbang | Hasil | Keterangan |
|---|---|---|
| `flutter analyze` | ✅ `No issues found!` | termasuk 1 lint `curly_braces` yang baru terlihat setelah formatter |
| `dart format --set-exit-if-changed .` | ✅ `34 files (0 changed)` | sebelumnya **21/32 file melanggar** — utang style minggu 7 dilunaskan di sini |
| `flutter test` | ✅ `+30: All tests passed!` | baseline minggu 7 `+22` tak berubah satu baris pun; +8 dari PR minggu 8 |
| Dependency rule (grep minggu 7) | ✅ 0 benturan | dijalankan **ulang setelah PR**, dengan positive control (5 hit di `data/`) |
| PR kecil satu fitur | 🟡 siap push | isi + test + bukti selesai dibuat; commit/merge butuh GitHub (lihat §Peta Issue/PR) |
| Review sejawat | ⚠️ simulasi | tanpa pasangan; reviewer AI + verifikasi bukti — didokumentasikan apa adanya |

**Definisi selesai codelab** terpenuhi 3 dari 4 klausa; klausa "PR di-merge
via review" menunggu push (commit adalah hak prerogatif pemilik repo —
perintah siap jalan di [`docs/review-checklist.md`](docs/review-checklist.md) §5
dan §5bis untuk minggu 6/9/10).

### Tindak lanjut: audit minggu 6 dan 9 (ditutup 6 Des, setelah review ini)

Review ini menarget project minggu 7. Karena audit yang sama dijalankan ke
minggu 6 dan 9, hasilnya ikut dicatat di sini supaya status paruh semester tidak
terlihat lebih bersih daripada kenyataannya:

| Minggu | Temuan blocker/klaim palsu | Status sekarang | Gerbang |
|---|---|---|---|
| **6** — Auth, Security & FCM | Klik banner **foreground tidak pernah menavigasi** pada sesi yang sama (penulis `pendingDeepLink` vs satu-satunya pembaca yang hanya jalan saat startup) → kliknya baru berlaku di peluncuran **berikutnya**. Plus README mengklaim kartu Debug token yang **tidak ada file-nya**. Pola itu diwarisi dari kode referensi codelab sendiri. | ✅ ditutup | analyze 0 · format 22 files (0 changed) · **test +33** |
| **9** — AI-assisted dev | README: "No issues found!" (nyata **2 lint**), "0 changed" (nyata **1 file**), "+27" (nyata **+30**), "screenshot dari aplikasi berjalan" (nyata hasil `toImageSync()` di widget test), "tampil 2 catatan" (nyata **1**). Yang paling berat: **3 test screenshot tidak mengassert apa pun** tentang frame yang mereka potret — hijau tanpa membuktikan klaim. | ✅ ditutup | analyze 0 · format 37 files (0 changed) · **test +35** |

Benang merah keduanya sama, dan itu yang membuat audit ini layak diulang tiap
minggu: **angka dan klaim bukti diketik dari ingatan/README minggu sebelumnya,
bukan disalin dari keluaran perintah.** Yang menutupnya bukan pembacaan lebih
teliti, melainkan menjalankan gerbangnya + grep struktural ("siapa membaca
variabel ini, dan kapan?") + kontrol positif di samping setiap "0 hasil".

---

## PR Minggu Ini: `feat(notes): validasi judul kosong + test`

Persis contoh PR kecil di codelab — masalah → solusi → cara uji:

```
Masalah : aturan "judul tidak boleh kosong" hanya hidup di widget dialog dan
          SILENT: Simpan dengan judul kosong menutup dialog tanpa pesan;
          jalur lain (test, handler masa depan) bisa menyimpan catatan tanpa
          judul. Nol test melindungi alur tambah catatan.
Solusi  : aturan dipindah ke use case AddNote (domain murni) + tipe Failure
          baru (ValidationFailure); UI menampilkan pesan dari domain dan
          membiarkan dialog terbuka supaya judul bisa diperbaiki.
Cara uji: 1) flutter test test/add_note_test.dart   → +7 (merah → hijau, §3)
          2) flutter test                            → +30
          3) flutter analyze / dart format           → hijau
          4) manual: FAB + → biarkan judul kosong → Simpan → SnackBar
             "Judul catatan tidak boleh kosong.", dialog tetap terbuka
```

| File | Peran |
|---|---|
| `lib/features/notes/domain/usecases/add_note.dart` | **baru** — aturan bisnis (trim + tolak kosong), 44 baris murni Dart |
| `lib/core/failures.dart` | +`ValidationFailure` (beda dari Local/Network: ini aturan bisnis, bukan kegagalan storage) |
| `lib/features/notes/presentation/providers/notes_providers.dart` | `addNote` kini lewat use case dan **mengembalikan** `Failure?` ke UI (dulu `void` dan menelan kegagalan) |
| `lib/features/notes/presentation/pages/notes_page.dart` | dialog: hapus aturan duplikat, tampilkan SnackBar, tangkap messenger/navigator sebelum async gap |
| `test/add_note_test.dart` | **baru** — 7 test (use case + notifier; sukses/kosong/spasi/trim) |
| `test/screenshot_test.dart` | hook `prepare` + 1 test state validasi |

### Bukti siklus debug: merah dulu, baru hijau

Test ditulis **sebelum** perbaikan, terhadap API lama:

```
$ flutter test test/add_note_test.dart
Expected: empty
  Actual: [Instance of 'Note']        <- catatan tanpa judul LOLOS
00:00 +1 -2: Some tests failed.
```

Setelah aturan pindah ke domain: `00:00 +7: All tests passed!`. Artefak
lengkap (prompt review, 5 temuan, 2 penerimaan, 2 penolakan beralasan,
bukti mesin per temuan) ada di
[`docs/ai-review-vs-keputusan.md`](docs/ai-review-vs-keputusan.md).

---

## Screenshots

Dihasilkan `flutter test` (widget test → PNG deterministik), folder
[`screenshots/`](screenshots/):

| Bukti | File |
|---|---|
| **State validasi baru** — dialog + SnackBar `ValidationFailure` | `notes_validation_error.png` |
| Daftar tersinkron — perilaku identik minggu 7 | `notes_list_synced.png` |
| Badge dirty — perilaku identik minggu 7 | `notes_list_dirty.png` |
| Antrean offline — perilaku identik minggu 7 | `offline_queue.png` |

![State validasi baru](screenshots/notes_validation_error.png)

> Tiga PNG pertama adalah screenshot **lama** yang di-regenerate setelah
> `dart format` — byte-identik dengan versi minggu 7 (hanya 2 PNG `settings_*`
> bergeser karena non-determinisme render dan di-restore). Itu bukti klausa
> "aplikasi berjalan identik dengan akhir minggu 7".

---

## Peta Issue/PR (siap tempel — commit & push oleh pemilik repo)

Riwayat repo sampai hari ini: **semua commit langsung ke `main`**, tanpa
`develop`, tanpa branch kerja, pesan bergaya `commit week X assignment`.
Audit lengkap + koreksi kejujuran atas klaim lama:
[`docs/review-checklist.md`](docs/review-checklist.md) §1.

### Issue #1

```
Judul: Validasi judul catatan kosong (temuan review minggu 8)
Labels: bug, good-first-fix

Pengguna bisa menekan Simpan pada dialog "Catatan baru" dengan judul
kosong: dialog menutup tanpa pesan dan tidak terjadi apa-apa (silent
failure). Aturan hanya ada di widget; repository & notifier menerima
judul apa pun. Nol test melindungi alur tambah catatan.

Selesai bila: aturan hidup di use case domain, UI menampilkan pesan,
ada test merah→hijau, tiga gerbang mesin hijau.
```

### PR → `develop`

```
Judul: feat(notes): validasi judul kosong + test
Branch: feat/notes-validation → develop

Masalah: aturan judul kosong hanya di widget dan silent (issue #1).
Solusi:  use case AddNote (domain) + ValidationFailure (core);
         notifier mengembalikan Failure; dialog menampilkan SnackBar
         dan tetap terbuka.
Cara uji: flutter test test/add_note_test.dart (+7)
          flutter test (+30) · flutter analyze (0) · dart format (0 changed)
          manual: FAB + → judul kosong → Simpan → SnackBar muncul
Screenshot: screenshots/notes_validation_error.png
Closes #1
```

Perintah git lengkap (chore → develop → style → feat → docs → push):
`docs/review-checklist.md` §5. **Asisten tidak menjalankan commit/push** —
disiplin "kommit kecil bertipe" dimulai dari pemilik repo sendiri.

### CI penolakan otomatis

[`.github/workflows/ci.yml`](../.github/workflows/ci.yml) (root repo):
`pull_request` + `push` ke `develop` menjalankan `analyze → format → test`
atas project minggu 7. Jujur dicatat: **belum satu run pun** — workflow
terbukti hanya setelah push; yang terbukti sekarang adalah tiga gerbang
yang sama hijau di mesin lokal.

---

## Verifikasi Mesin (keluaran nyata, 6 Des 2026)

```bash
cd 07-week-7-clean-architecture/week5_offline_notes
flutter analyze
# No issues found!

dart format --output=none --set-exit-if-changed .
# Formatted 34 files (0 changed)      # exit 0

flutter test
# 00:59 +30: All tests passed!        # exit 0
```

Rincian 30 = 22 baseline minggu 7 (format 3, get_notes 2, note 5, sync 3,
screenshot 9) + 8 baru (add_note 7, screenshot validasi 1).

Grep sterilitas dijalankan ulang setelah PR:
presentation **0** benturan (positive control: 5 di `data/`), domain+core
**0** (8 file domain + 3 core discan). Bukan menyalin angka minggu 7.

---

## Fitur Utama & Stack (project yang direview — ringkas)

Offline notes (SQLite + dirty flag + antrean sync), cache posts offline-first
(Dio), pencarian belum ada (baru minggu 9), tema M3 indigo. Clean Architecture
feature-first `presentation → domain ← data`, Riverpod 3 (`retry: null`),
GoRouter, `Failure` sealed sebagai penerjemah exception. Detail:
[`../07-week-7-clean-architecture/README.md`](../07-week-7-clean-architecture/README.md).

## Cara Menjalankan

```powershell
cd 07-week-7-clean-architecture/week5_offline_notes
$env:PUB_CACHE    = "C:\PubCache"          # lingkungan mesin ini
$env:FLUTTER_ROOT = "C:\Users\H P\flutter" # dibutuhkan test font screenshot
flutter pub get
flutter run
flutter test    # +30
```

---

## Refleksi

### Apa beda LGTM buta dengan approve yang bertanggung jawab? Apa risikonya bagi tim?

LGTM buta menyetujui **teks yang terbaca**; approve bertanggung jawab
menyetujui **perilaku yang teruji**: reviewer checkout branch, menjalankan
tiga gerbang, dan membaca minimal satu test yang membuktikan klaim PR.
Risiko LGTM buta terukur di minggu ini: bug `judul kosong silent` sudah ada
sejak minggu 5 dan lolos dua "review" (README minggu 7 menulis arsitekturnya
rapi, minggu 9 menambah fitur di atasnya) — karena tidak pernah ada yang
menanyakan *error path*-nya. Approve tanpa menjalankan test juga berarti
reviewer ikut menanggung bug yang dia setujui.

### Kapan komentar wajib berstatus request changes, dan kapan cukup saran?

Bila komentar menyentuh **kebenaran yang bisa dilihat pengguna atau data**
(blocker): validasi silent, data hilang, aturan bisnis di layer yang salah —
itu `request changes`; PR jangan masuk `develop` dengan cacat itu. Bila
komentar tentang preferensi yang dua-duanya benar (gaya import #4, trade-off
`forceOfflineProvider` #3), cukup `saran` — dan kalau berulang, tempatnya
di lint/CI, bukan di perdebatan review. Garis praktis yang saya pakai:
*"bisakah saya menunjuk kerugian konkretnya dengan satu test/screenshot?"* —
kalau ya, request changes; kalau tidak, saran atau otomasi.

### Bagian mana dari review AI yang Anda tolak atau sederhanakan, dan mengapa?

Dua ditolak penuh: (1) *pindah validasi ke `NoteRepositoryImpl`* — terdengar
seperti "last line of defense" tapi memaksa setiap fake test meniru aturan
bisnis (duplikasi logika) dan membalik arah panah dependensi; (2) * unify
gaya import domain* — nol dampak perilaku, hanya diff noise; konsistensi
sejenis ini tugas `directives_ordering` di CI. Satu disederhanakan: temuan
lintas-layer `forceOfflineProvider` tidak saya "perbaiki" dengan abstraksi
baru — dibiarkan sebagai trade-off tertulis dengan pemicu jelas (konsumen
ketiga). Review AI paling berbahaya bukan yang salah besar, tapi yang
*terdengar profesional sementara melanggar arsitektur* — dua penolakan di
atas persis kategori itu.

### Satu hal konkret yang Anda perbaiki setelah review sejawat — apa dampaknya?

Dampaknya lebih besar dari 44 baris use case: **alur tambah catatan, jalur
tertulis paling sering di aplikasi, sebelumnya nol test** — sekarang 7 test
menguncinya, dan kegagalan tidak lagi silent melainkan berpesan. Efek
lanjutannya terasa di praktik: ketika `dart format` memecah satu `if` dan
melahirkan lint baru, perubahan itu langsung bisa diverifikasi tiga gerbang
— sesuatu yang dua minggu sebelumnya hanya berupa klaim "analyze bersih"
di README. Fondasi paruh kedua bukan jadi lebih cantik, tapi jadi lebih
*mahal untuk dirusak* — itu gunanya review.

---

## Batas Jujur (yang TIDAK dibuktikan sesi ini)

| Klaim | Status |
|---|---|
| PR di-merge via review | ⏳ belum — butuh push + GitHub (perintah siap) |
| CI menolak PR kotor | ⏳ file ada, belum pernah run |
| Review sejawat dua orang | ⚠️ tidak ada pasangan — simulasi reviewer AI + bukti mesin, dinyatakan apa adanya |
| Reviewer AI ≠ pelaksana AI | ⚠️ model sama — mitigasi: setiap temuan wajib bukti perintah/output, bukan opini |
| Aplikasi identik minggu 7 | ✅ teruji (22 test lama + 9 screenshot byte-identik), sebatas yang dicakup test — uji manual di perangkat tetap PR owner |
