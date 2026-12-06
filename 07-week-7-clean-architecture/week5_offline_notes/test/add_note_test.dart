// Test PR feat/notes-validation (review minggu 8).
//
// Siklus debug yang tercatat:
//  1. Test "judul kosong/spasi" ditulis TERLEBIH DAHULU terhadap API
//     lama (NotesNotifier.addNote: Future<void>) dan MERAH:
//     `Expected: empty / Actual: [Instance of 'Note']` — bukti bug
//     aturan validasi hanya ada di widget dan silent.
//  2. Aturan dipindah ke use case AddNote (domain murni).
//  3. File ini disusul (assertion hasil Failure + group use case) dan
//     hijau — test yang sama, sekarang mengunci perilaku benar.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/usecases/add_note.dart';
import 'package:week5_offline_notes/features/notes/presentation/providers/notes_providers.dart';

import 'fakes.dart';

void main() {
  group('AddNote (use case — domain murni, tanpa Flutter)', () {
    test('judul valid disimpan dan mulai dalam keadaan dirty', () async {
      final repo = FakeNoteRepository();

      final result = await AddNote(repo)(title: 'Belanja', body: 'Susu');

      expect(result.failure, isNull);
      expect(result.note, isNotNull);
      expect(result.note!.title, 'Belanja');
      expect(result.note!.dirty, isTrue);
      expect(repo.items, hasLength(1));
    });

    test(
      'judul kosong ditolak dengan ValidationFailure, tidak disimpan',
      () async {
        final repo = FakeNoteRepository();

        final result = await AddNote(repo)(title: '');

        expect(
          result.failure,
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'Judul catatan tidak boleh kosong.',
          ),
        );
        expect(result.note, isNull);
        expect(repo.items, isEmpty);
      },
    );

    test('judul hanya spasi ditolak seperti judul kosong', () async {
      final result = await AddNote(FakeNoteRepository())(title: '   ');

      expect(result.failure, isA<ValidationFailure>());
    });

    test('judul dan isi di-trim sebelum sampai ke repository', () async {
      final repo = FakeNoteRepository();

      await AddNote(repo)(title: '  Belanja  ', body: '  susu  ');

      expect(repo.items.single.title, 'Belanja');
      expect(repo.items.single.body, 'susu');
    });
  });

  group('NotesNotifier.addNote (presentation)', () {
    ProviderContainer containerWith(FakeNoteRepository repo) {
      final container = ProviderContainer(
        overrides: [noteRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('judul valid: mengembalikan null dan daftar bertambah', () async {
      final repo = FakeNoteRepository();
      final container = containerWith(repo);

      final failure = await container
          .read(notesProvider.notifier)
          .addNote(title: 'Belanja', body: 'Susu, telur');

      expect(failure, isNull);
      expect(repo.items, hasLength(1));
      // Provider di-invalidate: state baru harus memuat catatan tsb.
      final notes = await container.read(notesProvider.future);
      expect(notes.single.title, 'Belanja');
    });

    test('judul kosong: mengembalikan Failure dan TIDAK menyimpan', () async {
      final repo = FakeNoteRepository();
      final container = containerWith(repo);

      final failure = await container
          .read(notesProvider.notifier)
          .addNote(title: '');

      expect(failure, isA<ValidationFailure>());
      expect(repo.items, isEmpty);
    });

    test(
      'judul hanya spasi: mengembalikan Failure dan TIDAK menyimpan',
      () async {
        final repo = FakeNoteRepository();
        final container = containerWith(repo);

        final failure = await container
            .read(notesProvider.notifier)
            .addNote(title: '   ');

        expect(failure, isA<ValidationFailure>());
        expect(repo.items, isEmpty);
      },
    );
  });
}
