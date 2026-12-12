import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/settings/presentation/providers/settings_providers.dart';
import 'router.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MyApp()));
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
