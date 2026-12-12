// Probe jumlah rebuild widget (Minggu 11, optimasi "rebuild berlebih").
//
// Cara kerja: Flutter mengekspos `debugOnRebuildDirtyWidget`, callback yang
// dipanggil untuk SETIAP elemen yang dibangun ulang. Kita reset penghitung
// setelah layar stabil, memicu SATU perubahan state, lalu menghitung berapa
// kali widget halaman (root) ikut dibangun ulang.
//
// Angka yang diharapkan setelah optimasi: 0. Artinya perubahan state
// provider hanya me-rebuild bagian kecil yang benar-benar memakai data itu,
// bukan seluruh halaman.
//
// Kenapa ini bukti yang lebih kuat daripada screenshot: jumlah rebuild
// adalah bilangan bulat yang bisa dibandingkan before/after, bukan kesan
// "kelihatan lebih halus".
//
// Jalankan baseline (kode sebelum optimasi) dan simpan hasilnya:
//   flutter test test/performance/rebuild_probe_test.dart `
//     --dart-define=PHASE=before
//
// Jalankan versi final:
//   flutter test test/performance/rebuild_probe_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:week5_offline_notes/ai/providers/ai_providers.dart';
import 'package:week5_offline_notes/features/chat/models/chat_message.dart';
import 'package:week5_offline_notes/features/chat/providers/chat_providers.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/presentation/providers/notes_providers.dart';
import 'package:week5_offline_notes/features/posts/domain/entities/post.dart';
import 'package:week5_offline_notes/features/posts/presentation/providers/posts_providers.dart';
import 'package:week5_offline_notes/features/settings/presentation/providers/settings_providers.dart';
import 'package:week5_offline_notes/main.dart';
import 'package:week5_offline_notes/router.dart';

import '../fakes.dart';

/// Fase pengukuran; menentukan nama file keluaran.
const String _phase = String.fromEnvironment('PHASE', defaultValue: 'after');

/// Hasil semua probe, ditulis sekali di akhir.
final Map<String, dynamic> _results = <String, dynamic>{};

/// Menghitung rebuild untuk sekumpulan nama tipe widget.
class RebuildCounter {
  RebuildCounter(this.watched);

  /// Nama `runtimeType` yang dihitung (mis. `'SettingsPage'`).
  final Set<String> watched;

  final Map<String, int> counts = <String, int>{};

  void start() {
    debugOnRebuildDirtyWidget = (element, _) {
      final name = element.widget.runtimeType.toString();
      if (watched.contains(name)) {
        counts[name] = (counts[name] ?? 0) + 1;
      }
    };
  }

  /// Nol-kan penghitung; panggil setelah layar stabil.
  void reset() => counts.clear();

  void stop() => debugOnRebuildDirtyWidget = null;

  int operator [](String name) => counts[name] ?? 0;
}

/// Notifier cache posts yang bisa "refresh" sungguhan (menambah satu item).
class _RefreshablePostsNotifier extends PostsCacheNotifier {
  @override
  Future<List<Post>> build() async => <Post>[
    const Post(id: 1, title: 'Post #1', body: 'cache awal'),
  ];

  @override
  Future<void> refresh() async {
    state = AsyncData(<Post>[
      ...state.value ?? const <Post>[],
      Post(
        id: state.value!.length + 1,
        title: 'Post baru',
        body: 'hasil refresh',
      ),
    ]);
  }
}

/// Notifier chat yang sudah berisi satu pesan (agar `clearMessages`
/// benar-benar mengubah state).
class _SeededChatNotifier extends ChatNotifier {
  @override
  List<ChatMessage> build() => <ChatMessage>[
    ChatMessage(
      role: MessageRole.user,
      content: 'Halo',
      timestamp: DateTime(2026, 12, 1, 9),
    ),
  ];
}

/// Catatan seed kecil; jumlah tidak memengaruhi jumlah rebuild.
List<Note> _seedNotes() => List<Note>.generate(
  20,
  (i) => Note(
    id: i + 1,
    title: 'Catatan ${i + 1}',
    body: 'Isi ${i + 1}',
    updatedAt: DateTime(2026, 1, 1).add(Duration(minutes: i)),
  ),
);

