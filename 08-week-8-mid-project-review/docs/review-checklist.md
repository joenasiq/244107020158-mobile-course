# Review Checklist & Kesiapan Mid-Semester — Minggu 8

Dokumen ini memuat tiga praktikum minggu 8: (1) audit riwayat Git,
(2) penulisan ulang commit buruk (simulasi), dan (3) penilaian kesiapan
tengah semester. Tanggal audit: **2026-11-18**, branch `main`,
remote `github.com/joenasiq/244107020158-mobile-course`.

---

## 1. Audit Riwayat Git (Praktikum 1)

Perintah yang dijalankan:

```bash
git log --oneline -15
git branch -a
git status
```

### Riwayat (15 commit, seluruhnya di `main`)

```
bcc0cb2 2026-10-27 commit week 6 assignment
cfb1e9c 2026-10-23 commit week 5 assignment
b3b7349 2026-09-20 commit week 4 assignments
3287e5d 2026-09-20 figuring out how to make readme readable and clean
30bdecd 2026-09-20 readme fix
f8ac60e 2026-09-20 commit week 3 assignments
f8666a3 2026-09-13 readme fix om week 2
5620ba7 2026-09-13 commit week 2 assignment
7f6fcd6 2026-09-13 benerin folder yaha
e511f89 2026-09-12 reame fix
62f425b 2026-09-12 submit assignment & refleksi
7467ee1 2026-09-12 folder opt
e024f26 2026-09-12 Merge branch 'main' of https://github.com/joenasiq/244107020158-mobile-course
4af0aca 2026-09-12 feat: create week 1 Flutter profile app
a5eb654 2026-09-12 Initial commit
```

### Masalah yang ditandai

| # | Kriteria codelab | Bukti | Penindaklanjutan |
| --- | --- | --- | --- |
| 1 | Commit langsung ke `main` | **15/15 commit di `main`** — tidak pernah ada branch `develop`/`feature/*` | Mulai minggu 8: `develop` dibuat dari `main` sekali, semua kerja lewat `feature/*` → PR → merge |
| 2 | Pesan commit `fix bug`/`update` style | `benerin folder yaha` (7f6fcd6), `reame fix` (e511f89 — typo di pesannya sendiri), `readme fix om week 2` (f8666a3), `folder opt` (7467ee1), `commit week X assignment` (×3) | Ditulis ulang di tabel §2 (simulasi); mulai minggu 8 wajib format konvensional |
| 3 | Branch berumur > 1 minggu | Tidak ada — hanya `main` sejak awal | N/A |
| 4 | File tak terlacak yang seharusnya di-commit | `07-week-7-clean-architecture/` (seluruh deliverable minggu 7) untracked; `README.md` root + `06-.../README.md` termodifikasi | Di-commit dalam **3 commit logis** (perintah di bawah) |

### Perintah commit (3 commit logis — Refactoring Challenge #3)

Deliverable minggu 7 secara keseluruhan > 300 baris — bila dijadikan satu
commit/PR, tidak bisa direview < 15 menit. Ia dipecah menjadi 3 perubahan
logis yang masing-masing bisa direview dan di-revert berdiri sendiri:

```powershell
cd "C:\Users\H P\mycodegue\S5\PemMob"

# Commit 1 — fondasi project (platform folder + pubspec), tanpa kode Dart
git add 07-week-7-clean-architecture/
git reset 07-week-7-clean-architecture/week5_offline_notes/lib 07-week-7-clean-architecture/week5_offline_notes/test 07-week-7-clean-architecture/week5_offline_notes/docs 07-week-7-clean-architecture/week5_offline_notes/README.md 07-week-7-clean-architecture/README.md 07-week-7-clean-architecture/screenshots README.md 06-week-6-authentication-security-fcm/README.md
git commit -m "chore(week7): setup project week5_offline_notes (salinan minggu 5)"

# Commit 2 — inti refactor: struktur 3 layer + test yang diadaptasi
git add 07-week-7-clean-architecture/week5_offline_notes/lib 07-week-7-clean-architecture/week5_offline_notes/test
git commit -m "refactor(week7): clean architecture feature-first — 3 layer, use case, Failure"

# Commit 3 — dokumentasi + bukti (README, screenshot, docs AI/grep)
git add -A
git commit -m "docs(week7): README, screenshot before/after, verifikasi grep + AI challenge"

git push origin main

# develop dibuat SEKALI dari main (aturan codelab), lalu jadi target PR
git checkout -b develop
git push -u origin develop

# branch kerja untuk PR minggu 8
git checkout -b feature/notes-validation
```

