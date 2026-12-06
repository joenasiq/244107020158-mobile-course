# AI Review vs Keputusan Final — Minggu 8 (Mid Project Review)

Target review: project Minggu 7 (`07-week-7-clean-architecture/week5_offline_notes`)
plus perubahan kerja Minggu 8. Dokumen ini memenuhi kebijakan AI codelab:
**AI boleh menjadi reviewer awal, keputusan final tetap milik developer**, dan
setiap temuan harus terbukti oleh alat — bukan oleh opini reviewer.

> **Disclosure penting.** Pada sesi ini reviewer AI dan pelaksana perbaikan
> adalah model yang sama — situasi yang justru dilarang secara halus oleh
> codelab ("review AI yang salah lebih berbahaya daripada tidak ada review").
> Mitigasinya bukan kepercayaan, melainkan **bukti mesin**: setiap temuan di
> tabel bawah diberi perintah + output mentah yang bisa dijalankan ulang oleh
> dosen/reviewer manusia. Temuan yang tidak punya bukti dicatat sebagai
> *unreadable claim* dan tidak dijadikan dasar perubahan kode.

---

## 1. Prompt (AI Prompt Challenge — template codelab, disesuaikan)

```
Review PR Flutter ini sebagai senior Flutter dev.
Konteks: feature-first Clean Architecture (presentation -> domain <- data),
Riverpod 3 (retry: null), GoRouter, SQLite + Dio. Project minggu 7,
akan masuk paruh kedua semester.
Fokus: kebenaran, arsitektur, dan test. Abaikan style.
Berikan 5 temuan teratas + level (blocker/saran) + alasan +
usulan potongan kode perbaikan.
```

## 2. Lima temuan reviewer AI — keputusan final

| # | Temuan | Level | Bukti (dijalankan, bukan dikira) | Keputusan | Alasan teknis |
|---|---|---|---|---|---|
| 1 | Aturan "judul tidak boleh kosong" hanya hidup di widget dialog (`notes_page.dart` lama baris 161–169) dan **silent**: Simpan dengan judul kosong menutup dialog tanpa pesan. Jalur lain (test, handler masa depan) bisa menyimpan catatan tanpa judul | **Blocker** | Test merah terhadap API lama: `00:00 +1 -2` — `Expected: empty / Actual: [Instance of 'Note']` | ✅ **TERIMA** | Aturan bisnis dipindah ke use case `AddNote` (domain murni); UI menampilkan pesan `ValidationFailure`; dialog tetap terbuka. Lihat §3 |
| 2 | Nol test untuk alur tambah catatan — `addNote` hanya ada sebagai definisi fake | **Blocker (test)** | `Select-String addNote` atas `test/` → 1 hit: `fakes.dart:52` (deklarasi), bukan pemanggilan | ✅ **TERIMA** | 7 test baru di `test/add_note_test.dart` (4 use case + 3 notifier), termasuk kasus sukses/gagal/whitespace/trim |
| 3 | Wiring DI bocor lintas fitur: `notes_providers.dart:11` mengimpor provider **presentation** milik fitur posts demi `forceOfflineProvider` | Saran (arsitektur) | Baris import terlihat di file; grep dependency rule minggu 7 tidak melarangnya (sesama presentation) | ⚠️ **TERIMA SEBAGAI TRADE-OFF TERTULIS** | Sudah didokumentasikan minggu 7. Pindah ke `core/` melanggar aturan "core murni Dart" (itu state Riverpod); ke `settings/` menciptakan dependensi baru notes→settings. Aturan tiga: tunggu konsumen ketiga, baru ekstrak |
| 4 | Gaya import campur di domain: `note_repository.dart`/`post_repository.dart` pakai `package:`, use case pakai relatif | Saran (keterbacaan) | grep `^import` di `features/*/domain`: 2 file `package:week5_offline_notes/core/failures.dart`, 3 file relatif | ❌ **TOLAK** | Kedua bentuk setara bagi analyzer dan **tidak mengubah arah panah dependensi**; mengubahnya hanya menghasilkan diff noise yang mencemari riwayat. Kalau konsisten itu penting, tempatnya aturan lint (`directives_ordering`) di CI — bukan edit manual berulang |
| 5 | Usulan perbaikan #1 versi AI: "taruh validasi di `NoteRepositoryImpl.addNote` (data) supaya semua jalur terlindungi" | Saran | Terdengar benar (last line of defense), tapi melanggar aturan yang baru direfactor minggu 7 | ❌ **TOLAK** | Aturan bisnis milik domain; repository impl harus tetap penyimpan "bodoh". Bukti konkretnya: `NoteRepository` juga diimplementasi `FakeNoteRepository` untuk test — kalau aturan hidup di impl, **setiap fake harus meniru aturan itu** (duplikasi logika bisnis di test). Validasi di `AddNote` melindungi semua jalur tanpa itu |

