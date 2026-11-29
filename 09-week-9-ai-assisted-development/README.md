# WEEK 9: AI-Assisted Development (Vibe Coding)

---

## Praktikum — Fitur Pencarian Judul Notes

Fitur **pencarian judul notes** (case-insensitive) dengan empty state ditambahkan
menggunakan workflow AI-assisted development minggu 9. Fitur ini:

- **Use case `SearchNotes`** di `domain/usecases/search_notes.dart` — logika pencarian murni Dart
- **Provider pencarian** di `presentation/providers/notes_providers.dart` — state query + hasil
- **Widget `SearchBar`** di `presentation/widgets/search_bar.dart` — TextField pencarian
- **Integrasi** di `presentation/pages/notes_page.dart` — TextField + hasil pencarian + empty state
- **5 test** di `test/search_test.dart` — case-insensitive, cocok, kosong, tak cocok, gagal

---

## Screenshots (3 State)

| State | Keterangan | File |
| --- | --- | --- |
| Query berisi, hasil ada | Pencarian "belanja" → tampil 2 catatan | `screenshots/search_results.png` |
| Query berisi, tak cocok | Pencarian "zzz-tidak-ada" → empty state | `screenshots/search_empty.png` |
| Query kosong | Tampil semua catatan | `screenshots/search_all.png` |

> **Catatan**: Screenshots diambil dari aplikasi yang berjalan. Empty state
> pencarian menampilkan ikon `search_off` + teks "Tidak ada catatan yang cocok".

---

## Workflow AI-Assisted (6 Langkah)

### 1. Prompt (5 Slot)
- **Peran**: Senior Flutter Developer
- **Konteks**: Clean Architecture feature-first, Riverpod, SQLite
- **Tugas**: Tambah pencarian judul notes + empty state
- **Batas**: Jangan ubah arsitektur, maks 80 baris, Riverpod Notifier
- **Output**: Kode + 3 test case + cara uji

Prompt lengkap: [`week5_offline_notes/docs/ai-log.md`](week5_offline_notes/docs/ai-log.md)

### 2. Generate
AI mengusulkan:
- Use case `SearchNotes` (✅ benar di domain)
- Provider pencarian (✅ benar di presentation)
- Widget pencarian (✅ benar di presentation)
- **Tapi**: `note.title.contains(query)` → **CASE-SENSITIVE!** (halusinasi)

### 3. Verify
- ✅ Import domain bersih (tidak ada Flutter/Dio/SQLite)
- ✅ API `String.contains()` ada
- ❌ **BUG DITEMUKAN**: `contains()` case-sensitive
- ✅ `flutter analyze` bersih
- ❌ Test case-insensitive **FAIL** (bukti halusinasi)
- ✅ Uji manual: query "belanja" → catatan "Belanja" **TIDAK** tampil

### 4. Test (Bukti Halusinasi)
```dart
test('pencarian case-insensitive', () async {
  final repo = FakeNoteRepository(items: [
    Note(title: 'Belanja', updatedAt: DateTime.now()),
  ]);
  final result = await SearchNotes(repo).call('belanja'); // huruf kecil
  expect(result.notes.length, 1); // ❌ FAIL: actual = 0
});
```

### 5. Refactor
Perbaiki use case:
```dart
// SEBELUM (AI):
note.title.contains(query)

// SESUDAH (perbaikan):
note.title.toLowerCase().contains(query.toLowerCase())
```
- Widget `SearchBar` dipisah dari `NotesPage` (15 baris, < 40 baris)
- Total kode baru: **~65 baris** (< 80 baris)

### 6. Explain
Mampu menjelaskan tanpa buka AI:
- **Use case** di domain karena pencarian adalah logika bisnis (filter data)
- **Provider** di presentation karena state UI (query, hasil)
- **Widget** di presentation karena UI murni
- **Case-insensitive** penting karena pengguna bisa ketik huruf besar/kecil

---

