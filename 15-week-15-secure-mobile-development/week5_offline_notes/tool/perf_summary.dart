// Penghitung ringkasan metrik profiling (Minggu 11).
//
// Membaca `docs/metrics/before-run*.json` dan `after-run*.json` yang
// dihasilkan `test_driver/perf_driver.dart`, lalu:
//   1. mengambil median dari 3 run (median lebih tahan noise emulator),
//   2. menghitung selisih relatif before -> after,
//   3. menulis `docs/metrics/summary.json` + `docs/metrics/summary.md`.
//
// Tidak ada angka yang diketik manual: tabel di README disalin dari
// keluaran skrip ini.
//
// Jalankan dari root project:
//   dart run tool/perf_summary.dart
import 'dart:convert';
import 'dart:io';

const List<String> _metrics = <String>[
  'frame_count',
  'average_frame_build_time_millis',
  '90th_percentile_frame_build_time_millis',
  '99th_percentile_frame_build_time_millis',
  'worst_frame_build_time_millis',
  'missed_frame_build_budget_count',
  'average_frame_rasterizer_time_millis',
  '90th_percentile_frame_rasterizer_time_millis',
  'worst_frame_rasterizer_time_millis',
  'missed_frame_rasterizer_budget_count',
  'new_gen_gc_count',
  'old_gen_gc_count',
];

/// Metrik yang lebih kecil = lebih baik (dipakai untuk arah panah).
const Set<String> _lowerIsBetter = <String>{
  'average_frame_build_time_millis',
  '90th_percentile_frame_build_time_millis',
  '99th_percentile_frame_build_time_millis',
  'worst_frame_build_time_millis',
  'missed_frame_build_budget_count',
  'average_frame_rasterizer_time_millis',
  '90th_percentile_frame_rasterizer_time_millis',
  'worst_frame_rasterizer_time_millis',
  'missed_frame_rasterizer_budget_count',
  'new_gen_gc_count',
  'old_gen_gc_count',
};

double _median(List<double> values) {
  if (values.isEmpty) return 0;
  final sorted = [...values]..sort();
  final mid = sorted.length ~/ 2;
  if (sorted.length.isOdd) return sorted[mid];
  return (sorted[mid - 1] + sorted[mid]) / 2;
}

/// Hasil pembacaan satu fase.
typedef _PhaseData = ({
  Map<String, double> median,
  int runs,
  List<Map<String, dynamic>> meta,
});

/// Membaca semua `docs/metrics/<phase>-run*.json`.
_PhaseData _loadPhase(String dir, String phase) {
  final files =
      Directory(dir)
          .listSync()
          .whereType<File>()
          .where(
            (f) =>
                f.path.endsWith('.json') &&
                f.uri.pathSegments.last.startsWith('$phase-run'),
          )
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  final perMetric = <String, List<double>>{for (final m in _metrics) m: []};
  final runMeta = <Map<String, dynamic>>[];

  for (final file in files) {
    final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final perf = json['performance'] as Map<String, dynamic>?;
    if (perf == null) continue;

    for (final metric in _metrics) {
      final value = perf[metric];
      if (value is num) perMetric[metric]!.add(value.toDouble());
    }

    final meta = json['meta'] as Map<String, dynamic>?;
    runMeta.add(<String, dynamic>{
      'file': file.uri.pathSegments.last,
      'frame_count': perf['frame_count'],
      'rss_delta_bytes': meta?['rss_delta_bytes'],
    });
  }

  return (
    median: <String, double>{
      for (final entry in perMetric.entries) entry.key: _median(entry.value),
    },
    runs: runMeta.length,
    meta: runMeta,
  );
}

void main() {
  const dir = '../docs/metrics';
  if (!Directory(dir).existsSync()) {
    stderr.writeln('Folder $dir tidak ada. Jalankan profiling dulu.');
    exit(1);
  }

  final before = _loadPhase(dir, 'before');
  final after = _loadPhase(dir, 'after');

  if (before.runs == 0 || after.runs == 0) {
    stderr.writeln(
      'Metrik belum lengkap: before=${before.runs} run, after=${after.runs} run.',
    );
    exit(1);
  }

  final rows = <Map<String, dynamic>>[];
  for (final metric in _metrics) {
    final b = before.median[metric] ?? 0;
    final a = after.median[metric] ?? 0;
    final delta = a - b;
    final pct = b == 0 ? 0.0 : (delta / b) * 100;

    rows.add(<String, dynamic>{
      'metric': metric,
      'before_median': b,
      'after_median': a,
      'delta': delta,
      'delta_percent': pct,
      'direction': _lowerIsBetter.contains(metric) ? 'lower_is_better' : 'info',
    });
  }

  final summary = <String, dynamic>{
    'generated_at': DateTime.now().toIso8601String(),
    'before_runs': before.runs,
    'after_runs': after.runs,
    'before_runs_meta': before.meta,
    'after_runs_meta': after.meta,
    'metrics': rows,
  };

  File('$dir/summary.json')
      .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(summary));

  final buffer = StringBuffer()
    ..writeln('# Ringkasan Metrik Profiling')
    ..writeln()
    ..writeln(
      'Dihasilkan oleh `dart run tool/perf_summary.dart`. '
      'Angka adalah **median** dari ${before.runs} run '
      'before dan ${after.runs} run after.',
    )
    ..writeln()
    ..writeln('| Metrik | Before | After | Delta | Delta % |')
    ..writeln('| --- | ---: | ---: | ---: | ---: |');

  for (final row in rows) {
    final metric = row['metric'] as String;
    final b = row['before_median'] as double;
    final a = row['after_median'] as double;
    final pct = row['delta_percent'] as double;
    buffer.writeln(
      '| `$metric` | ${b.toStringAsFixed(3)} | ${a.toStringAsFixed(3)} | '
      '${(a - b).toStringAsFixed(3)} | ${pct.toStringAsFixed(1)}% |',
    );
  }

  File('$dir/summary.md').writeAsStringSync(buffer.toString());
  stdout.writeln(buffer.toString());
}
