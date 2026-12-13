// Test konfigurasi secure storage (Minggu 15 — SEC-003).
//
// Kenapa ini perlu diuji, padahal `flutter_secure_storage` sudah "secure":
//
// Pada versi 9.x, `AndroidOptions()` default memakai
// `encryptedSharedPreferences = false`. Artinya plugin memakai jalur
// LAMA: kunci RSA-2048 (`RSA/ECB/PKCS1Padding`) membungkus kunci AES,
// lalu nilai dienkripsi dengan `AES/CBC/PKCS7Padding`. CBC **tanpa
// autentikasi**: ciphertext bisa diubah tanpa terdeteksi, dan PKCS#1
// v1.5 padding sudah lama dikenal rentan (Bleichenbacher).
//
// Bukti dari sumber plugin yang terpasang
// (flutter_secure_storage-9.2.4/lib/options/android_options.dart):
//   const AndroidOptions({
//     bool encryptedSharedPreferences = false,          // <-- default
//     KeyCipherAlgorithm keyCipherAlgorithm =
//         KeyCipherAlgorithm.RSA_ECB_PKCS1Padding,       // <-- default
//     StorageCipherAlgorithm storageCipherAlgorithm =
//         StorageCipherAlgorithm.AES_CBC_PKCS7Padding,   // <-- default
//   })
//
// Perbaikan: pakai `encryptedSharedPreferences: true`, yang membuat plugin
// memakai Jetpack Security (`EncryptedSharedPreferences`) dengan
// AES256-SIV untuk nama kunci dan AES256-GCM untuk nilai, dan master key
// yang tidak pernah keluar dari Android Keystore.
//
// Test ini menjaga agar opsi itu tidak "kembali ke default" tanpa
// ketahuan — regresi yang tidak akan tertangkap analyzer.
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/ai/storage/api_key_store.dart';

void main() {
  group('SEC-003 — opsi Android secure storage', () {
    test('memakai EncryptedSharedPreferences (Jetpack Security)', () {
      expect(
        kAndroidSecureStorageOptions.toMap()['encryptedSharedPreferences'],
        'true',
        reason:
            'Default plugin (false) memakai AES-CBC tanpa autentikasi. '
            'Harus eksplisit true.',
      );
    });

    test('SecureApiKeyStore benar-benar memakai opsi itu', () {
      final store = SecureApiKeyStore();
      expect(store.androidOptions, same(kAndroidSecureStorageOptions));
      expect(
        store.androidOptions.toMap()['encryptedSharedPreferences'],
        'true',
      );
    });

    test('opsi Android default plugin TIDAK dipakai lagi', () {
      // Karakterisasi: ini nilai berbahaya yang dulu dipakai tanpa sadar.
      expect(
        AndroidOptions.defaultOptions.toMap()['encryptedSharedPreferences'],
        'false',
        reason:
            'Kalau plugin mengubah default ini, test di atas tetap harus '
            'menuntut opsi eksplisit; nilai default bukan jaminan.',
      );
    });
  });
}
