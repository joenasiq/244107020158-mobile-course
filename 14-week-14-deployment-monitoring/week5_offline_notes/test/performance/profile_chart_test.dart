// Pembuat grafik metrik profiling (Minggu 11).
//
// Membaca `docs/metrics/before-run*.json` + `after-run*.json`, lalu
// menggambar dua grafik PNG:
//   ../screenshots/before-profile.png  -> distribusi frame build time baseline
//   ../screenshots/after-profile.png   -> distribusi frame build time hasil optimasi
//
// Ini BUKAN screenshot DevTools. DevTools hanya bisa dipakai manusia di
// depan emulator, sedangkan portofolio ini harus bisa diverifikasi ulang
// oleh mesin. Grafik di sini digambar dari `FrameTiming` mentah yang
// direkam engine, jadi sumber datanya sama, hanya penyajiannya berbeda.
//
// Grafik juga memuat ringkasan angka (avg/p90/worst/missed budget) supaya
// pembaca tidak perlu menghitung sendiri.
//
// Jalankan:
//   flutter test test/performance/profile_chart_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const double _kFrameBudgetMs = 16.6667;

/// Ringkasan satu fase.
class PhaseMetrics {
  PhaseMetrics({
    required this.label,
    required this.frameBuildTimesMs,
    required this.average,
    required this.p90,
    required this.worst,
    required this.missedBudget,
    required this.frameCount,
  });

  final String label;
  final List<double> frameBuildTimesMs;
  final double average;
  final double p90;
  final double worst;
  final int missedBudget;
  final int frameCount;
}

/// Membaca satu fase dari JSON.
PhaseMetrics? loadPhase(String path, String label) {
  final file = File(path);
  if (!file.existsSync()) return null;

  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final perf = json['performance'] as Map<String, dynamic>?;
  if (perf == null) return null;

  final rawTimes = perf['frame_build_times'];
  final times = <double>[
    if (rawTimes is List)
      for (final value in rawTimes)
        if (value is num) value.toDouble() / 1000.0,
  ];

  return PhaseMetrics(
    label: label,
    frameBuildTimesMs: times,
    average: (perf['average_frame_build_time_millis'] as num?)?.toDouble() ?? 0,
    p90:
        (perf['90th_percentile_frame_build_time_millis'] as num?)?.toDouble() ??
        0,
    worst: (perf['worst_frame_build_time_millis'] as num?)?.toDouble() ?? 0,
    missedBudget:
        (perf['missed_frame_build_budget_count'] as num?)?.toInt() ?? 0,
    frameCount: (perf['frame_count'] as num?)?.toInt() ?? times.length,
  );
}

/// Menggambar grafik satu fase.
class _FrameChartPainter extends CustomPainter {
  _FrameChartPainter({required this.metrics, required this.color});

  final PhaseMetrics metrics;
  final Color color;

  static const double _padLeft = 72;
  static const double _padRight = 28;
  static const double _padTop = 96;
  static const double _padBottom = 88;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(
      _padLeft,
      _padTop,
      size.width - _padRight,
      size.height - _padBottom,
    );

    // Latar.
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    canvas.drawRect(plot, Paint()..color = const Color(0xFFF7F8FA));

    final times = metrics.frameBuildTimesMs;
    // Skala Y: minimal 20 ms agar grafik run tanpa jank tidak "meledak".
    var maxY = _kFrameBudgetMs * 1.5;
    for (final t in times) {
      if (t > maxY) maxY = t;
    }
    maxY = (maxY * 1.15).ceilToDouble();

    double yOf(double value) => plot.bottom - (value / maxY) * plot.height;
    double xOf(int index) => times.length <= 1
        ? plot.left
        : plot.left + (index / (times.length - 1)) * plot.width;

    // Grid + label sumbu Y.
    for (var i = 0; i <= 4; i++) {
      final value = maxY * i / 4;
      final y = yOf(value);
      canvas.drawLine(
        Offset(plot.left, y),
        Offset(plot.right, y),
        Paint()
          ..color = const Color(0xFFE3E6EB)
          ..strokeWidth = 1,
      );
      _text(
        canvas,
        '${value.toStringAsFixed(0)} ms',
        Offset(plot.left - 8, y),
        align: _TextAlign.right,
        size: 13,
        color: const Color(0xFF5A6472),
      );
    }

    // Garis budget frame.
    final budgetY = yOf(_kFrameBudgetMs);
    final dashPaint = Paint()
      ..color = const Color(0xFFB3261E)
      ..strokeWidth = 1.6;
    for (var x = plot.left; x < plot.right; x += 12) {
      canvas.drawLine(
        Offset(x, budgetY),
        Offset((x + 6).clamp(plot.left, plot.right), budgetY),
        dashPaint,
      );
    }
    _text(
      canvas,
      'budget 16,67 ms (60 FPS)',
      Offset(plot.right - 4, budgetY - 18),
      align: _TextAlign.right,
      size: 12,
      color: const Color(0xFFB3261E),
    );

