// Test pemotongan token FCM (prinsip keamanan minggu 6).
//
// Aturan yang dijaga: token penuh TIDAK PERNAH keluar dari maskFcmToken,
// dalam bentuk apa pun — termasuk untuk token uji yang pendek.
import 'package:campus_notify/messaging/token_mask.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('maskFcmToken', () {
    // 1. Token null (registrasi belum selesai) → keterangan, bukan crash.
    test('null menghasilkan keterangan belum terdaftar', () {
      expect(maskFcmToken(null), contains('belum'));
    });

    // 2. Token kosong → sama-sama aman (tidak string kosong di UI).
    test('string kosong menghasilkan keterangan belum terdaftar', () {
      expect(maskFcmToken(''), contains('belum'));
    });

    // 3. Token panjang → 12 karakter pertama + elipsis.
    //    (Perhatikan: 12 karakter pertama token di bawah termasuk ':' —
    //    angka itu diambil dari kFcmTokenVisibleChars, bukan dari mata.)
    test('token panjang dipotong ke 12 karakter pertama', () {
      const token = 'dQw4w9WgXcQ:APA91bFlmZ9TKHdUqPq0xY';
      final masked = maskFcmToken(token);

      expect(masked, '${token.substring(0, kFcmTokenVisibleChars)}…');
      expect(masked.length, kFcmTokenVisibleChars + 1);
    });

    // 4. Sifat yang sebenarnya penting: hasil tidak pernah memuat token utuh.
    test('token penuh tidak pernah muncul di hasil', () {
      const token = 'token-sangat-panjang-untuk-uji-rotasi-fcm';
      expect(maskFcmToken(token), isNot(contains(token)));
    });

    // 5. Token pendek pun tidak dibocorkan utuh (4 karakter + elipsis).
    test('token lebih pendek dari 12 karakter tetap dipotong', () {
      const token = 'abc123';
      final masked = maskFcmToken(token);

      expect(masked, 'abc1…');
      expect(masked, isNot(contains(token)));
    });

    // 6. Batas tepat 12 karakter (regresi off-by-one).
    test('token tepat 12 karakter tidak ditampilkan utuh', () {
      const token = '123456789012';
      expect(maskFcmToken(token), isNot(token));
    });
  });
}
