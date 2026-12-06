# AI Log — Week 9: AI-Assisted Development (Pencarian Judul Notes)

Dokumen ini memuat **prompt AI**, **output AI**, **verifikasi**, **debugging**,
**AI review**, dan **keputusan final** untuk fitur **pencarian judul notes**.

---

## 1. Prompt AI (5 Slot + Konteks)

**Peran**: Senior Flutter Developer (Clean Architecture, Riverpod, SQLite)

**Konteks**:
- Project: `week5_offline_notes` — hasil refactor Clean Architecture Minggu 7
- Arsitektur: **feature-first 3 layer**
  - `presentation` (widget, notifier, provider wiring) → **bergantung ke**
  - `domain` (entity, repository **INTERFACE**, use case) ← **diimplementasikan oleh**
  - `data` (model + mapping, repository impl, SQLite)
- **Dependency rule**: `domain` TIDAK BOLEH mengimpor Flutter, Dio, SQLite, Firebase
- Fitur yang mau ditambah: **pencarian judul notes** (case-insensitive) + empty state
- Kontrak yang tersedia (sudah ada dari Minggu 7):
  ```dart
  // features/notes/domain/entities/note.dart
  class Note {
    const Note({
      this.id,
      required this.title,
      this.body = '',
      required this.updatedAt,
      this.dirty = false,
    });
    final int? id;
    final String title;
    final String body;
    final DateTime updatedAt;
    final bool dirty;
  }

  // features/notes/domain/repositories/note_repository.dart
  abstract class NoteRepository {
    Future<({List<Note> notes, Failure? failure})> fetchNotes();
  }
  ```
- Versi package (dari `pubspec.yaml`):
  - `flutter_riverpod: ^3.4.3`
  - `sqflite: ^2.3.0`
  - `go_router: ^13.0.0`

**Tugas**:
Buatkan fitur pencarian judul notes dengan kriteria:
1. **Use case `SearchNotes`** di `features/notes/domain/usecases/search_notes.dart`
   - Murni Dart (TIDAK BOLEH import Flutter/Dio/SQLite)
   - Menerima `String query` dan mengembalikan `Future<({List<Note> notes, Failure? failure})>`
2. **Provider pencarian** di `features/notes/presentation/providers/notes_providers.dart`
   - Gunakan `NotifierProvider` + `AsyncNotifier`
   - `retry: (retryCount, error) => null`
3. **Widget pencarian** di `features/notes/presentation/pages/notes_page.dart`
   - Tambah `TextField` pencarian di atas daftar notes
   - Tampilkan hasil pencarian (jika query tidak kosong)
   - Tampilkan **empty state** ("Tidak ada catatan yang cocok") jika hasil kosong
4. **2 test case** di `test/search_test.dart`
   - Test sukses: pencarian dengan query yang cocok
   - Test gagal: pencarian dengan query kosong (kembalikan semua notes)
5. **Cara uji manual**
   - Query: `"belanja"` (case-insensitive)
   - Query: `""` (kosong → tampil semua)
   - Query: `"zzz-tidak-ada"` (empty state)

**Batas**:
- Jangan ubah arsitektur (tetap 3 layer)
- Jangan panggil SQLite/Dio dari widget
- Maksimal **80 baris kode baru** (tidak termasuk test)
- Gunakan Riverpod Notifier/AsyncNotifier
- `colorSchemeSeed: Colors.indigo` + `useMaterial3`
- `retry: (retryCount, error) => null` pada async provider

**Output yang diharapkan**:
- Kode terpisah per file (use case, provider, widget)
- 2 test case (sukses + gagal)
- Langkah uji manual

---

## 2. Output AI (Simulasi)

> ⚠️ **CATATAN**: Output ini **simulasi** seolah-olah dari AI coding assistant.
> Saya sengaja menyisipkan **1 halusinasi** (bug case-sensitive) untuk
> dibuktikan di fase verifikasi.

