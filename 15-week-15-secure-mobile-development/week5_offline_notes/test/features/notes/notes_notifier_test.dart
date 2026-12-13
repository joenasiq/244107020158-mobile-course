// Unit test untuk NotesNotifier (Minggu 12).
//
// Menguji logika notifier tanpa widget dan tanpa SQLite: repository
// diganti fake di memori. Tiga perilaku yang dijaga di sini adalah hasil
// temuan QA:
//
//   1. Judul kosong harus ditolak (bukan diam-diam disimpan).
//   2. Kegagalan repository harus dilempar ke pemanggil (bukan ditelan),
//      supaya UI bisa menampilkan pesan.
//   3. Hasil pencarian harus ikut segar setelah tambah/hapus catatan
//      saat query sedang aktif.
//
// Jalankan:
//   flutter test test/features/notes/notes_notifier_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:week5_offline_notes/features/notes/presentation/providers/notes_providers.dart';

import '../../fakes.dart';

/// Fake yang selalu gagal saat menulis, untuk membuktikan failure tidak
/// ditelan. Membaca tetap memakai perilaku [FakeNoteRepository].
class _WriteFailRepository extends FakeNoteRepository {
  _WriteFailRepository({super.items});

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    return (
      note: null,
      failure: const LocalFailure(
        'Gagal menyimpan catatan ke penyimpanan lokal.',
      ),
    );
  }

  @override
  Future<({Failure? failure})> deleteNote(int id) async {
    return (failure: const LocalFailure('Gagal menghapus catatan.'));
  }
}

/// Container terisolasi dengan repository palsu.
ProviderContainer _container(NoteRepository repository) {
  final container = ProviderContainer(
    overrides: [noteRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  return container;
}

List<Note> _seedNotes() => [
  Note(
    id: 1,
    title: 'Catatan satu',
    body: 'Isi satu',
    updatedAt: DateTime(2026, 1, 1, 9),
  ),
  Note(
    id: 2,
    title: 'Catatan dua',
    body: 'Isi dua',
    updatedAt: DateTime(2026, 1, 1, 8),
  ),
];

void main() {
  group('addNote', () {
    test('menyimpan catatan lalu menyegarkan daftar', () async {
      // Arrange
      final repo = FakeNoteRepository();
      final container = _container(repo);
      await container.read(notesProvider.future);

      // Act
      await container
          .read(notesProvider.notifier)
          .addNote(title: '  Belajar Flutter  ', body: '  Bab testing  ');
      final notes = await container.read(notesProvider.future);

      // Assert
      expect(notes.map((note) => note.title), contains('Belajar Flutter'));
      expect(notes.single.body, 'Bab testing');
      expect(notes.single.dirty, isTrue, reason: 'Catatan baru harus dirty.');
    });

    test('menolak judul yang hanya berisi spasi', () async {
      final repo = FakeNoteRepository();
      final container = _container(repo);
      await container.read(notesProvider.future);

      await expectLater(
        container.read(notesProvider.notifier).addNote(title: '   '),
        throwsA(isA<LocalFailure>()),
      );
      expect(repo.items, isEmpty, reason: 'Tidak boleh ada baris tersimpan.');
    });

    test('melempar failure saat repository gagal menyimpan', () async {
      final repo = _WriteFailRepository();
      final container = _container(repo);
      await container.read(notesProvider.future);

      await expectLater(
        container.read(notesProvider.notifier).addNote(title: 'Catatan baru'),
        throwsA(
          isA<LocalFailure>().having(
            (failure) => failure.message,
            'message',
            contains('Gagal menyimpan'),
          ),
        ),
      );
    });
  });

  group('deleteNote', () {
    test('menghapus catatan dari daftar', () async {
      final repo = FakeNoteRepository(items: _seedNotes());
      final container = _container(repo);
      await container.read(notesProvider.future);

      await container.read(notesProvider.notifier).deleteNote(1);
      final notes = await container.read(notesProvider.future);

      expect(notes.map((note) => note.id), isNot(contains(1)));
      expect(notes, hasLength(1));
    });

    test('melempar failure saat repository gagal menghapus', () async {
      final repo = _WriteFailRepository(items: _seedNotes());
      final container = _container(repo);
      await container.read(notesProvider.future);

      await expectLater(
        container.read(notesProvider.notifier).deleteNote(1),
        throwsA(isA<LocalFailure>()),
      );
    });
  });

  group('hasil pencarian saat query aktif', () {
    test('ikut menyegar setelah catatan ditambahkan', () async {
      // Arrange: query aktif dan belum ada yang cocok.
      final repo = FakeNoteRepository(items: _seedNotes());
      final container = _container(repo);
      await container.read(notesProvider.future);
      container.read(searchQueryProvider.notifier).setQuery('belajar');
      expect(await container.read(searchedNotesProvider.future), isEmpty);

      // Act
      await container
          .read(notesProvider.notifier)
          .addNote(title: 'Belajar Flutter');
      await container.read(notesProvider.future);
      final results = await container.read(searchedNotesProvider.future);

      // Assert: hasil lama tidak boleh tertinggal.
      expect(results.map((note) => note.title), contains('Belajar Flutter'));
    });

    test('ikut menyegar setelah catatan dihapus', () async {
      // Arrange: query aktif dengan dua hasil.
      final repo = FakeNoteRepository(items: _seedNotes());
      final container = _container(repo);
      await container.read(notesProvider.future);
      container.read(searchQueryProvider.notifier).setQuery('catatan');
      expect(await container.read(searchedNotesProvider.future), hasLength(2));

      // Act
      await container.read(notesProvider.notifier).deleteNote(1);
      await container.read(notesProvider.future);
      final results = await container.read(searchedNotesProvider.future);

      // Assert
      expect(results, hasLength(1));
      expect(results.map((note) => note.id), isNot(contains(1)));
    });
  });
}
