// Test use case SyncNotes — aturan bisnis antrean offline-first
// diuji MURNI di domain (tanpa SQLite). Logika yang diuji:
// hitung dirty → "upload" → tandai bersih hanya bila sukses.
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/usecases/sync_notes.dart';

import 'fakes.dart';

void main() {
  group('SyncNotes (domain use case)', () {
    // -------------------------------------------------------------------------
    // Test Case 1: tidak ada catatan dirty -> langsung 0, tanpa delay
    // -------------------------------------------------------------------------
    test('mengembalikan 0 dan tidak mengubah data bila tidak ada dirty',
        () async {
      final repo = FakeNoteRepository(
        items: [
          Note(
            id: 1,
            title: 'bersih',
            updatedAt: DateTime(2026, 9, 18),
          ),
        ],
      );

      final result = await SyncNotes(repo).call();

      expect(result.failure, isNull);
      expect(result.synced, 0);
      expect((await repo.countDirty()).count, 0);
    });

    // -------------------------------------------------------------------------
    // Test Case 2: antrean dirty diproses berurutan lalu ditandai bersih
    // -------------------------------------------------------------------------
    test('memproses antrean dirty dan menandai semua catatan bersih',
        () async {
      final repo = FakeNoteRepository(
        items: [
          Note(
            id: 1,
            title: 'kotor 1',
            updatedAt: DateTime(2026, 9, 19),
            dirty: true,
          ),
          Note(
            id: 2,
            title: 'bersih',
            updatedAt: DateTime(2026, 9, 18),
          ),
          Note(
            id: 3,
            title: 'kotor 2',
            updatedAt: DateTime(2026, 9, 20),
            dirty: true,
          ),
        ],
      );

      final result = await SyncNotes(repo).call();

      // 1. Kembalikan jumlah catatan yang berhasil disinkronkan
      expect(result.failure, isNull);
      expect(result.synced, 2);

      // 2. Seluruh antrean kosong setelah sync sukses
      expect((await repo.countDirty()).count, 0);
    });

    // -------------------------------------------------------------------------
    // Test Case 3: kegagalan repository diteruskan sebagai Failure
    // (Refactoring Challenge #3) — use case tidak melempar exception
    // -------------------------------------------------------------------------
    test('meneruskan failure repository tanpa melempar', () async {
      final repo = FakeNoteRepository(throwError: true);

      final result = await SyncNotes(repo).call();

      expect(result.synced, 0);
      expect(result.failure, isA<LocalFailure>());
    });
  });
}