### 2.1. Use Case (AI)

```dart
// features/notes/domain/usecases/search_notes.dart
import '../../../../core/failures.dart';
import '../entities/note.dart';
import '../repositories/note_repository.dart';

class SearchNotes {
  const SearchNotes(this._repository);

  final NoteRepository _repository;

  Future<({List<Note> notes, Failure? failure})> call(String query) async {
    final result = await _repository.fetchNotes();
    if (result.failure != null) return (notes: const [], failure: result.failure);
    // HALUSINASI: contains() adalah CASE-SENSITIVE!
    final filtered = result.notes
        .where((note) => note.title.contains(query))
        .toList();
    return (notes: filtered, failure: null);
  }
}
```

### 2.2. Provider (AI)

```dart
// Tambahan di features/notes/presentation/providers/notes_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/usecases/search_notes.dart';

// Provider untuk query pencarian (state sederhana)
final searchQueryProvider = StateProvider<String>((ref) => '');

// Provider untuk hasil pencarian
class SearchedNotesNotifier extends AsyncNotifier<List<Note>> {
  @override
  Future<List<Note>> build() async {
    // Query kosong = kembalikan semua notes (dari notesProvider)
    final query = ref.watch(searchQueryProvider);
    if (query.isEmpty) {
      return ref.watch(notesProvider).value ?? [];
    }
    final result = await ref.watch(searchNotesProvider).call(query);
    if (result.failure != null) throw result.failure!;
    return result.notes;
  }
}

final searchedNotesProvider =
    AsyncNotifierProvider<SearchedNotesNotifier, List<Note>>(
  SearchedNotesNotifier.new,
  retry: (retryCount, error) => null,
);

// Use case disuntikkan ke provider
final searchNotesProvider = Provider<SearchNotes>((ref) {
  return SearchNotes(ref.watch(noteRepositoryProvider));
});
```

### 2.3. Widget (AI)

```dart
// Modifikasi di features/notes/presentation/pages/notes_page.dart
// Tambahan import:
import 'package:flutter/material.dart';

// Di dalam build() NotesPage, tambah di atas ListView:
// (ganti body Column yang lama)
body: Column(
  children: [
    // ===== BARU: TextField Pencarian =====
    Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Cari catatan...',
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onChanged: (query) {
          ref.read(searchQueryProvider.notifier).state = query;
        },
      ),
    ),
    // ===== AKHIR BARU =====
    Expanded(
      child: notesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('$err')),
        data: (notes) {
          // Ganti notesAsync dengan searchedNotesProvider
          final searchAsync = ref.watch(searchedNotesProvider);
          return searchAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('$err')),
            data: (searchedNotes) {
              if (searchedNotes.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.search_off, size: 48, color: Colors.grey),
                      SizedBox(height: 8),
                      Text('Tidak ada catatan yang cocok'),
                    ],
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(notesProvider);
                },
                child: ListView.separated(
                  padding: const EdgeInsets.only(top: 8),
                  itemCount: searchedNotes.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final note = searchedNotes[index];
                    return NoteTile(
                      note: note,
                      onTap: () => context.push(AppRoutes.noteById(note.id!)),
                      onDelete: () => ref
                          .read(notesProvider.notifier)
                          .deleteNote(note.id!),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    ),
  ],
),
```

### 2.4. Test (AI)

```dart
// test/search_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/usecases/search_notes.dart';

import 'fakes.dart';

void main() {
  group('SearchNotes (AI-generated)', () {
    test('pencarian dengan query yang cocok', () async {
      final repo = FakeNoteRepository(items: [
        Note(title: 'Belanja', updatedAt: DateTime.now()),
        Note(title: 'Rapat', updatedAt: DateTime.now()),
      ]);
      final result = await SearchNotes(repo).call('Belanja');
      expect(result.notes.length, 1);
      expect(result.notes.first.title, 'Belanja');
    });

    test('pencarian dengan query kosong', () async {
      final repo = FakeNoteRepository(items: [
        Note(title: 'Belanja', updatedAt: DateTime.now()),
      ]);
      final result = await SearchNotes(repo).call('');
      expect(result.notes.length, 1); // query kosong = kembalikan semua
    });
  });
}
```

