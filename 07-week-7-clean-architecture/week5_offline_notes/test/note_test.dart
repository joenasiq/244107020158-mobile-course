import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/data/models/note_model.dart';
import 'package:week5_offline_notes/features/notes/presentation/providers/notes_providers.dart';

import 'fakes.dart';

void main() {
  group('NoteModel (data layer)', () {
    // -------------------------------------------------------------------------
    // Test Case 1: fromMap aman terhadap field yang hilang
    // (mapping kini hanya hidup di NoteModel — entity Note murni)
    // -------------------------------------------------------------------------
    test('fromMap harus mengembalikan fallback aman saat field map hilang',
        () {
      // 1. Hanya title yang tersedia; id, body, updated_at, dirty hilang
      final note = NoteModel.fromMap({'title': 'Belanja'});

      // 2. Field tersedia ter-mapping dengan benar
      expect(note.title, 'Belanja');

      // 3. Field hilang terisi nilai fallback aman (tidak crash)
      expect(note.id, isNull);
      expect(note.body, '');
      expect(note.dirty, isFalse);
    });

    // -------------------------------------------------------------------------
    // Test Case 2: flag dirty bertahan pada serialisasi
    // -------------------------------------------------------------------------
    test('flag dirty harus bertahan setelah toMap lalu fromMap', () {
      final note = NoteModel(
        title: 'a',
        updatedAt: DateTime(2026, 9, 18),
        dirty: true,
      );

      final restored = NoteModel.fromMap(note.toMap());

      expect(restored.dirty, isTrue);
      expect(restored.title, 'a');
      expect(restored.updatedAt, DateTime(2026, 9, 18));
    });

    // -------------------------------------------------------------------------
    // Test Case 3: toEntity menghasilkan entity domain murni
    // -------------------------------------------------------------------------
    test('toEntity mengembalikan Note domain dengan field sama', () {
      final model = NoteModel(
        id: 7,
        title: 'uji',
        body: 'isi',
        updatedAt: DateTime(2026, 10, 27, 8, 0),
        dirty: true,
      );
      final entity = model.toEntity();

      // Entity hasil konversi adalah Note murni (bukan NoteModel)
      expect(entity, isA<Note>());
      expect(entity.runtimeType, Note);
      expect(entity.id, 7);
      expect(entity.title, 'uji');
      expect(entity.body, 'isi');
      expect(entity.dirty, isTrue);
    });
  });

  group('notesProvider dengan repository palsu', () {
    // -------------------------------------------------------------------------
    // Test Case 4: provider sukses dengan repository palsu
    // -------------------------------------------------------------------------
    test('provider mengembalikan data saat repository palsu sukses',
        () async {
      // 1. ProviderContainer terisolasi dengan override repository palsu
      final container = ProviderContainer(
        overrides: [
          noteRepositoryProvider.overrideWithValue(
            FakeNoteRepository(
              items: [Note(title: 'Tes', updatedAt: DateTime.now())],
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      // 2. Membaca future provider hingga selesai
      final notes = await container.read(notesProvider.future);

      // 3. Verifikasi isi data
      expect(notes.length, 1);
      expect(notes.first.title, 'Tes');
    });

    // -------------------------------------------------------------------------
    // Test Case 5: provider error dengan repository palsu
    // Refactoring #3: failure ramah (bukan exception mentah) mencapai UI
    // -------------------------------------------------------------------------
    test(
        'provider menghasilkan AsyncError berisi Failure saat '
        'repository palsu gagal', () async {
      // 1. Override repository palsu yang selalu gagal
      final container = ProviderContainer(
        overrides: [
          noteRepositoryProvider.overrideWithValue(
            FakeNoteRepository(throwError: true),
          ),
        ],
      );
      addTearDown(container.dispose);

      // 2. Provider melempar Failure (pesan ramah) — bukan exception mentah
      await expectLater(
        container.read(notesProvider.future),
        throwsA(isA<LocalFailure>()),
      );
    });
  });
}
