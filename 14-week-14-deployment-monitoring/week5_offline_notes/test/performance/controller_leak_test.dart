// Bukti kebocoran `TextEditingController` (Minggu 11).
//
// Masalah yang dibuktikan: dialog "Catatan baru" membuat dua
// `TextEditingController` setiap kali dibuka, tetapi tidak pernah
// memanggil `dispose()`. Ini kebocoran yang tidak terlihat di UI dan
// tidak tertangkap screenshot.
//
// Cara membuktikan tanpa asumsi:
// Flutter men-dispatch event pembuatan/penghapusan objek lewat
// `FlutterMemoryAllocations` (aktif di mode debug). Kita hitung berapa
// `TextEditingController` dibuat dan berapa yang di-dispose selama
// dialog dibuka-tutup 5x.
//
//   selisih = dibuat - di-dispose
//
// Selisih 0 berarti setiap controller yang dibuat ikut dibersihkan.
//
// Kenapa tidak memakai leak_tracker saja: leak_tracker melaporkan objek
// yang tidak di-dispose TETAPI masih hidup setelah GC. Controller yang
// referensinya sudah hilang akan di-GC, sehingga "lupa dispose" lolos
// tanpa jejak. Menghitung pasangan created/disposed menangkapnya
// secara pasti, tanpa bergantung pada waktu GC.
//
// Jalankan baseline (kode sebelum perbaikan):
//   flutter test test/performance/controller_leak_test.dart `
//     --dart-define=PHASE=before
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/ai/providers/ai_providers.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/presentation/providers/notes_providers.dart';
import 'package:week5_offline_notes/features/posts/domain/entities/post.dart';
import 'package:week5_offline_notes/features/posts/presentation/providers/posts_providers.dart';
import 'package:week5_offline_notes/features/settings/presentation/providers/settings_providers.dart';
import 'package:week5_offline_notes/main.dart';
import 'package:week5_offline_notes/router.dart';

import '../fakes.dart';

const String _phase = String.fromEnvironment('PHASE', defaultValue: 'after');

/// Menghitung siklus hidup `TextEditingController` yang dibuat aplikasi.
class ControllerLifecycleProbe {
  int created = 0;
  int disposed = 0;

  void start() => FlutterMemoryAllocations.instance.addListener(_onEvent);

  void stop() => FlutterMemoryAllocations.instance.removeListener(_onEvent);

  void reset() {
    created = 0;
    disposed = 0;
  }

  void _onEvent(ObjectEvent event) {
    // `className` yang di-dispatch Flutter adalah 'ChangeNotifier' (kelas
    // dasar), jadi penyaringan memakai tipe runtime objek yang sebenarnya.
    if (event.object.runtimeType.toString() != 'TextEditingController') {
      return;
    }
    if (event is ObjectCreated) {
      created++;
    } else if (event is ObjectDisposed) {
      disposed++;
    }
  }

  int get leaked => created - disposed;
}

List<Note> _seedNotes() => List<Note>.generate(
  5,
  (i) => Note(
    id: i + 1,
    title: 'Catatan ${i + 1}',
    body: 'Isi ${i + 1}',
    updatedAt: DateTime(2026, 1, 1).add(Duration(minutes: i)),
  ),
);

Widget _buildApp() {
  final prefs = FakePrefsRepository()..lastOpened = '2026-10-22T20:15:00.000';

  return ProviderScope(
    overrides: [
      prefsRepositoryProvider.overrideWithValue(prefs),
      noteRepositoryProvider.overrideWithValue(
        FakeNoteRepository(items: _seedNotes()),
      ),
      postsCacheProvider.overrideWith(() => _EmptyPostsNotifier()),
      hasApiKeyProvider.overrideWith((ref) async => false),
    ],
    child: MyApp(router: createAppRouter()),
  );
}

class _EmptyPostsNotifier extends PostsCacheNotifier {
  @override
  Future<List<Post>> build() async => const <Post>[];
}

void main() {
  testWidgets(
    'dialog tambah catatan tidak meninggalkan TextEditingController',
    (tester) async {
      final probe = ControllerLifecycleProbe()..start();
      addTearDown(probe.stop);

      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();

      // Hitung hanya controller yang lahir dari dialog.
      probe.reset();

      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byTooltip('Tambah Catatan'));
        await tester.pumpAndSettle();

        final cancel = find.text('Batal');
        expect(cancel, findsOneWidget, reason: 'Dialog harus terbuka.');
        await tester.tap(cancel);
        await tester.pumpAndSettle();
      }

      final dir = Directory('../docs/metrics');
      dir.createSync(recursive: true);
      File('../docs/metrics/controller_leak_$_phase.json').writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
          'phase': _phase,
          'recorded_at': DateTime.now().toIso8601String(),
          'dialog_cycles': 5,
          'controllers_created': probe.created,
          'controllers_disposed': probe.disposed,
          'leaked': probe.leaked,
        }),
      );

      expect(
        probe.created,
        greaterThan(0),
        reason: 'Probe harus melihat controller.',
      );
      expect(
        probe.leaked,
        0,
        reason:
            'Setiap TextEditingController yang dibuat dialog harus '
            'di-dispose saat dialog ditutup.',
      );
    },
  );
}
