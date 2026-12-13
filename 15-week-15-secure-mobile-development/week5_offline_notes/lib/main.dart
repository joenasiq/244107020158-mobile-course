import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/telemetry.dart';
import 'features/settings/presentation/providers/settings_providers.dart';
import 'router.dart';

/// Entry point.
///
/// **Minggu 14**: sebelum UI dijalankan, Firebase disiapkan lebih dulu.
/// Urutannya penting — handler error global harus terpasang SEBELUM
/// widget pertama dibangun, kalau tidak crash saat start tidak terlaporkan.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final telemetry = await _initTelemetry();

  runApp(
    ProviderScope(
      // Satu-satunya tempat implementasi telemetry dipilih.
      overrides: [telemetryProvider.overrideWithValue(telemetry)],
      child: const MyApp(),
    ),
  );
}

/// Menyiapkan Firebase lalu mengembalikan implementasi [Telemetry] yang
/// sesuai.
///
/// Bila inisialisasi gagal (mis. `google-services.json` belum ada, atau
/// platform tidak didukung), fungsi ini mengembalikan [NoopTelemetry]
/// dan aplikasi tetap berjalan. Catatan offline tidak boleh bergantung
/// pada analitik: gagal start karena telemetry adalah pertukaran yang
/// salah. Kegagalan itu juga TIDAK dikirim ke Crashlytics (mustahil,
/// Firebase-nya sendiri yang belum siap) melainkan dicetak ke log lokal.
Future<Telemetry> _initTelemetry() async {
  try {
    await Firebase.initializeApp();
  } catch (error) {
    // Minggu 15 (SEC-005): hanya JENIS error yang dicetak, bukan isinya.
    // Pesan Firebase bisa memuat project id, app id, dan potongan
    // konfigurasi; itu tidak perlu ada di logcat.
    debugPrint(
      'Firebase tidak tersedia; telemetry dimatikan '
      '(${error.runtimeType}).',
    );
    return const NoopTelemetry();
  }

  // Build debug tidak mengirim apa pun: noise dari hot reload dan
  // eksperimen lokal akan mengaburkan sinyal dari tester beta. Build
  // release (yang didistribusikan) tetap mengumpulkan data.
  await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
    !kDebugMode,
  );
  await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(!kDebugMode);

  // Jalur uji telemetry untuk verifikasi rilis (Minggu 14).
  //
  // Default MATI. Hanya aktif bila build dijalankan dengan
  // `--dart-define=TELEMETRY_SELF_TEST=true`, sehingga build beta normal
  // tidak pernah mengirim error buatan ke Crashlytics.
  //
  // Kenapa perlu: membuktikan Crashlytics benar-benar menerima error dari
  // build ini tidak bisa dilakukan dengan crash sungguhan (itu akan
  // menghentikan aplikasi). Satu error non-fatal buatan cukup untuk
  // memastikan jalur pelaporannya hidup.
  const bool telemetrySelfTest = bool.fromEnvironment('TELEMETRY_SELF_TEST');
  if (telemetrySelfTest) {
    await FirebaseCrashlytics.instance.recordError(
      StateError('Uji telemetry minggu 14: error non-fatal buatan'),
      StackTrace.current,
      reason: 'telemetry_self_test',
      fatal: false,
    );
    debugPrint('TELEMETRY_SELF_TEST aktif: error non-fatal dikirim.');
  }

  // Codelab minggu 14: error framework dan error async yang tidak
  // tertangkap harus sampai ke Crashlytics, bukan hanya ke konsol.
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  return const FirebaseTelemetry();
}

/// Root aplikasi.
///
/// Menerapkan tema sesuai preferensi tersimpan (SharedPreferences)
/// dan menandai waktu aplikasi baru saja dibuka saat start. Sebagai
/// composition root, main.dart sah mengimpor provider presentation.
class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key, this.router});

  /// Router injeksi; dipakai test untuk membuka layar tertentu langsung.
  final GoRouter? router;

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  /// Router dibuat SEKALI di sini, bukan di `build`.
  ///
  /// Minggu 11 (optimasi): `createAppRouter()` di dalam `build` berarti
  /// setiap perubahan tema (atau state apa pun yang menonton di root)
  /// membuang seluruh instance GoRouter — bersama riwayat navigasi,
  /// cache halaman, dan listener rute. Dibuktikan oleh
  /// `test/performance/rebuild_probe_test.dart` (probe
  /// `router_recreated_on_theme_change`).
  late final GoRouter _router = widget.router ?? createAppRouter();

  @override
  void initState() {
    super.initState();
    // Tandai waktu aplikasi dibuka (ditampilkan di halaman Pengaturan).
    ref.read(prefsRepositoryProvider).markOpenedNow();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(darkModeProvider).value ?? false;

    return MaterialApp.router(
      title: 'Week 5 - Offline Notes',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      routerConfig: _router,
    );
  }
}
