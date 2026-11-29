// Test fungsi murni core/format.dart — Refactoring Challenge #2:
// formatting tanggal diekstrak ke fungsi murni agar bisa diuji
// tanpa widget, tanpa Flutter test harness berat.
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/format.dart';

void main() {
  group('formatNoteTime (core)', () {
    // 1. Format standar Indonesia: hari bulan-tahun, jam:menit
    test('memformat tanggal gaya Indonesia', () {
      expect(
        formatNoteTime(DateTime(2026, 10, 23, 8, 45)),
        '23 Okt 2026, 08:45',
      );
    });

    // 2. Bulan pertama & terakhir dalam daftar
    test('memformat bulan Januari dan Desember', () {
      expect(formatNoteTime(DateTime(2026, 1, 5, 0, 7)), '5 Jan 2026, 00:07');
      expect(
        formatNoteTime(DateTime(2025, 12, 31, 23, 59)),
        '31 Des 2025, 23:59',
      );
    });

    // 3. Zero-padding jam dan menit (< 10)
    test('menambahkan zero padding untuk jam/menit < 10', () {
      expect(formatNoteTime(DateTime(2026, 2, 14, 9, 5)), '14 Feb 2026, 09:05');
    });
  });
}
