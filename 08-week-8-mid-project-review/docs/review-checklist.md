# Review Checklist & Kesiapan Mid-Semester — Minggu 8

Dokumen ini memuat tiga praktikum minggu 8: (1) audit riwayat Git,
(2) penulisan ulang commit buruk (simulasi), dan (3) penilaian kesiapan
tengah semester.

| Fase | Tanggal | Isi |
|---|---|---|
| Audit awal | 2026-11-18 | §1–§3 ditulis di branch `main`, remote `github.com/joenasiq/244107020158-mobile-course` — semua status ☐ "menunggu" |
| Eksekusi | 2026-12-06 | Review benar-benar dijalankan: PR kecil diimplementasi + test, gerbang mesin hijau, temuan AI diverifikasi bukti. §1 dikoreksi (lihat catatan koreksi), §3 diisi status nyata |

> **Koreksi kejujuran (2026-12-06).** Versi 18-Nov §1 menulis "Perintah commit
> (3 commit logis)" seolah sudah dieksekusi. Kenyataannya **tidak**: minggu 7
> masuk ke `main` sebagai SATU commit `c8bcb13 "commit week 7 assignment"`
> berisi **186 file**, dan branch `develop`/`feature/*` tidak pernah dibuat.
> Perintah di versi lama adalah rencana, bukan laporan. Versi ini memisahkan
> tegas: §1 = apa yang terjadi, §4 = apa yang dieksekusi 6-Dec, §5 = perintah
> yang tinggal dijalankan (commit & push tetap dilakukan manual oleh
> pemilik repo).

---

## 1. Audit Riwayat Git (Praktikum 1 — dieksekusi 18-Nov, dikonfirmasi ulang 6-Dec)

Perintah yang dijalankan:

```bash
git log --oneline -15
git branch -a
git status
```

### Riwayat (15 commit teratas, konfirmasi 2026-12-06: tidak berubah struktur)

```
2f100e7 commit week 9 assignment      <- bertambah setelah audit 18-Nov
c8bcb13 commit week 7 assignment      <- 186 file, bukan 3 commit logis
bcc0cb2 commit week 6 assignment
cfb1e9c commit week 5 assignment
b3b7349 commit week 4 assignments
3287e5d figuring out how to make readme readable and clean
30bdecd readme fix
f8ac60e commit week 3 assignments
f8666a3 readme fix om week 2
5620ba7 commit week 2 assignment
7f6fcd6 benerin folder yaha
e511f89 reame fix
62f425b submit assignment & refleksi
7467ee1 folder opt
e024f26 Merge branch 'main' of github.com:joenasiq/244107020158-mobile-course
```

### Masalah yang ditandai