/// Membangun aplikasi dengan fake repository.
///
/// [withRouter] = false dipakai khusus untuk menguji identitas `GoRouter`
/// yang dibuat `MyApp` sendiri.
Widget _buildApp({String initialLocation = '/', bool withRouter = true}) {
  final prefs = FakePrefsRepository()..lastOpened = '2026-10-22T20:15:00.000';

  return ProviderScope(
    overrides: [
      prefsRepositoryProvider.overrideWithValue(prefs),
      noteRepositoryProvider.overrideWithValue(
        FakeNoteRepository(items: _seedNotes()),
      ),
      postsCacheProvider.overrideWith(_RefreshablePostsNotifier.new),
      hasApiKeyProvider.overrideWith((ref) async => true),
      chatProvider.overrideWith(_SeededChatNotifier.new),
    ],
    child: withRouter
        ? MyApp(router: createAppRouter(initialLocation: initialLocation))
        : const MyApp(),
  );
}

ProviderContainer _containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MyApp)));

void main() {
  tearDownAll(() {
    final dir = Directory('../docs/metrics');
    dir.createSync(recursive: true);
    final file = File('../docs/metrics/rebuild_$_phase.json');
    file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
        'phase': _phase,
        'recorded_at': DateTime.now().toIso8601String(),
        'probes': _results,
      }),
    );
  });

  testWidgets('SettingsPage tidak rebuild saat cache posts berubah', (
    tester,
  ) async {
    final counter = RebuildCounter({'SettingsPage'})..start();
    addTearDown(counter.stop);

    await tester.pumpWidget(_buildApp(initialLocation: '/settings'));
    await tester.pumpAndSettle();

    counter.reset();
    _containerOf(tester).read(postsCacheProvider.notifier).refresh();
    await tester.pumpAndSettle();

    _results['settings_posts_refresh'] = counter['SettingsPage'];
    expect(
      counter['SettingsPage'],
      0,
      reason:
          'Root SettingsPage tidak boleh ikut rebuild ketika hanya '
          'jumlah cache posts yang berubah.',
    );
  });

  testWidgets('NotesPage tidak rebuild saat status offline berubah', (
    tester,
  ) async {
    final counter = RebuildCounter({'NotesPage'})..start();
    addTearDown(counter.stop);

    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();

    counter.reset();
    _containerOf(tester)
        .read(forceOfflineProvider.notifier)
        .setForceOffline(true);
    await tester.pumpAndSettle();

    _results['notes_force_offline'] = counter['NotesPage'];
    expect(
      counter['NotesPage'],
      0,
      reason:
          'Root NotesPage tidak boleh ikut rebuild ketika hanya banner '
          'offline yang perlu berubah.',
    );
  });

  testWidgets('ChatPage tidak rebuild saat daftar pesan berubah', (
    tester,
  ) async {
    final counter = RebuildCounter({'ChatPage'})..start();
    addTearDown(counter.stop);

    await tester.pumpWidget(_buildApp(initialLocation: '/chat'));
    await tester.pumpAndSettle();

    counter.reset();
    _containerOf(tester).read(chatProvider.notifier).clearMessages();
    await tester.pumpAndSettle();

    _results['chat_clear_messages'] = counter['ChatPage'];
    expect(
      counter['ChatPage'],
      0,
      reason:
          'Root ChatPage (termasuk AppBar) tidak boleh ikut rebuild '
          'ketika hanya isi percakapan yang berubah.',
    );
  });

  testWidgets('GoRouter tidak dibuat ulang saat tema berubah', (tester) async {
    await tester.pumpWidget(_buildApp(withRouter: false));
    await tester.pumpAndSettle();

    GoRouter? routerBefore() =>
        tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig
            as GoRouter?;

    final before = routerBefore();
    _containerOf(tester).read(darkModeProvider.notifier).toggle();
    await tester.pumpAndSettle();
    final after = routerBefore();

    _results['router_recreated_on_theme_change'] = !identical(before, after);
    expect(
      identical(before, after),
      isTrue,
      reason:
          'GoRouter harus dibuat sekali. Membuatnya di dalam build berarti '
          'setiap perubahan tema membuang seluruh state navigasi.',
    );
  });
}