## AI Review (AI Prompt Challenge)

### Prompt Review
```
Review kode search Flutter ini sebagai senior dev.
Konteks: feature-first (presentation->domain<-data), Riverpod, SQLite+Dio.
Fokus: kebenaran, arsitektur, test. Abaikan style.
Beri 3 temuan + level (blocker/saran) + alasan.
```

### Output AI (Simulasi)
| # | Temuan | Level | Alasan AI |
|---|--------|-------|-----------|
| 1 | `SearchNotes` seharusnya di `presentation/` | Blocker | Use case pencarian adalah bagian dari tampilan |
| 2 | `toLowerCase()` bisa null-safety | Saran | `title` adalah `String`, tapi amankan |
| 3 | Widget `SearchBar` terlalu besar (50 baris) | Saran | Pecah jadi widget terpisah |

### Keputusan Final
| # | Temuan AI | Level | Keputusan | Alasan Teknis |
|---|-----------|-------|-----------|----------------|
| 1 | `SearchNotes` seharusnya di `presentation/` | Blocker | **❌ TOLAK** | Use case adalah **logika bisnis murni** (filter pencarian) — harus di `domain/`. Dependency rule: domain TIDAK BOLEH tahu Flutter. |
| 2 | `toLowerCase()` bisa null-safety | Saran | **✅ TERIMA** | Meskipun `title` **required** (tidak bisa null), praktik aman. |
| 3 | Widget `SearchBar` terlalu besar | Saran | **✅ TERIMA + REFACTOR** | Sudah dipecah ke widget terpisah (15 baris). |

**Bukti**:
- **≥1 temuan AI benar**: #2 dan #3 terbukti benar dan diterima
- **≥1 temuan AI ditolak**: #1 ditolak dengan alasan dependency rule Clean Architecture

---

## Refactoring Challenge (3)

| # | Challenge | Status | Bukti |
|---|-----------|--------|-------|
| 1 | Perkecil hasil AI di atas 80 baris | ✅ | Kode baru: ~65 baris (use case 15 + provider 20 + widget 15 + integrasi 15) |
| 2 | Pindahkan filter/search dari widget ke use case domain | ✅ | `SearchNotes` di `domain/usecases/search_notes.dart` — murni Dart |
| 3 | Hapus import lintas layer | ✅ | `search_notes.dart` hanya import domain (Note, NoteRepository, Failure) |

---

## Verifikasi Mesin

```bash
flutter analyze
# No issues found! (ran in 21.3s)

flutter test
# 00:26 +27: All tests passed! (22 lama + 5 search)

dart format --set-exit-if-changed .
# Formatted 35 files (0 changed) in 0.73 seconds.
```

---

## Ringkasan Kode Baru

| File | Baris | Deskripsi |
|------|-------|-----------|
| `domain/usecases/search_notes.dart` | 15 | Use case pencarian case-insensitive |
| `presentation/providers/notes_providers.dart` | +20 | Provider pencarian (searchNotes, searchQuery, searchedNotes) |
| `presentation/widgets/search_bar.dart` | 15 | Widget TextField pencarian |
| `presentation/pages/notes_page.dart` | +15 | Integrasi SearchBar + _SearchResults |
| `test/search_test.dart` | 50 | 5 test (case-insensitive, cocok, kosong, tak cocok, gagal) |
| **Total** | **~115** | Termasuk test dan dokumentasi |

---

## Stack Teknologi

- **Flutter / Dart** (Material 3, `colorSchemeSeed: Colors.indigo`)
- **Riverpod 3.4.3** — Notifier/AsyncNotifier, `retry: null`
- **GoRouter** — navigasi
- **SQLite (sqflite)** — penyimpanan lokal
- **Tidak ada Firebase** — offline-first murni

---

## Cara Menjalankan

```bash
cd 09-week-9-ai-assisted-development/week5_offline_notes
flutter pub get
flutter run        # atau: flutter run -d <device>
flutter analyze    # No issues found!
flutter test       # +27: All tests passed!
```

