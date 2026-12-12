// Ringkas `coverage/lcov.info` menjadi laporan yang bisa dibaca mesin
// dan manusia (dipakai sejak Minggu 12, disalin apa adanya ke Minggu 13).
//
// Kenapa skrip sendiri: `flutter test --coverage` hanya menghasilkan
// lcov mentah. Skrip ini membuat angka yang sama dapat diverifikasi ulang
// dan disimpan sebagai artefak (`docs/metrics/coverage.json`), sehingga
// klaim cakupan tidak bergantung pada screenshot atau ingatan.
//
// Jalankan dari folder project:
//   flutter test --coverage
//   dart run tool/coverage_summary.dart
//
// Output:
//   ../docs/metrics/coverage.json  (data mentah per file)
//   ../docs/coverage.md            (tabel ringkas + interpretasi)
import 'dart:convert';
import 'dart:io';

/// Baris `SF:` pada lcov bisa berupa path absolut. Normalkan ke path
/// relatif terhadap folder project agar laporan bisa dibaca di mesin lain.
String _relative(String path) {
  final normalized = path.replaceAll('\\', '/');
  final marker = '/week5_offline_notes/';
  final index = normalized.lastIndexOf(marker);
  if (index >= 0) return normalized.substring(index + marker.length);
  return normalized;
}

void main() {
  final lcovFile = File('coverage/lcov.info');
  if (!lcovFile.existsSync()) {
    stderr.writeln(
      'coverage/lcov.info tidak ditemukan. Jalankan `flutter test --coverage` dulu.',
    );
    exitCode = 1;
    return;
  }

  final perFile = <String, ({int found, int hit})>{};
  String? current;
  var currentFound = 0;
  var currentHit = 0;

  void flush() {
    if (current != null) {
      perFile[current!] = (found: currentFound, hit: currentHit);
    }
    current = null;
    currentFound = 0;
    currentHit = 0;
  }

  for (final line in lcovFile.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      flush();
      current = _relative(line.substring(3).trim());
    } else if (line.startsWith('DA:')) {
      // DA:<line>,<hit count>[,<checksum>]
      final parts = line.substring(3).split(',');
      if (parts.length >= 2) {
        currentFound++;
        final hits = int.tryParse(parts[1].trim()) ?? 0;
        if (hits > 0) currentHit++;
      }
    } else if (line == 'end_of_record') {
      flush();
    }
  }
  flush();

  final files = perFile.entries.toList()
    ..sort((a, b) {
      final coverageA = a.value.found == 0 ? 0.0 : a.value.hit / a.value.found;
      final coverageB = b.value.found == 0 ? 0.0 : b.value.hit / b.value.found;
      final byCoverage = coverageA.compareTo(coverageB);
      return byCoverage != 0 ? byCoverage : a.key.compareTo(b.key);
    });

  final totalFound = perFile.values.fold(0, (sum, value) => sum + value.found);
  final totalHit = perFile.values.fold(0, (sum, value) => sum + value.hit);
  final totalPercent = totalFound == 0 ? 0.0 : totalHit * 100 / totalFound;

  final json = {
    'generated_by': 'tool/coverage_summary.dart',
    'source': 'coverage/lcov.info',
    'total': {
      'lines_found': totalFound,
      'lines_hit': totalHit,
      'percent': double.parse(totalPercent.toStringAsFixed(2)),
    },
    'files': [
      for (final entry in files)
        {
          'file': entry.key,
          'lines_found': entry.value.found,
          'lines_hit': entry.value.hit,
          'percent': entry.value.found == 0
              ? 0.0
              : double.parse(
                  (entry.value.hit * 100 / entry.value.found).toStringAsFixed(
                    2,
                  ),
                ),
        },
    ],
  };

  final docsDir = Directory('../docs');
  final metricsDir = Directory('../docs/metrics');
  metricsDir.createSync(recursive: true);

  File('../docs/metrics/coverage.json')
      .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(json));

  final buffer = StringBuffer()
    ..writeln('# Cakupan Kode (Coverage)')
    ..writeln()
    ..writeln(
      'Dihasilkan otomatis oleh `tool/coverage_summary.dart` dari '
      '`coverage/lcov.info` (perintah: `flutter test --coverage`).',
    )
    ..writeln()
    ..writeln('## Ringkasan')
    ..writeln()
    ..writeln('| Metrik | Nilai |')
    ..writeln('|---|---|')
    ..writeln('| Baris dieksekusi | $totalHit |')
    ..writeln('| Baris terukur | $totalFound |')
    ..writeln('| Persentase | ${totalPercent.toStringAsFixed(2)}% |')
    ..writeln('| File dengan data | ${perFile.length} |')
    ..writeln()
    ..writeln('## Per file (terendah lebih dulu)')
    ..writeln()
    ..writeln('| File | Baris hit | Baris ditemukan | Persen |')
    ..writeln('|---|---:|---:|---:|');

  for (final entry in files) {
    final percent = entry.value.found == 0
        ? '—'
        : (entry.value.hit * 100 / entry.value.found).toStringAsFixed(1);
    buffer.writeln(
      '| `${entry.key}` | ${entry.value.hit} | ${entry.value.found} | $percent% |',
    );
  }

  buffer
    ..writeln()
    ..writeln('## Cara membaca')
    ..writeln()
    ..writeln(
      '- Angka ini **petunjuk**, bukan target. 100% baris tidak menjamin '
      'perilaku benar; test yang salah tetap bisa menyentuh semua baris.',
    )
    ..writeln(
      '- File dengan 0% biasanya adalah kode platform/entry point '
      '(`main.dart`, widget platform) yang tidak dijalankan di unit test, '
      'atau lapisan data yang sengaja diganti fake.',
    )
    ..writeln(
      '- Cabang penting yang tidak terukur (mis. jalur SQLite nyata) '
      'diuji terpisah lewat `integration_test/app_test.dart` di emulator.',
    );

  Directory('../docs').createSync(recursive: true);
  File('../docs/coverage.md').writeAsStringSync(buffer.toString());

  stdout.writeln(
    'Coverage total: $totalHit/$totalFound '
    '(${totalPercent.toStringAsFixed(2)}%) dari ${perFile.length} file.',
  );
  stdout.writeln(
    'Ditulis: ../docs/coverage.md dan ../docs/metrics/coverage.json',
  );
  // `docsDir` sengaja tidak dipakai lagi; dibuat agar foldernya pasti ada.
  if (!docsDir.existsSync()) docsDir.createSync(recursive: true);
}