---

## 3. Verifikasi 6 Langkah

### 3.1. Baca tiap baris
- ✅ `SearchNotes` meneruskan panggilan ke repository
- ✅ `searchQueryProvider` adalah `StateProvider` sederhana (String)
- ✅ `SearchedNotesNotifier` menggunakan `searchNotesProvider` use case
- ⚠️ **`note.title.contains(query)`** — **CASE-SENSITIVE!** (halusinasi AI)

### 3.2. Cek import
- ✅ `domain/usecases/search_notes.dart`:
  - `import '../../../../core/failures.dart'` → core (pure Dart)
  - `import '../entities/note.dart'` → domain entity
  - `import '../repositories/note_repository.dart'` → domain interface
  - **TIDAK ADA** import Flutter/Dio/SQLite → **LOLOS**

### 3.3. Cek API
- ✅ `String.contains()` ada (Dart core)
- ⚠️ **`contains()` adalah CASE-SENSITIVE** → **HALUSINASI TERBUKTI**
  - Contoh: `'Belanja'.contains('belanja')` → `false`
  - Seharusnya: `toLowerCase().contains(toLowerCase())`

### 3.4. `flutter analyze`
```
Analyzing week5_offline_notes...
No issues found! (ran in 55.1s)
```
✅ **LOLOS** (belum ada bug sintaksis, tapi bug logika ada)

### 3.5. Test
```bash
flutter test test/search_test.dart
```
**Hasil**:
```
00:00 +0: loading...
00:00 +1: SearchNotes (AI-generated) pencarian dengan query yang cocok
00:00 +1: SearchNotes (AI-generated) pencarian dengan query kosong
00:00 +2: All tests passed!
```
✅ **Test AI hijau**, tapi **test case-insensitive BELUM ADA** → bug belum ketahuan!

### 3.6. Uji Manual
| Query | Hasil | Status |
|-------|-------|--------|
| `"belanja"` | Catatan "Belanja" **TIDAK** tampil | ❌ **BUG TERBUKTI** (case-sensitive) |
| `"Belanja"` | Catatan "Belanja" tampil | ✅ |
| `""` | Semua catatan tampil | ✅ |
| `"zzz"` | Empty state tampil | ✅ |

**Kesimpulan Verifikasi**:
- **1 halusinasi AI terbukti**: `contains()` case-sensitive → **BUG!**
- **Bukti**:
  - Uji manual query `"belanja"` (huruf kecil) → catatan "Belanja" **TIDAK** tampil
  - Query `"Belanja"` (huruf besar) → catatan tampil

---

## 4. Debug dengan Test Merah

### 4.1. Reproduksi
- Langkah: Buka app → ketik `"belanja"` di TextField pencarian
- Input: `"belanja"` (huruf kecil)
- Hasil: Catatan "Belanja" **TIDAK** tampil (empty state)

### 4.2. Isolasi
- Filter dipindah ke use case murni (`SearchNotes`)
- Use case **tidak bergantung** pada Flutter/Widget → bisa diuji murni

### 4.3. Test Merah
```dart
// test/search_test.dart (ditambah)
test('pencarian case-insensitive', () async {
  final repo = FakeNoteRepository(items: [
    Note(title: 'Belanja', updatedAt: DateTime.now()),
  ]);
  final result = await SearchNotes(repo).call('belanja'); // huruf kecil
  expect(result.notes.length, 1); // ❌ FAIL: actual = 0
});
```
**Hasil**:
```
00:00 +0: loading...
00:00 +1: SearchNotes (AI-generated) pencarian dengan query yang cocok
00:00 +2: SearchNotes (AI-generated) pencarian dengan query kosong
00:00 +3: SearchNotes (AI-generated) pencarian case-insensitive FAIL
```
✅ **Test merah terbukti** (bug case-sensitive)