### Langkah uji manual:
1. Buka aplikasi → halaman Catatan Offline
2. Ketik "belanja" di TextField pencarian → tampil catatan dengan judul "Belanja"
3. Ketik "BELANJA" (huruf besar) → **masih tampil** (case-insensitive)
4. Ketik "zzz" → tampil empty state (ikon search_off + "Tidak ada catatan yang cocok")
5. Hapus query → tampil semua catatan

---

## Dokumentasi Pendukung

- [`week5_offline_notes/docs/ai-log.md`](week5_offline_notes/docs/ai-log.md) — prompt 5 slot, output AI, verifikasi 6 langkah, halusinasi yang ditemukan, AI review + keputusan

---

## Refleksi

### Satu halusinasi AI apa yang Anda temukan dan bagaimana membuktikannya?

**Halusinasi**: AI menggunakan `String.contains()` yang **case-sensitive** untuk pencarian, padahal pengguna mengharapkan pencarian case-insensitive (huruf besar/kecil diabaikan). **Bukti**:
1. Test `pencarian case-insensitive` FAIL (expect 1, actual 0)
2. Uji manual: query "belanja" (huruf kecil) → catatan "Belanja" **TIDAK** tampil
3. Uji manual: query "Belanja" (huruf besar) → catatan tampil

**Cara membuktikan**: Tulis test case-insensitive yang gagal, lalu perbaiki dengan `toLowerCase().contains(toLowerCase())`.

### Prompt mana yang paling membantu dan apa yang Anda ubah?

**Prompt paling membantu**: 5 slot (Peran + Konteks + Tugas + Batas + Output) dengan **konteks arsitektur** (feature-first, dependency rule) dan **batas** (maks 80 baris, jangan ubah arsitektur). **Yang diubah**: Menambahkan kontrak repository yang tersedia (`NoteRepository.fetchNotes()`) dan contoh entity `Note` agar AI tahu struktur data yang dipakai.

### Satu refactor apa yang Anda lakukan pada kode AI?

**Refactor**: Memecah widget pencarian yang awalnya diintegrasi langsung ke `NotesPage` (50+ baris) menjadi widget terpisah `SearchBar` (15 baris). **Alasan**: Widget > 40 baris sulit dibaca dan dirawat; pemisahan meningkatkan keterbacaan dan reuseability.

### Keputusan terima/tolak mana yang paling sulit?

**Paling sulit**: Menolak usulan AI "`SearchNotes` seharusnya di `presentation/`". **Alasan sulit**: AI berargumen pencarian berhubungan dengan UI, tapi **Clean Architecture** mewajibkan use case (logika bisnis) tinggal di domain. Keputusan untuk menolak didasarkan pada **dependency rule** yang sudah dipraktikkan minggu 7: domain TIDAK BOLEH tahu Flutter. **Risiko**: Bila diterima, arsitektur jadi kotor dan sulit diuji.

---

## Peta File

```
09-week-9-ai-assisted-development/
├── week5_offline_notes/
│   ├── lib/
│   │   └── features/
│   │       └── notes/
│   │           ├── domain/
│   │           │   └── usecases/
│   │           │       └── search_notes.dart          # BARU
│   │           └── presentation/
│   │               ├── providers/
│   │               │   └── notes_providers.dart        # +20 baris (provider pencarian)
│   │               ├── widgets/
│   │               │   └── search_bar.dart             # BARU
│   │               └── pages/
│   │                   └── notes_page.dart             # +15 baris (integrasi)
│   ├── test/
│   │   └── search_test.dart                          # BARU (5 test)
│   └── docs/
│       └── ai-log.md                                 # BARU (prompt + output + keputusan)
├── README.md                                         # File ini
└── screenshots/                                      # 3 screenshot pencarian
    ├── search_results.png
    ├── search_empty.png
    └── search_all.png
```