**Rekap: 2 blocker diterima (1 langsung, 1 sebagai trade-off tertulis),
2 ditolak dengan alasan.** Sesuai ambang codelab: ≥2 temuan terbukti benar
dengan bukti, ≥1 ditolak dengan alasan tertulis.

## 3. Bukti siklus debug temuan #1 — merah → hijau

Tahap 1, test ditulis **sebelum** perbaikan, terhadap API lama:

```
$ flutter test test/add_note_test.dart
Expected: empty
  Actual: [Instance of 'Note']
00:00 +1 -2: Some tests failed.

Failing tests:
  ... JUDUL KOSONG harus ditolak dan tidak disimpan (MERAH)
  ... JUDUL HANYA SPASI harus ditolak dan tidak disimpan (MERAH)
```

Itu bukti bug ada — bukan klaim. Catatan: baseline hijau `+1` pada tahap yang
sama adalah test "catatan valid tersimpan", jadi merah yang muncul murni
karena aturan validasi, bukan karena testnya salah tulis.

Tahap 2, setelah aturan pindah ke `AddNote` (domain) + pesan di UI:

```
$ flutter test test/add_note_test.dart
00:00 +7: All tests passed!
```

Tahap 3, gerbang penuh project (definisi "selesai" mesin):

```
$ flutter analyze
No issues found!

$ dart format --output=none --set-exit-if-changed .
Formatted 34 files (0 changed)          # exit 0

$ flutter test
00:59 +30: All tests passed!            # exit 0  (baseline minggu 7: +22)
```

## 4. Temuan gaya yang dialihkan ke mesin (bukan diperdebatkan)

`dart format .` atas project minggu 7 mengubah **21 dari 32** file dan, sebagai
efek samping yang menarik, **memecah satu `if` satu-baris menjadi dua baris**
di `posts_providers.dart` — yang lalu ditangkap analyzer sebagai
`curly_braces_in_flow_control_structures` (lint menoleransi `if` tanpa kurung
selama satu baris). Perbaikan: kurung `{}` ditambahkan (perilaku identik).

Pelajaran yang dicatat untuk paruh kedua: perdebatan style tidak perlu
memasuki review manusia kalau gerbangnya `format → analyze → test` dijalankan
sebagai satu kesatuan — mesin menangkap 21 file + 1 lint yang selama dua
minggu lolos dari review diri sendiri.

## 5. Komentar review yang ditindaklanjuti (syarat checklist: ≥3)

| # | Komentar | Status | Tindak lanjut |
|---|---|---|---|
| 1 | #1 validasi silent di widget | ✅ Selesai | Use case `AddNote` + `ValidationFailure` + pesan SnackBar, dialog tetap terbuka |
| 2 | #2 nol cakupan test addNote | ✅ Selesai | 7 test baru + 1 screenshot test state validasi |
| 3 | #4/#5 usulan yang ditolak | ✅ Selesai | Ditolak **dengan alasan tertulis di dokumen ini** — bukan diabaikan |

Keputusan akhir review: **Approve** (dengan catatan trade-off #3 dipantau
sampai konsumen ketiga muncul).