> **Kenapa 3 commit?** Reviewer bisa menilai commit 2 (arsitektur) tanpa
> terganggu boilerplate platform (commit 1) atau dokumentasi (commit 3).
> Ini simulasi nyata dari "pecah PR besar menjadi PR kecil berurutan" —
> hanya dieksekusi sebagai commit karena kerja minggu 7 sudah selesai.

---

## 2. Menulis Ulang 3 Commit Buruk (Praktikum 3 — Simulasi)

| Hash | Pesan lama | Pesan baru (konvensional) | Alasan |
| --- | --- | --- | --- |
| `7f6fcd6` | `benerin folder yaha` | `chore: rapikan struktur folder portofolio` | Lama: bahasa gaul, tidak jelas apa yang dirapikan. Baru: tipe `chore` (perubahan tanpa perilaku aplikasi), deskripsi menyebutkan objeknya (folder portofolio) |
| `e511f89` | `reame fix` | `docs(week1): perbaiki typo dan format README` | Lama: pesannya sendiri typo, hanya "fix". Baru: tipe `docs` + scope `week1` + apa yang diperbaiki — bisa dicari di riwayat |
| `cfb1e9c` | `commit week 5 assignment` | `feat(week5): offline notes — SQLite, dirty flag, antrean sync offline-first` | Lama: hanya "commit assignment". Baru: tipe `feat` + deskripsi deliverable utamanya, sehingga riwayat langsung bercerita apa yang dibangun |

> **Catatan**: ini *simulasi*. Menulis ulang pesan commit lama membutuhkan
> `git rebase -i` + force-push ke `main` — berisiko untuk repository yang
> sudah pernah di-merge. Mulai minggu 8, format konvensional diterapkan
> untuk semua commit baru (lihat commit 3 di §1).

---

## 3. Penilaian Kesiapan Tengah Semester (Praktikum 3)

| # | Kriteria | Status | Bukti |
| --- | --- | --- | --- |
| 1 | Struktur feature-first terbukti (3 grep sterilitas minggu 7) | ☐ menunggu commit | `../../07-week-7-clean-architecture/week5_offline_notes/docs/grep_verification.md` (grep 1 = 0, grep 2 = 0, folder lama hilang) |
| 2 | `flutter analyze` bersih | ☐ menunggu commit | Re-run setelah PR minggu 8: `No issues found!` |
| 3 | `dart format --set-exit-if-changed .` bersih | ☐ menunggu | Refactoring Challenge #2 minggu 8 — style berulang dialihkan ke formatter |
| 4 | `flutter test` hijau | ☐ menunggu commit | Baseline minggu 7: 22/22; setelah PR: +2 test validasi |
| 5 | CI menolak PR kotor (`.github/workflows/ci.yml`) | ☐ menunggu | analyze + test di GitHub Actions untuk project yang punya test |
| 6 | Minimal 1 PR kecil + commit jelas, di-merge via review | ☐ menunggu | Issue + PR `feat(notes): validasi judul kosong + test` → `develop` (lihat README folder ini) |
| 7 | Minimal 3 komentar review bermakna ditindaklanjuti hingga approve | ☐ menunggu | Review simulasi (tanpa pasangan) — proses + hasil di `ai-review-vs-keputusan.md` |
| 8 | README + screenshot + cara menjalankan lengkap | ☐ menunggu | `../README.md` (status paruh semester, peta issue/PR) + `../screenshots/` |
| 9 | Semua komentar review ditindaklanjuti | ☐ menunggu | Tabel usulan-vs-keputusan di `ai-review-vs-keputusan.md` |

**Definisi selesai (codelab)**: aplikasi berjalan identik dengan akhir
minggu 7, tiga pemeriksaan mesin hijau, minimal 1 PR kecil per pasangan
sudah di-merge via review, dan README memuat status paruh semester +
peta issue/PR. Status akhir diisi ulang di sini setelah semua item hijau.
