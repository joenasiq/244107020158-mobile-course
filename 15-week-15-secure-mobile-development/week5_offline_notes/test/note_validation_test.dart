// Unit test aturan validasi judul catatan (Minggu 12).
//
// Kenapa file terpisah: aturan ini murni Dart (tanpa widget/framework),
// jadi bisa diuji cepat dan gagal dengan pesan yang jelas. Test di sini
// yang menjaga agar UI dan notifier memakai aturan yang sama.
//
// Jalankan:
//   flutter test test/note_validation_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/note_validation.dart';

void main() {
  group('isValidNoteTitle', () {
    test('menerima judul yang berisi teks', () {
      // Arrange + Act
      final hasil = isValidNoteTitle('Belajar Flutter');

      // Assert
      expect(hasil, isTrue);
    });

    test('menerima judul satu karakter', () {
      expect(isValidNoteTitle('a'), isTrue);
    });

    test('menolak string kosong', () {
      expect(isValidNoteTitle(''), isFalse);
    });

    test('menolak spasi, tab, dan newline saja', () {
      expect(isValidNoteTitle('   '), isFalse);
      expect(isValidNoteTitle('\t'), isFalse);
      expect(isValidNoteTitle('\n\n'), isFalse);
      expect(isValidNoteTitle(' \t\n '), isFalse);
    });

    test('mengabaikan spasi di awal dan akhir judul', () {
      expect(isValidNoteTitle('  Belajar Flutter  '), isTrue);
    });

    test('menerima judul dengan spasi di tengah', () {
      expect(isValidNoteTitle('Catatan rapat tim'), isTrue);
    });
  });

  group('noteTitleError', () {
    test('mengembalikan null saat judul valid', () {
      expect(noteTitleError('Catatan'), isNull);
    });

    test('mengembalikan pesan ramah saat judul hanya spasi', () {
      expect(noteTitleError('   '), 'Judul tidak boleh kosong');
    });
  });
}
