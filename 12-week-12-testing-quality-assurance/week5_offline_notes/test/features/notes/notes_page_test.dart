// Widget test untuk NotesPage (Minggu 12).
//
// Fokus: perilaku yang terlihat user, bukan sekadar "widget bisa dirender"
// (itu sudah dicakup `test/screenshot_test.dart`). Setiap test memakai
// repository palsu — tidak ada SQLite, jaringan, atau emulator.
//
// Skenario yang dijaga:
//   1. Empty state saat belum ada catatan.
//   2. Daftar merender catatan yang ada.
//   3. Input tidak valid: judul spasi → pesan error, dialog TETAP terbuka,
//      tidak ada baris tersimpan (bug lama: dialog menutup diam-diam).
//   4. Input valid → dialog tutup dan catatan muncul.
//   5. Kegagalan simpan → pesan error tampil (bug lama: failure ditelan).
//   6. Retry setelah error baca → daftar pulih.
//   7. Regresi pencarian: query aktif + tambah catatan → hasil ikut segar
//      (bug lama: hasil pencarian basi).
//
// Jalankan:
//   flutter test test/features/notes/notes_page_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/presentation/pages/notes_page.dart';
import 'package:week5_offline_notes/features/notes/presentation/providers/notes_providers.dart';

import '../../fakes.dart';

/// Repository yang kegagalan bacanya bisa diubah saat test berjalan,
/// untuk membuktikan tombol "Coba lagi" benar-benar memulihkan halaman.
class _FlakyNoteRepository extends FakeNoteRepository {
  _FlakyNoteRepository({super.items});

  bool failReads = true;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async {
    if (failReads) {
      return (
        notes: const <Note>[],
        failure: const LocalFailure('Gagal membaca catatan (simulasi).'),
      );
    }
    return super.fetchNotes();
  }
}

/// Repository yang selalu gagal saat menyimpan, untuk menguji umpan balik
/// kegagalan di dialog. Membaca tetap normal.
class _ReadOnlyRepository extends FakeNoteRepository {
  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    return (
      note: null,
      failure: const LocalFailure('Gagal menyimpan catatan.'),
    );
  }
}

Note _note({
  int id = 1,
  String title = 'Catatan satu',
  String body = 'Isi catatan',
  bool dirty = false,
}) {
  return Note(
    id: id,
    title: title,
    body: body,
    updatedAt: DateTime(2026, 1, 1, 9),
    dirty: dirty,
  );
}

/// Aplikasi uji: router minimal agar `context.push` di halaman tetap valid.
Widget _buildApp(FakeNoteRepository repository) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const NotesPage()),
      GoRoute(
        path: '/note/:id',
        builder: (context, state) =>
            Scaffold(body: Text('Detail ${state.pathParameters['id']}')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [noteRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp.router(
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      routerConfig: router,
    ),
  );
}

void main() {
  testWidgets('empty state tampil saat belum ada catatan', (tester) async {
    await tester.pumpWidget(_buildApp(FakeNoteRepository()));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada catatan'), findsOneWidget);
    expect(find.text('Tekan + untuk membuat catatan pertama'), findsOneWidget);
  });

  testWidgets('daftar merender judul catatan yang tersimpan', (tester) async {
    await tester.pumpWidget(
      _buildApp(FakeNoteRepository(items: [_note(title: 'Rapat tim')])),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rapat tim'), findsOneWidget);
    expect(find.text('Isi catatan'), findsOneWidget);
    expect(find.text('Belum ada catatan'), findsNothing);
  });

  testWidgets('judul spasi ditolak: pesan error, dialog terbuka, tidak '
      'menyimpan', (tester) async {
    final repo = FakeNoteRepository();
    await tester.pumpWidget(_buildApp(repo));
    await tester.pumpAndSettle();

    // Finder sengaja tidak memakai Key agar test ini juga bisa dijalankan
    // pada kode pra-perbaikan (Week 11) dan gagal karena PERILAKU, bukan
    // karena widget tidak ditemukan.
    await tester.tap(find.byTooltip('Tambah Catatan'));
    await tester.pumpAndSettle();
    expect(find.text('Catatan baru'), findsOneWidget);

    await tester.enterText(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Judul catatan',
      ),
      '   ',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();

    // Assert: pesan tampil, dialog masih ada, repository tetap kosong.
    expect(find.text('Judul tidak boleh kosong'), findsOneWidget);
    expect(find.text('Catatan baru'), findsOneWidget);
    expect(repo.items, isEmpty);
  });

  testWidgets('input valid menyimpan lalu menutup dialog', (tester) async {
    final repo = FakeNoteRepository();
    await tester.pumpWidget(_buildApp(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add-note-fab')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('note-title-field')),
      '  Belajar testing  ',
    );
    await tester.enterText(
      find.byKey(const Key('note-body-field')),
      'Bab widget test',
    );
    await tester.tap(find.byKey(const Key('save-note-button')));
    await tester.pumpAndSettle();

    expect(find.text('Catatan baru'), findsNothing);
    expect(find.text('Belajar testing'), findsOneWidget);
    expect(find.text('Bab widget test'), findsOneWidget);
    expect(repo.items.single.title, 'Belajar testing');
  });

  testWidgets('kegagalan simpan menampilkan pesan, dialog tetap terbuka', (
    tester,
  ) async {
    await tester.pumpWidget(_buildApp(_ReadOnlyRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add-note-fab')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('note-title-field')),
      'Catatan gagal',
    );
    await tester.tap(find.byKey(const Key('save-note-button')));
    await tester.pumpAndSettle();

    expect(find.text('Gagal menyimpan catatan.'), findsOneWidget);
    expect(find.text('Catatan baru'), findsOneWidget);
  });

  testWidgets('Coba lagi memulihkan halaman setelah error baca', (
    tester,
  ) async {
    final repo = _FlakyNoteRepository(items: [_note(title: 'Pulih kembali')]);
    await tester.pumpWidget(_buildApp(repo));
    await tester.pumpAndSettle();

    expect(find.text('Gagal membaca catatan (simulasi).'), findsOneWidget);

    repo.failReads = false;
    await tester.tap(find.widgetWithText(FilledButton, 'Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Pulih kembali'), findsOneWidget);
    expect(find.text('Gagal membaca catatan (simulasi).'), findsNothing);
  });

  testWidgets('hasil pencarian ikut segar setelah catatan ditambahkan', (
    tester,
  ) async {
    final repo = FakeNoteRepository(items: [_note(title: 'Catatan satu')]);
    await tester.pumpWidget(_buildApp(repo));
    await tester.pumpAndSettle();

    // Query aktif yang belum punya hasil.
    await tester.enterText(
      find.byKey(const Key('search-note-field')),
      'belajar',
    );
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada catatan yang cocok'), findsOneWidget);

    // Tambah catatan yang cocok dengan query aktif.
    await tester.tap(find.byKey(const Key('add-note-fab')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('note-title-field')),
      'Belajar Flutter',
    );
    await tester.tap(find.byKey(const Key('save-note-button')));
    await tester.pumpAndSettle();

    // Assert: hasil lama tidak boleh tertinggal.
    expect(find.text('Belajar Flutter'), findsOneWidget);
    expect(find.text('Tidak ada catatan yang cocok'), findsNothing);
  });

  testWidgets('mengetuk catatan membuka halaman detail', (tester) async {
    await tester.pumpWidget(
      _buildApp(FakeNoteRepository(items: [_note(id: 7, title: 'Buka saya')])),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buka saya'));
    await tester.pumpAndSettle();

    expect(find.text('Detail 7'), findsOneWidget);
  });
}