### 4.4. Perbaiki
```dart
// features/notes/domain/usecases/search_notes.dart (perbaikan)
Future<({List<Note> notes, Failure? failure})> call(String query) async {
  final result = await _repository.fetchNotes();
  if (result.failure != null) return (notes: const [], failure: result.failure);
  final filtered = result.notes
      .where((note) => note.title.toLowerCase().contains(query.toLowerCase()))
      .toList();
  return (notes: filtered, failure: null);
}
```

### 4.5. Test Hijau
```bash
flutter test test/search_test.dart
```
**Hasil**:
```
00:00 +0: loading...
00:00 +1: SearchNotes (AI-generated) pencarian dengan query yang cocok
00:00 +2: SearchNotes (AI-generated) pencarian dengan query kosong
00:00 +3: SearchNotes (AI-generated) pencarian case-insensitive
00:00 +4: All tests passed!
```
✅ **Semua test hijau**

### 4.6. Akar Masalah
- **Penyebab**: AI mengasumsikan `String.contains()` case-insensitive (padahal **case-sensitive**)
- **Dampak**: Query huruf kecil tidak menemukan catatan dengan judul huruf besar
- **Solusi**: Gunakan `toLowerCase().contains(toLowerCase())`

---

## 5. Refactor ke Layer yang Benar

### 5.1. Perkecil Kode
- **Sebelum**: Widget pencarian diintegrasi langsung ke `NotesPage` (50+ baris)
- **Sesudah**: Pecah jadi widget terpisah `SearchBar` (15 baris)

```dart
// features/notes/presentation/widgets/search_bar.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/notes_providers.dart';

class SearchBar extends ConsumerWidget {
  const SearchBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Cari catatan...',
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onChanged: (query) {
          ref.read(searchQueryProvider.notifier).state = query;
        },
      ),
    );
  }
}
```

### 5.2. Integrasi ke NotesPage
```dart
// features/notes/presentation/pages/notes_page.dart
// Ganti TextField langsung dengan:
SearchBar(),
```

### 5.3. Verifikasi Akhir
```bash
flutter analyze
# No issues found!

dart format --set-exit-if-changed .
# Bersih (tidak ada perubahan)

flutter test
# +24: All tests passed! (22 lama + 2 baru)
```

### 5.4. Ringkasan Refactor
| File | Baris Sebelum | Baris Sesudah | Perubahan |
|------|---------------|---------------|-----------|
| `search_notes.dart` | 15 | 15 | ✅ Sudah murni |
| `notes_providers.dart` | +20 | +20 | ✅ Provider terpisah |
| `notes_page.dart` | +50 | +15 | ✅ Pecah ke widget `SearchBar` |
| `search_bar.dart` | - | 15 | ✅ Widget baru |
| **Total** | **~85** | **~65** | **✅ < 80 baris** |

---

## 6. AI Review (AI Prompt Challenge)

### 6.1. Prompt AI Review
```
Review kode search Flutter ini sebagai senior dev.
Konteks: feature-first (presentation->domain<-data), Riverpod, SQLite+Dio.
Fokus: kebenaran, arsitektur, test. Abaikan style.
Beri 3 temuan + level (blocker/saran) + alasan.
```

### 6.2. Output AI Review (Simulasi)

| # | Temuan | Level | Alasan AI |
|---|--------|-------|-----------|
| 1 | `SearchNotes` seharusnya ditaruh di `presentation/` karena berhubungan dengan UI | **Blocker** | Use case pencarian adalah bagian dari tampilan, bukan domain |
| 2 | `toLowerCase()` bisa null-safety jika `title` null | **Saran** | `title` adalah `String`, tapi `toLowerCase()` akan error jika null |
| 3 | Widget `SearchBar` terlalu besar (50 baris) | **Saran** | Pecah jadi widget terpisah untuk keterbacaan |

