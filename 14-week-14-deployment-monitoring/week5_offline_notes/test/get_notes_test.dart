// Test use case GetNotes — domain diuji MURNI (tanpa SQLite, Dio,
// atau Firebase). Ini bukti nilai inti Clean Architecture: logika
// bisnis bisa diverifikasi tanpa infrastruktur apa pun.
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/usecases/get_notes.dart';

import 'fakes.dart';

void main() {
  group('GetNotes (domain use case)', () {
    // -------------------------------------------------------------------------
    // Test Case 1: meneruskan daftar dari repository (success path)
    // -------------------------------------------------------------------------
    test('meneruskan daftar dari repository', () async {
      final repo = FakeNoteRepository(
        items: [
          Note(title: 'A', updatedAt: DateTime(2026, 9, 27)),
          Note(title: 'B', updatedAt: DateTime(2026, 9, 28)),
        ],
      );

      final result = await GetNotes(repo).call();

      expect(result.failure, isNull);
      expect(result.notes.length, 2);
      expect(result.notes.first.title, 'B'); // tersortir terbaru dulu
    });

    // -------------------------------------------------------------------------
    // Test Case 2: meneruskan failure tanpa melempar (error path)
    // Refactoring #3: kegagalan dikemas Failure, bukan exception mentah
    // -------------------------------------------------------------------------
    test('meneruskan failure tanpa melempar exception', () async {
      final repo = FakeNoteRepository(throwError: true);

      final result = await GetNotes(repo).call();

      expect(result.failure, isA<LocalFailure>());
      expect(result.failure!.message, contains('db locked'));
      expect(result.notes, isEmpty);
    });
  });
}