| # | Kriteria codelab | Bukti | Status 6-Dec |
|---|---|---|---|
| 1 | Commit langsung ke `main` | **Semua commit riwayat di `main`** — `git branch -a` hanya `main` + `remotes/origin/main`; tidak pernah ada `develop`/`feature/*` | ⏳ belum diperbaiki (butuh push — §5) |
| 2 | Pesan commit `fix bug`/`update` style | `benerin folder yaha`, `reame fix`, `readme fix om week 2`, `folder opt`, `commit week X assignment` (×4 termasuk week 7 & 9) | ⚠️ sebagian: format konvensional dimulai dari commit minggu 8 (§5); rewrite sejarah = simulasi §2 |
| 3 | Branch berumur > 1 minggu | Tidak ada — hanya `main` sejak awal | N/A (gejalanya justru #1) |
| 4 | File tak terlacak yang seharusnya di-commit/di-ignore | (a) deliverable minggu 7 sempat untracked saat audit; (b) artefak build **ter-commit**: `06-.../android/build/reports/problems/problems-report.html`; (c) konfigurasi IDE `.idea/` (**10** file — terverifikasi 6 Des: `git ls-files .idea` → 10, bukan 9 seperti versi awal baris ini) ter-track; (d) deliverable minggu 9 hasil audit belum ter-track: 3 screenshot `search_*.png` + `test/harness.dart` + `test/search_widget_test.dart`; (e) seluruh folder `10-week-10-ai-feature-integration/` belum pernah di-commit | ✅ (a) sudah masuk `c8bcb13`/`2f100e7`; 🟡 (b)(c) obat disiapkan: `.gitignore` root baru + perintah `git rm --cached` (§5 langkah 1); ⏳ (d) §5 langkah 4; ⏳ (e) §5 langkah 5 |

## 2. Menulis Ulang 3 Commit Buruk (Praktikum 3 — Simulasi, tidak berubah)

| Hash | Pesan lama | Pesan baru (konvensional) | Alasan |
|---|---|---|---|
| `7f6fcd6` | `benerin folder yaha` | `chore: rapikan struktur folder portofolio` | Lama: bahasa gaul, tidak jelas apa yang dirapikan. Baru: tipe `chore` (perubahan tanpa perilaku aplikasi), deskripsi menyebutkan objeknya (folder portofolio) |
| `e511f89` | `reame fix` | `docs(week1): perbaiki typo dan format README` | Lama: pesannya sendiri typo, hanya "fix". Baru: tipe `docs` + scope `week1` + apa yang diperbaiki — bisa dicari di riwayat |
| `cfb1e9c` | `commit week 5 assignment` | `feat(week5): offline notes — SQLite, dirty flag, antrean sync offline-first` | Lama: hanya "commit assignment". Baru: tipe `feat` + deskripsi deliverable utamanya, sehingga riwayat langsung bercerita apa yang dibangun |

> **Catatan**: ini *simulasi*. Menulis ulang pesan commit lama membutuhkan
> `git rebase -i` + force-push ke `main` — berisiko untuk repository yang
> sudah pernah di-merge dan sudah menjadi bukti kerja per minggu. Mulai
> minggu 8, format konvensional diterapkan untuk semua commit baru (§5).

## 3. Penilaian Kesiapan Tengah Semester (diisi 6-Dec dengan status nyata)

| # | Kriteria | Status 6-Dec | Bukti |
|---|---|---|---|
| 1 | Struktur feature-first terbukti (3 grep sterilitas minggu 7) | ✅ **dijalankan ulang setelah PR** | grep presentation = **0** (positive control data/ = 5), grep domain+core = **0** (8 file domain + 3 core discan); `../07-week-7-clean-architecture/week5_offline_notes/docs/grep_verification.md` |
| 2 | `flutter analyze` bersih | ✅ | `No issues found!` (setelah PR: 30 test, 0 issue) |
| 3 | `dart format --set-exit-if-changed .` bersih | ✅ | `Formatted 34 files (0 changed)`, exit 0 — sebelumnya **21/32 file berubah**; utang style minggu 7 dilunaskan + 1 lint `curly_braces` yang muncul setelah format ikut diperbaiki |
| 4 | `flutter test` hijau | ✅ | `+30: All tests passed!` (baseline minggu 7: +22; PR menambah 7 test + 1 screenshot test) |
| 5 | CI menolak PR kotor (`.github/workflows/ci.yml`) | 🟡 **file dibuat, belum terbukti jalan** | `.github/workflows/ci.yml` (matrix 1 project, gerbang analyze→format→test). Baru terbukti setelah push ke GitHub — belum ada satu run pun |
| 6 | Minimal 1 PR kecil + commit jelas, di-merge via review | 🟡 **isi PR siap; commit/push/merge milik pemilik repo** | Perubahan kode selesai (§4); teks issue + PR + perintah git di `../README.md` §5 |
| 7 | Minimal 3 komentar review bermakna ditindaklanjuti hingga approve | ✅ (review simulasi — tanpa pasangan) | `docs/ai-review-vs-keputusan.md` §5: 3 komentar ditindaklanjuti, keputusan Approve dengan 1 catatan trade-off |
| 8 | README + screenshot + cara menjalankan lengkap | ✅ | `../README.md` + `../screenshots/` (4 PNG: 3 regresi identik + 1 bukti validasi baru) |
| 9 | Semua komentar review ditindaklanjuti | ✅ | Tabel §5 dokumen ai-review-vs-keputusan.md |

## 4. Yang Dieksekusi 6-Dec (di luar rencana 18-Nov)

1. **PR kecil satu fitur** — `feat(notes): validasi judul kosong + test`:
   use case `AddNote` (domain murni) + `ValidationFailure` (core) + pesan
   SnackBar di dialog + 7 test + 1 screenshot state validasi.
   Siklus debug tercatat merah → hijau (`+1 -2` → `+7`) di
   `docs/ai-review-vs-keputusan.md` §3.
2. **Gerbang mesin dilunaskan** untuk project minggu 7 (baris #2–#4 tabel §3).
3. **Audit klaim lama dikoreksi** — dokumen versi 18-Nov menulis rencana
   sebagai fakta ("3 commit logis"); versi ini memisahkannya (§1 catatan koreksi).
 4. **Minggu 6 ditutup ulang** (lanjutan audit): bug blocker klik banner
    foreground ditemukan dengan grep struktural (penulis `pendingDeepLink` di
    `push_service.dart:53` vs satu-satunya pembaca di `:131`, yang dieksekusi
    sekali saat startup) → ditambal lewat `lib/messaging/banner_action.dart`
    (`resolveBannerTap`) + `handleBannerPayload()` + `setBannerTapHandler(go)`
    di `main.dart`. Tiga syarat codelab yang sebelumnya **belum dipenuhi sama
    sekali** ikut ditutup: tampilan token terpotong di halaman Debug (kartu
    `_FcmTokenCard` — README lama mengklaimnya ada padahal file-nya tidak),
    aturan masking terpusat (`token_mask.dart`), dan konsistensi `docs/`.
    Gerbang: analyze 0 · format 22 files (0 changed) · **test +33**.
 5. **Minggu 9 ditutup ulang**: 2 lint `curly_braces` + 1 file belum terformat
    (README mengklaim "No issues found!" dan "0 changed" — keduanya palsu pada
    saat bersamaan), angka test salah (+27 vs nyata +30; baseline "+22 lama"
    sendiri terverifikasi benar, yang meleset adalah `screenshot_test.dart`
    berisi 12 test bukan 9), klaim "screenshots diambil dari aplikasi yang
    berjalan" palsu (hasil `RenderRepaintBoundary.toImageSync()` di widget
    test), klaim "tampil 2 catatan" salah (seed hanya 1 judul yang cocok), dan
    **3 test screenshot tidak mengassert apa pun** tentang frame yang mereka
    potret. Ditambah `test/harness.dart` + `test/search_widget_test.dart`
    (5 test) untuk menutup syarat codelab "+1 widget test untuk empty state".
    Gerbang: analyze 0 · format 37 files (0 changed) · **test +35**.
 6. **Dokumen silang antar-minggu diperbaiki**: `docs/ai_prompt.md` dan
    `docs/ai_output.md` di folder minggu 9 ternyata **file minggu 7 yang ikut
    tersalin** bersama folder project (judulnya masih "Week 7"), dan
    `docs/grep_verification.md` ada di tiga folder dengan klaim bukti
    (`before_*.png`, 10 file) yang hanya benar untuk salinan minggu 7.
    Keduanya ditulis ulang untuk minggu 9; salinan minggu 7 diberi kepala
    dokumen yang menjelaskan asal-usul + angka `+22` yang kini 30.

## 5. Perintah Eksekusi Git (tinggal dijalankan pemilik repo — TIDAK dijalankan oleh asisten)

Urutan di bawah mematuhi aturan codelab: `develop` dibuat SEKALI dari `main`,
semua kerja lewat `feature/*` → PR → merge; satu commit = satu perubahan logis.

```powershell
cd "C:\Users\H P\mycodegue\S5\PemMob"

# --- commit A: chore — bersihkan artefak yang tidak seharusnya ter-track (#4b/#4c)
git rm --cached "06-week-6-authentication-security-fcm/campus_notify/android/build/reports/problems/problems-report.html"
git rm -r --cached .idea
git add .gitignore
git commit -m "chore(repo): ignore artefak build dan konfigurasi IDE"

# --- develop dibuat SEKALI dari main, lalu jadi target PR default
git checkout -b develop
git push -u origin develop

# --- branch kerja satu fitur (< 3 hari, satu tujuan)
git checkout -b feat/notes-validation

# --- commit B: style — hasil dart format minggu 7, TANPA file fitur
#     (file fitur: failures.dart, add_note.dart, notes_providers.dart,
#      notes_page.dart, add_note_test.dart, screenshot_test.dart,
#      notes_validation_error.png — sengaja ikut commit C)
git add 07-week-7-clean-architecture
git reset -- 07-week-7-clean-architecture/week5_offline_notes/lib/core/failures.dart `
             07-week-7-clean-architecture/week5_offline_notes/lib/features/notes/domain/usecases/add_note.dart `
             07-week-7-clean-architecture/week5_offline_notes/lib/features/notes/presentation/providers/notes_providers.dart `
             07-week-7-clean-architecture/week5_offline_notes/lib/features/notes/presentation/pages/notes_page.dart `
             07-week-7-clean-architecture/week5_offline_notes/test/add_note_test.dart `
             07-week-7-clean-architecture/week5_offline_notes/test/screenshot_test.dart `
             07-week-7-clean-architecture/screenshots/notes_validation_error.png
git commit -m "style(week7): dart format kanonik + kurung curly_braces"

# --- commit C: feat — satu perubahan logis (kode+test+bukti visual)
git add 07-week-7-clean-architecture
#     NOTE (6 Des): baris `git add 09-week-9-.../screenshots` yang dulu ada di
#     sini DIHAPUS — screenshot minggu 9 bukan bagian dari PR validasi minggu 7,
#     dan mencampurnya membuat diff PR tidak lagi satu tujuan logis.
#     Ia pindah ke langkah 4 (§5bis).
git commit -m "feat(notes): validasi judul kosong di use case + test"

# --- commit D: docs — laporan minggu 8 + CI
git add 08-week-8-mid-project-review .github
git commit -m "docs(week8): mid review — checklist, AI review vs keputusan, ci gate"

# --- push + buka PR ke develop (issue dulu: "Validasi judul catatan kosong",
#     lalu PR dengan body template codelab — teks siap-tempel ada di ../README.md §5)
git push -u origin feat/notes-validation
```

Catatan pelaksanaan yang jujur:
- Commit B mencampur format+fitur pada 6 file yang memang disentuh dua-duanya;
  alternatif purisnya `git add -p` per hunk, tapi noise pada file test/dialog
  tetap terlihat dan tidak mengubah perilaku — dipilih yang bisa direview
  cepat. Diff fiturnya sendiri ±230 baris (164 baris file baru + ±70 baris
  pada 4 file lama), di bawah ambang PR kecil 300 baris codelab.
- `git status` saat dokumen ini ditulis masih menunjukkan folder
  `10-week-10-ai-feature-integration/` untracked — itu urusan minggu 10,
  sengaja TIDAK ikut commit B/C/D di atas.

## 5bis. Perintah Git Lanjutan (audit 6 Des — minggu 6, 9, 10, dan dokumen ini sendiri)

Menutup temuan #4(d) dan #4(e) di §1. Prasyarat: **langkah 1–3 §5 sudah
dijalankan** (`.gitignore` root + `develop` ada), karena tanpa itu `git add`
berikut akan menyerap kembali `android/build/` dan `.idea/`.

Satu branch = satu minggu = satu tujuan. Minggu 6 sengaja dipecah dua:
tambal bug (kode) dan laporannya (dokumen) punya risiko review yang berbeda.

```powershell
cd "C:\Users\H P\mycodegue\S5\PemMob"

# --- PRAFLIGHT: jalankan gerbang dulu, lalu pulihkan 2 PNG non-deterministik
#     (menjalankan `flutter test` MENULIS ulang screenshots/ — ini mengubah
#      file ter-track, jadi jangan ikut terbawa commit)
git checkout -- 09-week-9-ai-assisted-development/screenshots/settings_dark.png `
                09-week-9-ai-assisted-development/screenshots/settings_light.png
git status --short | Select-String "build/|\.idea/"   # harus KOSONG

# --- langkah 4a: MINGGU 6 — tambal bug blocker (kode + test saja)
git checkout -b fix/week6-banner-tap develop
git add 06-week-6-authentication-security-fcm/campus_notify/lib `
        06-week-6-authentication-security-fcm/campus_notify/test
git commit -m "fix(push): klik banner foreground menavigasi + mask token terpusat"
git push -u origin fix/week6-banner-tap
#     issue: "Klik notifikasi saat aplikasi terbuka tidak membuka rute"
#     PR -> develop; body: gejala, root cause (penulis vs pembaca pendingDeepLink),
#     bukti (8 test banner_action + 6 token_mask + 4 home_token), +33 total

# --- langkah 4b: MINGGU 6 — laporan audit (dokumen saja)
git checkout -b docs/week6-audit develop
git add 06-week-6-authentication-security-fcm/README.md `
        06-week-6-authentication-security-fcm/campus_notify/docs
git commit -m "docs(week6): laporan 3 app state + root cause + batas bukti perangkat"
git push -u origin docs/week6-audit

# --- langkah 5: MINGGU 9 — dua commit satu branch (style dulu, baru test)
git checkout -b test/week9-search-evidence develop
git add 09-week-9-ai-assisted-development/week5_offline_notes/lib
git commit -m "style(week9): kurung {} pada dua lint curly_braces"
git add 09-week-9-ai-assisted-development
git commit -m "test(week9): screenshot pencarian berassertion + widget test empty state"
git push -u origin test/week9-search-evidence
#     bukti: analyze 0 · format 37 files (0 changed) · flutter test +35

# --- langkah 6: MINGGU 10 — deliverable yang belum PERNAH ter-track
git checkout -b feat/week10-ai-chat develop
git add 10-week-10-ai-feature-integration
git commit -m "feat(week10): chat Gemini + log AI + gerbang 94 test"
git push -u origin feat/week10-ai-chat

# --- langkah 7: dokumen minggu 8 yang bertambah selama audit 6 Des
git checkout -b docs/week8-followup develop
git add 08-week-8-mid-project-review
git commit -m "docs(week8): tindak lanjut audit minggu 6/7/9 + perintah git per minggu"
git push -u origin docs/week8-followup
```

Catatan yang harus tetap jujur di sini:

- **Langkah 6 besar.** `10-week-10-ai-feature-integration/` adalah folder
  deliverable utuh (project + 16 PNG + `docs/ai-log.md` 535 baris + README
  ±380 baris). Itu bukan "PR kecil" dan tidak akan pernah bisa; ambang 300
  baris codelab berlaku untuk fitur hasil AI-assisted, bukan untuk commit
  perdana satu minggu kerja. Kalau ingin dipecah, urutannya: `feat(week10)`
  kode+test → `docs(week10)` laporan → `chore(week10)` 16 screenshot.
- **`docs/week8-followup` bisa digabung ke langkah 4b/5** bila reviewer
  lebih suka riwayat per minggu tanpa branch dokumen tersendiri. Dipilih
  terpisah di sini karena perubahan dokumen minggu 8 bukan bagian dari
  deliverable minggu 6 atau 9.
- **Jangan `git add .`** di langkah mana pun. Repo ini punya 1436 file
  ter-track dan beberapa folder `build/` yang hanya aman setelah `.gitignore`
  root masuk (langkah 1 §5).
- Setelah semua PR masuk `develop`, baru `develop` → `main` lewat PR terakhir;
  jangan lewat `git merge` lokal, supaya riwayatnya terbaca sebagai review.

## 6. Definisi Selesai (codelab) vs Status

| Klausa | Status |
|---|---|
| Aplikasi berjalan identik dengan akhir minggu 7 | ✅ teruji: 22 test lama tetap hijau tanpa modifikasi + 9 screenshot lama byte-identik setelah format (hanya 2 PNG `settings_*` bergeser karena non-determinisme render, di-restore) |
| Tiga pemeriksaan mesin hijau | ✅ analyze 0 · format 0 changed · test +30 |
| ≥1 PR kecil di-merge via review | ⏳ isi PR siap; merge butuh push ke GitHub (milik pemilik repo) |
| README memuat status paruh semester + peta issue/PR | ✅ `../README.md` |
