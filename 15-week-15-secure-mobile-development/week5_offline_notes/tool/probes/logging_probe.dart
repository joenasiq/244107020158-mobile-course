// Harness pembuktian SEC-005: log HTTP di build RELEASE.
//
// Kenapa harness ini ada:
// Klaim "interceptor log sudah dimatikan di build rilis" tidak bisa
// dibuktikan lewat unit test â€” unit test berjalan di VM Dart dengan
// kDebugMode == true, dan tidak pernah menulis ke logcat. Yang perlu
// dibuktikan adalah perilaku BINARY RILIS di perangkat.
//
// Harness ini membuat tiga instance Dio dan memanggil endpoint yang sama
// dengan penanda berbeda, lalu hasilnya dibaca dari `adb logcat`:
//
//   A. createDio()                     -> perilaku produksi (default)
//   B. createDio(enableLogging: true)   -> kontrol POSITIF
//   C. replica LogInterceptor tanpa syarat (kode minggu 14) -> kontrol
//      pembanding untuk perilaku lama
//
// Kalau logcat memuat penanda B dan C tetapi TIDAK memuat penanda A,
// maka: (1) logcat memang menangkap output Dio, sehingga "A tidak muncul"
// bukan kegagalan alat; (2) jalur default benar-benar tidak menulis log
// pada build rilis.
//
// Dibangun HANYA dengan:
//   flutter build apk --release -t tool/probes/logging_probe.dart
//
// Harness ini bukan aplikasi rilis dan tidak diimpor lib/main.dart.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'package:week5_offline_notes/features/posts/data/dio_client.dart';

/// URL uji: layanan publik yang mengembalikan JSON.
const String _kBaseUrl = 'https://jsonplaceholder.typicode.com';

void main() {
  runApp(const _LoggingProbeApp());
}

class _LoggingProbeApp extends StatelessWidget {
  const _LoggingProbeApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const _LoggingProbePage(),
    );
  }
}

class _LoggingProbePage extends StatefulWidget {
  const _LoggingProbePage();

  @override
  State<_LoggingProbePage> createState() => _LoggingProbePageState();
}

class _LoggingProbePageState extends State<_LoggingProbePage> {
  final List<String> _lines = ['Mengirim tiga permintaan...'];

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    // Penanda langsung: membuktikan logcat MEMANG menangkap output aplikasi
    // ini. Tanpa ini, "tidak ada log Dio" tidak bisa dibedakan dari
    // "logcat tidak menangkap apa pun" (kegagalan alat).
    // ignore: avoid_print
    print('W15-PRINT-marker: print() polos dari build rilis');
    debugPrint('W15-DEBUGPRINT-marker: debugPrint dari build rilis');

    // A. Jalur produksi: tanpa argumen -> mengikuti kDebugMode.
    //    Pada build rilis kDebugMode == false, jadi tidak ada interceptor.
    await _hit(createDio(), 'A-default');

    // B. Interceptor dipasang paksa, memakai `logPrint` BAWAAN dio.
    await _hit(createDio(enableLogging: true), 'B-forced');

    // C. Perilaku lama (minggu 14): LogInterceptor tanpa syarat,
    //    `logPrint` bawaan juga.
    final legacy = Dio(BaseOptions(baseUrl: _kBaseUrl));
    legacy.interceptors.add(
      LogInterceptor(requestBody: true, responseBody: false),
    );
    await _hit(legacy, 'C-legacy');

    // D. Kontrol mekanisme: LogInterceptor yang SAMA, tetapi `logPrint`
    //    diganti dengan fungsi yang tidak memakai `assert`. Kalau D muncul
    //    di logcat sementara B dan C tidak, penyebabnya bukan "logcat
    //    bisu", melainkan implementasi `_debugPrint` dio yang membungkus
    //    `print` di dalam `assert` (lihat log.dart dio 5.11.1 baris 180).
    final explicit = Dio(BaseOptions(baseUrl: _kBaseUrl));
    explicit.interceptors.add(
      LogInterceptor(
        requestBody: true,
        responseBody: false,
        logPrint: (object) => debugPrint(object.toString()),
      ),
    );
    await _hit(explicit, 'D-explicit-logPrint');

    if (!mounted) return;
    setState(() => _lines.add('Selesai. Periksa adb logcat.'));
  }

  Future<void> _hit(Dio dio, String label) async {
    try {
      final response = await dio.get<List<dynamic>>(
        '/posts',
        queryParameters: {'probe': label},
        options: Options(responseType: ResponseType.json),
      );
      if (!mounted) return;
      setState(() => _lines.add('$label: HTTP ${response.statusCode}'));
    } on Object catch (error) {
      if (!mounted) return;
      // Hanya jenis error yang ditampilkan (tidak ada isi respons).
      setState(() => _lines.add('$label: gagal (${error.runtimeType})'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Probe logging HTTP')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              Icons.receipt_long,
              size: 56,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            for (final line in _lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(line, textAlign: TextAlign.center),
              ),
            const SizedBox(height: 16),
            Text(
              'Harness minggu 15 â€” bukan aplikasi rilis.\n'
              'Dibangun dengan --release agar kDebugMode == false.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
