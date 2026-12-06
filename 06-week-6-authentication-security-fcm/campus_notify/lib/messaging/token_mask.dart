// Pemotongan token FCM untuk tampilan & log (prinsip keamanan minggu 6).
//
// Codelab minggu 6 melarang dua hal sekaligus:
//   1. token penuh tampil di screenshot laporan,
//   2. token penuh tercetak di log.
// Fungsi ini adalah SATU-satunya tempat aturan itu hidup, dipakai oleh
// halaman Debug (UI) maupun `debugPrint` di main.dart — supaya tidak ada
// jalur yang lupa memotong.
//
// Murni Dart (tanpa import Flutter/Firebase) agar bisa di-unit-test
// tanpa emulator dan tanpa plugin asli.

/// Panjang karakter depan yang boleh diperlihatkan.
const int kFcmTokenVisibleChars = 12;

/// Kembalikan representasi [token] yang AMAM untuk ditampilkan/di-log.
///
/// - null / kosong → keterangan bahwa token belum ada;
/// - pendek (<= [kFcmTokenVisibleChars]) → hanya 4 karakter pertama,
///   supaya token uji yang pendek pun tidak bocor utuh;
/// - umumnya → 12 karakter pertama + `…`.
///
/// Jaminan yang diuji di `test/token_mask_test.dart`: hasil fungsi ini
/// TIDAK PERNAH memuat token penuh.
String maskFcmToken(String? token) {
  if (token == null || token.isEmpty) {
    return '(belum terdaftar — token FCM belum diterima)';
  }
  if (token.length <= kFcmTokenVisibleChars) {
    return '${token.substring(0, 4)}…';
  }
  return '${token.substring(0, kFcmTokenVisibleChars)}…';
}
