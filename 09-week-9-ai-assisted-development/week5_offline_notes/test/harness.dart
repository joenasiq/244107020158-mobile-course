// Harness bersama untuk test UI project `week5_offline_notes`.
//
// Kenapa file terpisah? Wiring aplikasi (ProviderScope + override fake +
// GoRouter) dulu hidup di dalam test/screenshot_test.dart. Test non-screenshot
// yang butuh aplikasi yang sama terpaksa menyalin wiring itu — dan salinan
// yang berbeda dari aslinya adalah cara test jadi tidak membuktikan hal yang
// sama dengan yang dilihat pengguna. Fungsi di file ini dipakai oleh:
//   * test/screenshot_test.dart      (menulis PNG ke ../screenshots/)
//   * test/search_widget_test.dart   (assertion murni, tanpa efek samping)
//
// Deterministik: tidak ada SQLite sungguhan, tidak ada jaringan, tidak ada
// Firebase. Semua data masuk lewat override repository.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/presentation/providers/notes_providers.dart';
import 'package:week5_offline_notes/features/posts/domain/entities/post.dart';
import 'package:week5_offline_notes/features/posts/presentation/providers/posts_providers.dart';
import 'package:week5_offline_notes/features/settings/presentation/providers/settings_providers.dart';
import 'package:week5_offline_notes/main.dart';
import 'package:week5_offline_notes/router.dart';

import 'fakes.dart';

/// Fake `forceOffline` dengan nilai awal tetap (agar test deterministik).
///
/// Notifier asli membaca/tulis SharedPreferences; di test nilainya harus
/// bisa dipaksa tanpa menyentuh disk.
class TestForceOfflineNotifier extends ForceOfflineNotifier {
  TestForceOfflineNotifier(this._initial);

  final bool _initial;

  @override
  bool build() => _initial;
}

/// Fake cache posts: langsung mengembalikan seed tanpa menyentuh
/// jaringan atau database.
class StaticPostsCacheNotifier extends PostsCacheNotifier {
  StaticPostsCacheNotifier(this._posts);

  final List<Post> _posts;

  @override
  Future<List<Post>> build() async => _posts;

  @override
  Future<void> refresh() async {}
}

/// Membangun aplikasi utuh ([MyApp] + GoRouter) dengan fake repository.
///
/// [wrap] dipakai oleh screenshot test untuk menyisipkan `RepaintBoundary`;
/// widget test biasa membiarkannya null supaya tree tetap sesederhana mungkin.
Widget buildTestApp({
  required List<Note> notes,
  List<Post> posts = const <Post>[],
  bool darkMode = false,
  bool forceOffline = false,
  Duration? fetchDelay,
  bool throwError = false,
  String initialLocation = '/',
  Widget Function(Widget child)? wrap,
}) {
  final prefs = FakePrefsRepository()
    ..darkMode = darkMode
    ..lastOpened = '2026-10-22T20:15:00.000';

  final app = MyApp(router: createAppRouter(initialLocation: initialLocation));

  return ProviderScope(
    overrides: [
      prefsRepositoryProvider.overrideWithValue(prefs),
      noteRepositoryProvider.overrideWithValue(
        FakeNoteRepository(
          items: notes,
          fetchDelay: fetchDelay,
          throwError: throwError,
        ),
      ),
      forceOfflineProvider.overrideWith(
        () => TestForceOfflineNotifier(forceOffline),
      ),
      postsCacheProvider.overrideWith(() => StaticPostsCacheNotifier(posts)),
    ],
    child: wrap == null ? app : wrap(app),
  );
}