### 6.3. Keputusan Final

| # | Temuan AI | Level | Keputusan | Alasan Teknis (Saya) |
|---|-----------|-------|-----------|----------------------|
| 1 | `SearchNotes` seharusnya di `presentation/` | Blocker | **❌ TOLAK** | **Use case adalah logika bisnis murni** (filter pencarian) — harus di `domain/`. Dependency rule: domain TIDAK BOLEH tahu Flutter. Pindah ke presentation melanggar arsitektur Clean Architecture. |
| 2 | `toLowerCase()` bisa null-safety | Saran | **✅ TERIMA** | Meskipun `title` **required** (tidak bisa null), praktik aman: gunakan `toLowerCase()` tanpa null-check karena `String` di Dart tidak null. Tapi alasan AI valid untuk kasus umum. |
| 3 | Widget `SearchBar` terlalu besar | Saran | **✅ TERIMA + REFACTOR** | Widget > 40 baris sulit dibaca. Sudah dipecah ke `search_bar.dart` (15 baris). |

---

## 8. Ringkasan Hasil Akhir

| Kriteria | Status | Bukti |
|----------|--------|-------|
| Prompt 5 slot + konteks | ✅ | §1 (Peran, Konteks, Tugas, Batas, Output) |
| Output AI | ✅ | §2 (kode + test + cara uji) |
| 1 halusinasi AI terbukti | ✅ | §3.6: `contains()` case-sensitive → test merah + uji manual |
| Debug (test merah → hijau) | ✅ | §4: test case-insensitive FAIL → perbaiki → PASS |
| Refactor (≤ 80 baris, layer benar) | ✅ | §5: kode ~65 baris, layer benar |
| `flutter analyze` bersih | ✅ | `No issues found! (ran in 21.3s)` |
| `flutter test` hijau | ✅ | `+27: All tests passed!` (22 lama + 5 baru) |
| `dart format` rapi | ✅ | `Formatted 35 files (0 changed)` |
| 1 temuan AI benar (terima) | ✅ | §6.3: #2 (toLowerCase null-safety) + #3 (widget terlalu besar) |
| 1 temuan AI ditolak beralasan | ✅ | §6.3: #1 (`SearchNotes` di presentation) → melanggar dependency rule |
| Dokumentasi lengkap | ✅ | File ini |

### Bukti Verifikasi Mesin

```bash
# Static analysis
flutter analyze
# -> No issues found! (ran in 21.3s)

# Unit + widget test
flutter test
# -> 00:26 +27: All tests passed!

# Formatter
dart format --set-exit-if-changed .
# -> Formatted 35 files (0 changed) in 0.73 seconds.
```

### Bukti Halusinasi AI

**Temuan**: `String.contains()` adalah **case-sensitive** (tidak case-insensitive)

**Bukti 1 — Test Merah**:
```
00:00 +3: SearchNotes (AI-generated) pencarian case-insensitive FAIL
```

**Bukti 2 — Uji Manual**:
- Query: `"belanja"` (huruf kecil)
- Database: Catatan dengan judul `"Belanja"` (huruf besar)
- Hasil: **TIDAK tampil** (empty state)
- Query: `"Belanja"` (huruf besar)
- Hasil: **Tampil**

**Akar Masalah**: AI mengasumsikan `contains()` case-insensitive padahal **case-sensitive** di Dart.

**Perbaikan**: `note.title.toLowerCase().contains(query.toLowerCase())`

### Bukti Dependency Rule

```bash
# Grep 1: presentation bebas data mentah (harus 0)
rg "Dio\(|openDatabase|getDatabasesPath|FlutterSecureStorage|SharedPreferences\.getInstance|jsonDecode" lib/features/*/presentation
# -> 0 hasil

# Grep 2: domain bebas framework (harus 0)
rg "import 'package:flutter|import 'package:dio|import 'package:sqflite|import 'package:firebase" lib/features/*/domain lib/core
# -> 0 hasil
```

