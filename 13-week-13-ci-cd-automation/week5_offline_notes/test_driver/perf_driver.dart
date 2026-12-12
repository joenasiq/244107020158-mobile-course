// Driver sisi host untuk harness profiling Minggu 11.
//
// `flutter drive` menjalankan `integration_test/perf_test.dart` di
// perangkat, lalu memanggil file ini untuk menerima `reportData` dari
// aplikasi. Tugasnya cuma satu: menulis JSON mentah ke `docs/metrics/`
// dengan nama yang membawa fase (before/after) dan nomor run.
//
// Nama file sengaja mengandung fase + run supaya median dari 3 run bisa
// dihitung ulang oleh pembaca (tidak ada angka yang "hilang").
//
// Contoh:
//   $env:PERF_PHASE="before"; $env:PERF_RUN="1"
//   flutter drive --profile --no-dds -d emulator-5554 `
//     --driver=test_driver/perf_driver.dart `
//     --target=integration_test/perf_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() async {
  final phase = Platform.environment['PERF_PHASE'] ?? 'unlabeled';
  final run = Platform.environment['PERF_RUN'] ?? '1';
  final outputDir = Platform.environment['PERF_OUT'] ?? '../docs/metrics';

  await integrationDriver(
    responseDataCallback: (Map<String, dynamic>? data) async {
      if (data == null) {
        stderr.writeln('reportData kosong — tidak ada metrik yang ditulis.');
        exitCode = 2;
        return;
      }

      final dir = Directory(outputDir);
      await dir.create(recursive: true);

      final payload = <String, dynamic>{
        'phase': phase,
        'run': run,
        'recorded_at': DateTime.now().toIso8601String(),
        ...data,
      };

      final file = File('$outputDir/$phase-run$run.json');
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(payload),
      );
      stdout.writeln('Metrik ditulis ke ${file.path}');
    },
  );
}