    // Kurva frame build time.
    if (times.length > 1) {
      final path = Path()..moveTo(xOf(0), yOf(times.first));
      for (var i = 1; i < times.length; i++) {
        path.lineTo(xOf(i), yOf(times[i]));
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    } else if (times.length == 1) {
      canvas.drawCircle(
        Offset(xOf(0), yOf(times.first)),
        3,
        Paint()..color = color,
      );
    }

    // Judul + ringkasan.
    _text(
      canvas,
      'Frame build time — ${metrics.label}',
      const Offset(_padLeft, 28),
      size: 24,
      weight: FontWeight.bold,
      color: const Color(0xFF11151C),
    );
    _text(
      canvas,
      '${metrics.frameCount} frame · avg ${metrics.average.toStringAsFixed(2)} ms · '
      'p90 ${metrics.p90.toStringAsFixed(2)} ms · '
      'worst ${metrics.worst.toStringAsFixed(2)} ms · '
      'lewat budget ${metrics.missedBudget}',
      const Offset(_padLeft, 62),
      size: 14,
      color: const Color(0xFF3C4552),
    );

    // Label sumbu X.
    _text(
      canvas,
      'progres skenario (%)',
      Offset(plot.center.dx, plot.bottom + 28),
      align: _TextAlign.center,
      size: 13,
      color: const Color(0xFF5A6472),
    );
    _text(
      canvas,
      'Sumber: FrameTiming engine (flutter drive --profile), bukan screenshot DevTools.',
      Offset(plot.left, plot.bottom + 54),
      size: 12,
      color: const Color(0xFF7A8594),
    );
  }

  void _text(
    Canvas canvas,
    String text,
    Offset offset, {
    double size = 14,
    FontWeight weight = FontWeight.normal,
    Color color = Colors.black,
    _TextAlign align = _TextAlign.left,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: size, fontWeight: weight, color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    var dx = offset.dx;
    if (align == _TextAlign.right) dx -= painter.width;
    if (align == _TextAlign.center) dx -= painter.width / 2;

    var dy = offset.dy;
    if (align == _TextAlign.right) dy -= painter.height / 2;

    painter.paint(canvas, Offset(dx, dy));
  }

  @override
  bool shouldRepaint(covariant _FrameChartPainter oldDelegate) =>
      oldDelegate.metrics != metrics || oldDelegate.color != color;
}

enum _TextAlign { left, center, right }

/// Widget pembungkus yang memberi satu `RepaintBoundary` bernama.
class _ChartBoundary extends SingleChildRenderObjectWidget {
  const _ChartBoundary({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderRepaintBoundary();
}

/// Merender satu fase ke PNG.
Future<void> renderChart(
  WidgetTester tester,
  PhaseMetrics metrics,
  Color color,
  String outputPath,
) async {
  tester.view.physicalSize = const Size(2400, 1400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: _ChartBoundary(
        child: SizedBox(
          width: 1200,
          height: 700,
          child: CustomPaint(
            painter: _FrameChartPainter(metrics: metrics, color: color),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byWidgetPredicate((widget) => widget is _ChartBoundary),
  );
  final image = boundary.toImageSync(pixelRatio: 2.0);
  final bytes = await tester.runAsync(
    () async => image.toByteData(format: ui.ImageByteFormat.png),
  );

  if (bytes == null) {
    throw StateError('Gagal mengubah grafik menjadi PNG.');
  }

  final file = File(outputPath);
  file.createSync(recursive: true);
  file.writeAsBytesSync(bytes.buffer.asUint8List());

  // Bukti yang bisa dicek mesin: file ada, ukuran > 0, dimensi sesuai.
  expect(file.existsSync(), isTrue);
  expect(file.lengthSync(), greaterThan(1000));
  expect(image.width, 2400);
  expect(image.height, 1400);
}

void main() {
  final beforePath = '../docs/metrics/before-run1.json';
  final afterPath = '../docs/metrics/after-run1.json';

  testWidgets('render grafik before-profile.png', (tester) async {
    final before = loadPhase(beforePath, 'before (baseline)');
    expect(
      before,
      isNotNull,
      reason:
          'Jalankan profiling baseline dulu: docs/metrics/before-run1.json '
          'harus ada di repo (file ini ikut di-commit sebagai bukti).',
    );
    expect(before!.frameCount, greaterThan(0));

    await renderChart(
      tester,
      before,
      const Color(0xFFC62828),
      '../screenshots/before-profile.png',
    );
  });

  testWidgets('render grafik after-profile.png', (tester) async {
    final after = loadPhase(afterPath, 'after (optimasi)');
    expect(
      after,
      isNotNull,
      reason:
          'Jalankan profiling akhir dulu: docs/metrics/after-run1.json '
          'harus ada di repo (file ini ikut di-commit sebagai bukti).',
    );
    expect(after!.frameCount, greaterThan(0));

    await renderChart(
      tester,
      after,
      const Color(0xFF2E7D32),
      '../screenshots/after-profile.png',
    );
  });
}
