// Test telemetry (Minggu 14).
//
// Fokus: membuktikan batas data, bukan sekadar "fungsi terpanggil".
//
//   1. Menyimpan catatan mengirim TEPAT satu event `note_saved`.
//   2. Parameter yang terkirim hanya `screen_name` — judul dan isi catatan
//      TIDAK ikut (assertion negatif, bukan sekadar "tidak error").
//   3. Penyimpanan gagal → tidak ada event (angka dashboard harus berarti
//      "tersimpan", bukan "tombol ditekan").
//   4. `NoopTelemetry` benar-benar tidak melakukan apa pun dan tidak
//      melempar, sehingga aplikasi aman tanpa Firebase.
//   5. Provider default adalah Noop → test lain tidak pernah menyentuh
//      platform channel Firebase.
//
// Jalankan:
//   flutter test test/telemetry/telemetry_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/core/telemetry.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/presentation/pages/notes_page.dart';
import 'package:week5_offline_notes/features/notes/presentation/providers/notes_providers.dart';

import '../fakes.dart';

/// Sink telemetry yang merekam panggilan, agar bisa diperiksa test.
class _RecordingTelemetry implements Telemetry {
  final List<({String name, Map<String, Object>? parameters})> events = [];
  final List<({Object error, bool fatal, String? reason})> errors = [];

  @override
  Future<void> logEvent(String name, [Map<String, Object>? parameters]) async {
    events.add((name: name, parameters: parameters));
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
    String? reason,
  }) async {
    errors.add((error: error, fatal: fatal, reason: reason));
  }
}

/// Repository yang selalu gagal menyimpan.
class _FailingRepository extends FakeNoteRepository {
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

Widget _buildApp(FakeNoteRepository repository, Telemetry telemetry) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const NotesPage()),
    ],
  );

  return ProviderScope(
    overrides: [
      noteRepositoryProvider.overrideWithValue(repository),
      telemetryProvider.overrideWithValue(telemetry),
    ],
    child: MaterialApp.router(
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      routerConfig: router,
    ),
  );
}

Future<void> _isiDanSimpan(
  WidgetTester tester, {
  required String title,
  required String body,
}) async {
  await tester.tap(find.byKey(const Key('add-note-fab')));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('note-title-field')), title);
  await tester.enterText(find.byKey(const Key('note-body-field')), body);
  await tester.tap(find.byKey(const Key('save-note-button')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menyimpan catatan mengirim tepat satu event note_saved', (
    tester,
  ) async {
    final sink = _RecordingTelemetry();
    await tester.pumpWidget(_buildApp(FakeNoteRepository(), sink));
    await tester.pumpAndSettle();

    await _isiDanSimpan(tester, title: 'Rapat tim', body: 'Agenda Q1');

    expect(sink.events, hasLength(1));
    expect(sink.events.single.name, kEventNoteSaved);
    expect(sink.events.single.parameters, {kParamScreenName: kScreenNotes});
  });

  testWidgets('judul dan isi catatan TIDAK ikut terkirim ke telemetry', (
    tester,
  ) async {
    final sink = _RecordingTelemetry();
    await tester.pumpWidget(_buildApp(FakeNoteRepository(), sink));
    await tester.pumpAndSettle();

    // Nilai yang sengaja dipilih agar mudah dicari kalau bocor.
    const judul = 'RahasiaPasienA';
    const isi = 'NomorKontak081234567890';

    await _isiDanSimpan(tester, title: judul, body: isi);

    final event = sink.events.single;
    final dikirim = event.parameters.toString();

    // Assertion negatif: nilai sensitif tidak boleh ada di mana pun.
    expect(dikirim.contains(judul), isFalse, reason: 'judul bocor: $dikirim');
    expect(dikirim.contains(isi), isFalse, reason: 'isi bocor: $dikirim');
    // Dan parameter memang hanya kunci yang diizinkan.
    expect(event.parameters!.keys, [kParamScreenName]);
  });

  testWidgets('penyimpanan gagal tidak menghasilkan event apa pun', (
    tester,
  ) async {
    final sink = _RecordingTelemetry();
    await tester.pumpWidget(_buildApp(_FailingRepository(), sink));
    await tester.pumpAndSettle();

    await _isiDanSimpan(tester, title: 'Catatan gagal', body: '');

    // Dialog tetap terbuka + pesan tampil (perilaku minggu 12 tidak rusak).
    expect(find.text('Gagal menyimpan catatan.'), findsOneWidget);
    expect(find.text('Catatan baru'), findsOneWidget);
    // Tidak ada event: dashboard tidak boleh menghitung simpanan yang gagal.
    expect(sink.events, isEmpty);
  });

  test('NoopTelemetry tidak melempar dan tidak mengirim apa pun', () async {
    const telemetry = NoopTelemetry();

    await telemetry.logEvent(kEventNoteSaved, const {kParamScreenName: 'x'});
    await telemetry.recordError(
      StateError('contoh'),
      StackTrace.current,
      fatal: true,
      reason: 'uji',
    );

    // Tidak ada yang bisa diperiksa selain "tidak melempar"; itu memang
    // kontraknya: telemetry tidak boleh menjatuhkan aplikasi.
  });

  test('provider default adalah NoopTelemetry', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(telemetryProvider), isA<NoopTelemetry>());
  });

  test('recordError meneruskan flag fatal dan reason', () async {
    final sink = _RecordingTelemetry();

    await sink.recordError(
      StateError('fatal?'),
      StackTrace.current,
      fatal: true,
      reason: 'alur_utama',
    );

    expect(sink.errors.single.fatal, isTrue);
    expect(sink.errors.single.reason, 'alur_utama');
  });

  // Kontrak paling penting dari implementasi Firebase: telemetry TIDAK
  // BOLEH menjatuhkan aplikasi. Di lingkungan test tidak ada platform
  // channel Firebase, jadi `FirebaseAnalytics.instance` akan gagal —
  // dan justru itu yang ingin dibuktikan: kegagalan itu ditelan, bukan
  // dilempar ke pemanggil (yang di aplikasi adalah alur simpan catatan).
  test('FirebaseTelemetry menelan kegagalan SDK, tidak melempar', () async {
    const telemetry = FirebaseTelemetry();

    await expectLater(
      telemetry.logEvent(kEventNoteSaved, const {
        kParamScreenName: kScreenNotes,
      }),
      completes,
    );
    await expectLater(
      telemetry.recordError(StateError('contoh'), StackTrace.current),
      completes,
    );
  });
}
