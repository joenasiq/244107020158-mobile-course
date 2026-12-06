// Test pencarian judul notes — minggu 9 (AI-assisted development).
//
// Test ini membuktikan:
// 1. Use case SearchNotes bekerja dengan benar (case-insensitive)
// 2. Kode AI awal memiliki halusinasi (case-sensitive) yang sudah diperbaiki
// 3. Query kosong mengembalikan semua catatan
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/usecases/search_notes.dart';

import 'fakes.dart';

void main() {
  group('SearchNotes (AI-assisted, minggu 9)', () {
    // ========================================================================
    // Test Case 1: pencarian case-insensitive (perbaikan halusinasi AI)
    // ========================================================================
    test('pencarian case-insensitive: huruf besar/kecil diabaikan', () async {
      // AI awalnya lupa case-insensitive -> bug!
      // Perbaikan: gunakan toLowerCase() di keduanya.
      final repo = FakeNoteRepository(
        items: [
          Note(title: 'Belanja Bulanan', updatedAt: DateTime.now()),
          Note(title: 'Rapat Tim', updatedAt: DateTime.now()),
          Note(title: 'belanja mingguan', updatedAt: DateTime.now()),
        ],
      );

      // Query huruf kecil
      final result1 = await SearchNotes(repo).call('belanja');
      expect(result1.notes.length, 2);
      expect(
        result1.notes.map((n) => n.title).toList(),
        containsAll(['Belanja Bulanan', 'belanja mingguan']),
      );

      // Query huruf besar
      final result2 = await SearchNotes(repo).call('BELANJA');
      expect(result2.notes.length, 2);
    });

    // ========================================================================
    // Test Case 2: pencarian dengan query yang cocok
    // ========================================================================
    test('pencarian dengan query yang cocok', () async {
      final repo = FakeNoteRepository(
        items: [
          Note(title: 'Belanja', updatedAt: DateTime.now()),
          Note(title: 'Rapat', updatedAt: DateTime.now()),
        ],
      );

      final result = await SearchNotes(repo).call('Belanja');
      expect(result.notes.length, 1);
      expect(result.notes.first.title, 'Belanja');
    });

    // ========================================================================
    // Test Case 3: pencarian dengan query kosong
    // ========================================================================
    test('pencarian dengan query kosong mengembalikan semua catatan', () async {
      final repo = FakeNoteRepository(
        items: [
          Note(title: 'Belanja', updatedAt: DateTime.now()),
          Note(title: 'Rapat', updatedAt: DateTime.now()),
        ],
      );

      final result = await SearchNotes(repo).call('');
      expect(result.notes.length, 2);
    });

    // ========================================================================
    // Test Case 4: pencarian tanpa hasil
    // ========================================================================
    test('pencarian tanpa hasil mengembalikan daftar kosong', () async {
      final repo = FakeNoteRepository(
        items: [Note(title: 'Belanja', updatedAt: DateTime.now())],
      );

      final result = await SearchNotes(repo).call('zzz-tidak-ada');
      expect(result.notes, isEmpty);
      expect(result.failure, isNull);
    });

    // ========================================================================
    // Test Case 5: pencarian gagal (repository gagal)
    // ========================================================================
    test('pencarian gagal bila repository gagal', () async {
      final repo = FakeNoteRepository(throwError: true);

      final result = await SearchNotes(repo).call('belanja');
      expect(result.notes, isEmpty);
      expect(result.failure, isA<LocalFailure>());
    });
  });
}
