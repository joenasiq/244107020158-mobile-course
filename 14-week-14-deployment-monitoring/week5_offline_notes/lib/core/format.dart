// Fungsi format murni (Refactoring Challenge #2).
//
// Dipindah dari `widgets/note_tile.dart` agar bisa di-unit-test tanpa
// widget dan dipakai lintas fitur (notes, settings) dari satu sumber.
// Tanpa dependensi intl.

/// Format waktu gaya Indonesia, mis. "23 Okt 2026, 08:45".
String formatNoteTime(DateTime dateTime) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  String two(int value) => value.toString().padLeft(2, '0');
  return '${dateTime.day} ${months[dateTime.month - 1]} '
      '${dateTime.year}, ${two(dateTime.hour)}:${two(dateTime.minute)}';
}
