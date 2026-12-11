// Fake repository untuk test — tanpa SQLite, SharedPreferences, Dio,
// atau Firebase sungguhan.
//
// Bukti Liskov Substitution (prinsip SOLID L): fake MENGIMPLEMENTASIKAN
// interface domain (bukan extends kelas konkret lama), sehingga bisa
// menggantikan NoteRepositoryImpl di mana pun tanpa merusak perilaku.
import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:week5_offline_notes/features/posts/domain/entities/post.dart';
import 'package:week5_offline_notes/features/posts/domain/repositories/post_repository.dart';
import 'package:week5_offline_notes/features/settings/domain/repositories/prefs_repository.dart';

/// Fake [NoteRepository] dengan state di memori.
class FakeNoteRepository implements NoteRepository {
  FakeNoteRepository({
    this.items = const [],
    this.throwError = false,
    this.fetchDelay,
  });

  List<Note> items;
  final bool throwError;

  /// Jeda simulasi untuk menguji state loading.
  final Duration? fetchDelay;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async {
    if (fetchDelay != null) {
      await Future.delayed(fetchDelay!);
    }
    if (throwError) {
      return (
        notes: const <Note>[],
        failure: LocalFailure(
          'Gagal membaca catatan dari penyimpanan lokal. (db locked, simulasi)',
        ),
      );
    }
    return (
      notes: [...items]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)),
      failure: null,
    );
  }

  @override
  Future<({Note? note, Failure? failure})> fetchNote(int id) async {
    return (
      note: items.where((note) => note.id == id).firstOrNull,
      failure: null,
    );
  }

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    final note = Note(
      id: (items.isEmpty ? 1 : (items.last.id ?? 0) + 1),
      title: title,
      body: body,
      updatedAt: DateTime.now(),
      dirty: true,
    );
    items = [...items, note];
    return (note: note, failure: null);
  }

  @override
  Future<({Failure? failure})> deleteNote(int id) async {
    items = items.where((note) => note.id != id).toList();
    return (failure: null);
  }

  @override
  Future<({int count, Failure? failure})> countDirty() async {
    if (throwError) {
      return (
        count: 0,
        failure: LocalFailure(
          'Gagal membaca catatan dari penyimpanan lokal. (db locked, simulasi)',
        ),
      );
    }
    return (count: items.where((note) => note.dirty).length, failure: null);
  }

  @override
  Future<({Failure? failure})> markAllSynced() async {
    items = [
      for (final note in items)
        Note(
          id: note.id,
          title: note.title,
          body: note.body,
          updatedAt: note.updatedAt,
          dirty: false,
        ),
    ];
    return (failure: null);
  }
}

/// Fake [PostRepository] dengan state di memori.
class FakePostRepository implements PostRepository {
  FakePostRepository({
    this.cached = const [],
    this.remote = const [],
    this.failRemote = false,
  });

  List<Post> cached;
  final List<Post> remote;
  final bool failRemote;

  int refreshCallCount = 0;

  @override
  Future<({List<Post> posts, Failure? failure})> loadCacheFirst({
    required bool online,
  }) async {
    // Simulasi refresh background: bila online, "cache" diisi remote.
    if (online && !failRemote) {
      cached = [...remote];
    }
    return (posts: [...cached], failure: null);
  }

  @override
  Future<({List<Post> posts, Failure? failure})> refresh() async {
    refreshCallCount++;
    if (failRemote) {
      return (
        posts: const <Post>[],
        failure: const NetworkFailure('offline (simulasi)'),
      );
    }
    cached = [...remote];
    return (posts: [...remote], failure: null);
  }
}

/// Fake [PrefsRepository] dengan state di memori.
class FakePrefsRepository implements PrefsRepository {
  bool darkMode = false;
  String? lastOpened;

  @override
  Future<bool> getDarkMode() async => darkMode;

  @override
  Future<void> setDarkMode(bool value) async => darkMode = value;

  @override
  Future<String?> getLastOpened() async => lastOpened;

  @override
  Future<void> markOpenedNow() async {
    lastOpened = DateTime.now().toIso8601String();
  }
}