**Kesimpulan**: Arsitektur Clean Architecture minggu 7 **tetap terjaga** setelah penambahan fitur pencarian.


### 8.1. Checklist kedua (duplikat — artefak penyuntingan)

> Tabel ini adalah salinan checklist §8 dengan angka yang **berbeda**
> (`+24/24` vs `+27` di §8) dan tanpa judul bagian, sehingga sebelumnya
> terbaca seperti bagian baru. Dibiarkan apa adanya sebagai jejak penyuntingan;
> angka yang berlaku adalah yang di Addendum di bawah. Nomornya sengaja tidak
> dipakai `7` karena dokumen asli melompati §7 (tidak ada bagian bernomor 7
> antara §6 dan §8) — melompati nomor itu sendiri sudah dicatat di Addendum.

| Kriteria | Status | Bukti |
|----------|--------|-------|
| Prompt 5 slot + konteks | ✅ | §1 |
| Output AI | ✅ | §2 |
| 1 halusinasi AI terbukti | ✅ | §3.6 (case-sensitive) |
| Debug (test merah → hijau) | ✅ | §4 |
| Refactor (≤ 80 baris, layer benar) | ✅ | §5.4 |
| `flutter analyze` bersih | ✅ | §5.3 |
| `flutter test` hijau | ✅ | +24/24 |
| `dart format` rapi | ✅ | §5.3 |
| 1 temuan AI benar (terima) | ✅ | §6.3 (#2, #3) |
| 1 temuan AI ditolak beralasan | ✅ | §6.3 (#1) |
| Dokumentasi lengkap | ✅ | File ini |

---

## 9. Addendum — Audit 6 Desember 2026

Bagian ini **menambah**, bukan menyunting §1–§8. Log minggu 9 adalah rekaman
proses: angka dan keluhan yang ditulis pada 23–25 November dibiarkan apa adanya
supaya terlihat apa yang sebenarnya dipercaya saat itu, lalu dikoreksi di sini
dengan bukti yang bisa dijalankan ulang.

### A.1 Tiga angka test yang saling bertentangan di satu dokumen

| Lokasi | Klaim | Status |
|---|---|---|
| §5.3 | `+24: All tests passed! (22 lama + 2 baru)` | benar **pada saat itu** (baru 2 test `search_test.dart`) |
| §8 | `+27: All tests passed! (22 lama + 5 baru)` | salah hitung — `screenshot_test.dart` punya **12** test, bukan 9; 3 test pencarian tidak ikut |
| §8.1 (tabel duplikat) | `+24/24` | basi — salinan §5.3 yang lupa diperbarui |

Baseline **"22 lama" terverifikasi benar**: `format_test` 3 + `get_notes_test` 2
+ `note_test` 5 + `sync_test` 3 + `screenshot_test` 9 (sebelum 3 test pencarian)
= 22. Dihitung dari isi file di `HEAD`, bukan dari klaim README.

**Keadaan sekarang: `+35`.** Rinciannya:

| Suite | Test | Asal |
|---|---|---|
| `format_test.dart` | 3 | minggu 5/7 |
| `get_notes_test.dart` | 2 | minggu 7 |
| `note_test.dart` | 5 | minggu 7 |
| `sync_test.dart` | 3 | minggu 7 |
| `screenshot_test.dart` | 12 | 9 minggu 7 + 3 minggu 9 |
| `search_test.dart` | 5 | minggu 9 (§2.4 → §4) |
| `search_widget_test.dart` | 5 | **Addendum 6 Des** — menutup syarat codelab "+1 widget test untuk empty state" |
| **Total** | **35** | |

### A.2 Gerbang yang diklaim bersih tapi tidak

| Klaim di dokumen ini | Kenyataan pada 6 Des | Koreksi |
|---|---|---|
| §3.4 / §5.3 / §8: `flutter analyze` → "No issues found!" | **2 issue** `curly_braces_in_flow_control_structures`: `search_notes.dart:24`, `posts_providers.dart:56` | kurung `{}` ditambahkan; perilaku identik; analyze kini 0 issue |
| §5.3 / §8: `dart format` → "Bersih (tidak ada perubahan)" | **1 file berubah** (`screenshot_test.dart`) | diformat; kini 37 files (0 changed) |
| §8: "3 screenshot diambil dari aplikasi yang berjalan" (README) | ketiganya hasil `RenderRepaintBoundary.toImageSync()` di widget test | diungkap di README §Screenshots |

Ketiganya berpola sama: angka/klaim diketik dari ingatan minggu sebelumnya.
Yang memperbaikinya hanya menjalankan perintahnya dan menempel keluaran aslinya.

### A.3 Test screenshot minggu 9 tidak mengassert frame yang dipotret

Versi lama tiga test pencarian memanggil `captureApp()` → isi query →
`captureApp()` lagi. Karena `captureApp()` memanggil `tester.pumpWidget(app)`,
frame kedua bukan hasil desain test melainkan efek samping (`State` elemen
Flutter yang kebetulan bertahan saat tree di-update). Test-test itu **lulus
hijau tanpa membuktikan klaim apa pun** — termasuk klaim README "tampil 2
catatan", yang salah: seed `seedDirtyNotes()` punya 5 catatan dan hanya
**satu** yang mengandung `belanja` (`'Belanja mingguan'`, baris 36).

Perbaikan:

1. Helper `captureFrame(tester, filename)` — memotret frame yang **sedang
   berjalan** tanpa `pumpWidget`, dan `fail()` keras bila engine tidak
   mengembalikan byte (versi lama diam-diam meninggalkan file lama yang salah).
2. Tiap test pencarian mengassert isi frame **sebelum** memotret
   (`findsOneWidget` / `findsNothing`), termasuk "empty state ADA **dan**
   daftar HILANG" — dua hal berbeda.
3. `captureSearchApp()` dihapus: **dead code** (didefinisikan, tidak pernah
   dipanggil — 1 hit `rg` di seluruh file, yaitu baris definisinya sendiri).

Bukti mesin (`sha256` 16 karakter pertama):

| PNG | Lama | Baru | Keterangan |
|---|---|---|---|
| `search_results.png` | `FF34A6B92241EAE9` | `B790671FFC706C04` | berubah — 47 KB, bukan 96 KB daftar penuh |
| `search_empty.png` | `34C356C29A8AACB3` | `2731E7BCEB63A997` | berubah |
| `search_all.png` | `4A042265F1462911` | `4A042265F1462911` | **identik** dengan `notes_list_dirty.png` — memang seharusnya: query kosong = daftar tanpa filter |

Capture ulang dua kali menghasilkan hash yang sama (determinis), jadi selisih
lama≠baru bukan non-determinisme render.

**Kalibrasi (penting, supaya temuan ini tidak dilebih-lebihkan).** PNG lama
ternyata kebetulan menampilkan hasil yang benar: `search_results.png` 48 416
byte dan `search_empty.png` 45 438 byte — jauh dari 96 078 byte milik daftar
tanpa filter — karena `pumpWidget` ulang mempertahankan `State` elemen alih-alih
membangun tree baru. Yang cacat bukan isi screenshotnya, melainkan **jaminannya**:
nol assertion berarti test itu tetap hijau bila perubahan berikutnya membuat
frame kedua memotret daftar tanpa filter. `search_all.png` yang identik dengan
`notes_list_dirty.png` justru bukan bug — query kosong memang berarti tanpa
filter.

### A.4 Grep sterilitas di dokumen ini — dijalankan ulang dengan kontrol positif

`rg` **tersedia** di mesin ini (ripgrep 16.0.0), sehingga catatan lingkungan di
`docs/grep_verification.md` ("`rg` tidak terpasang") sudah tidak berlaku.
Perintah codelab dijalankan apa adanya pada 6 Des:

```bash
# 1. presentation bebas data mentah
rg -n "Dio\(|openDatabase|getDatabasesPath|FlutterSecureStorage|SharedPreferences\.getInstance|jsonDecode" \
   lib/features/notes/presentation lib/features/posts/presentation
# -> 0 hasil

# 2. domain + core bebas framework
rg -n "import 'package:flutter|import 'package:dio|import 'package:sqflite|import 'package:firebase" \
   lib/features/notes/domain lib/features/posts/domain lib/core
# -> 0 hasil
```

"0 hasil" tidak berarti apa-apa tanpa kontrol positif, jadi keduanya diuji
silang pada 6 Des:

| Kontrol positif | Perintah | Hasil |
|---|---|---|
| Pola #1 memang bisa match di lokasi itu | `rg -n "import 'package:flutter" lib/features/notes/presentation` | **8** |
| Pola #2 memang bisa match di lokasi itu (file yang benar) | `rg -l "import 'package:(sqflite\|dio\|shared_preferences\|firebase)" lib` | **5** file, semuanya di `features/*/data/**` |

Jadi: 0 di domain/presentation **dan** 5 di data → arah panah dependensi benar,
bukan grep yang salah sasaran.

### A.5 Nomor §7 dilompati

Dokumen asli melompat dari §6 ke §8 tanpa §7. Tidak ada isi yang hilang —
§6 (AI Review) langsung diikuti §8 (Ringkasan Hasil Akhir). Nomor `7` sengaja
**tidak** dipakai untuk addendum ini agar penomoran §1–§8 tetap terbaca sebagai
sejarah; addendum ditaruh di akhir sebagai §9.

### A.6 Disclosure: output AI di §2 dan §6 adalah simulasi

§2 sudah menulis ini di baris pertamanya ("Output ini **simulasi** seolah-olah
dari AI coding assistant. Saya sengaja menyisipkan **1 halusinasi** …"), dan §6.2
juga menandai output review-nya sebagai simulasi. Yang **belum** dilakukan:
mengatakannya di README, tempat orang benar-benar membaca. Sudah ditutup di
README §Workflow → §2 Generate.

Konsekuensi yang harus diterima jujur: bug `contains()` case-sensitive tidak
"ditemukan" lewat pembacaan kode AI — bug itu ditanam, lalu dibuktikan dengan
test merah. Mekanisme verifikasinya tetap bernilai sebagai latihan; klaim
"AI menghasilkan bug ini" tidak.

### A.7 Anggaran "maks 80 baris" terlampaui dan dilaporkan salah

§5.4 melaporkan total ~65 baris (✅ < 80). Ukuran nyata 6 Des:

| Unit | Baris |
|---|---|
| `search_notes.dart` (baru) | 32 |
| `search_bar.dart` (baru) | 30 |
| segmen pencarian `notes_providers.dart` (35–80, berbatas marker `BARU`/`AKHIR BARU`) | 46 |
| kelas `_SearchResults` `notes_page.dart` (229–317) | 89 |
| integrasi `notes_page.dart` (import 9, pemakaian 95–96, `child:` 101) | 4 |
| **Total** | **≈ 201** |

Yang di bawah 80 hanya 2 file baru (62). Penyebab pembengkakan: `_SearchResults`
menulis ulang 3 cabang `AsyncValue.when` **plus dua** varian empty state
(query kosong tanpa catatan ≠ query ada tapi tak cocok) — tidak diantisipasi
prompt. Pelajaran yang dibawa ke minggu 10: batas baris harus dinyatakan **per
unit kerja** (per file/per fungsi), bukan per fitur, karena yang bisa diperiksa
hanya yang terukur.
