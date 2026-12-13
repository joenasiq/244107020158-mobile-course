// Abstraksi penyimpanan API key.
//
// Kenapa abstraksi ini ada:
// - `flutter_secure_storage` bergantung pada platform channel (Android
//   Keystore / iOS Keychain) sehingga tidak bisa dipakai di unit test.
// - Dengan kontrak [ApiKeyStore], test cukup memakai implementasi
//   in-memory tanpa menyentuh plugin native.
//
// Keamanan: API key HANYA disimpan di secure storage, tidak pernah
// ditulis ke SharedPreferences, file biasa, log, atau kode sumber.
//
// **Minggu 15 (SEC-003) — opsi Android eksplisit.**
// Sebelum minggu ini, kode memakai `const FlutterSecureStorage()`. Itu
// BUKAN default yang aman: pada flutter_secure_storage 9.x,
// `AndroidOptions()` default `encryptedSharedPreferences = false`, yang
// berarti jalur lama plugin dipakai --
//   kunci RSA-2048 (RSA/ECB/PKCS1Padding) membungkus kunci AES, lalu
//   nilai dienkripsi AES/CBC/PKCS7Padding.
// CBC tanpa autentikasi: ciphertext bisa diubah tanpa terdeteksi, dan
// padding PKCS#1 v1.5 punya sejarah serangan (Bleichenbacher).
//
// Dengan `encryptedSharedPreferences: true`, plugin memakai Jetpack
// Security (`EncryptedSharedPreferences`): AES256-SIV untuk nama kunci,
// AES256-GCM untuk nilai, master key tidak pernah keluar dari Android
// Keystore. Nilai lama dimigrasikan otomatis oleh plugin
// (`checkAndMigrateToEncrypted`) saat pertama kali dibaca.

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Opsi Android yang dipakai aplikasi ini.
///
/// Diekspor sebagai konstanta (bukan disembunyikan di dalam kelas) supaya
/// bisa diperiksa test: konfigurasi keamanan yang tidak bisa dibaca dari
/// API publik mudah "kembali ke default" tanpa ketahuan.
///
/// `keyCipherAlgorithm`/`storageCipherAlgorithm` sengaja TIDAK diset:
/// keduanya hanya dipakai pada jalur non-EncryptedSharedPreferences.
const kAndroidSecureStorageOptions = AndroidOptions(
  encryptedSharedPreferences: true,
);

/// Kontrak penyimpanan API key.
abstract interface class ApiKeyStore {
  /// Baca API key, `null` jika belum pernah disimpan.
  Future<String?> read();

  /// Simpan API key.
  Future<void> write(String value);

  /// Hapus API key.
  Future<void> delete();
}

/// Implementasi produksi memakai [FlutterSecureStorage].
///
/// Di Android data dienkripsi dengan Keystore (lihat
/// [kAndroidSecureStorageOptions]), di iOS memakai Keychain.
class SecureApiKeyStore implements ApiKeyStore {
  SecureApiKeyStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(aOptions: kAndroidSecureStorageOptions);

  /// Kunci penyimpanan; sengaja tidak diekspos ke layer lain.
  static const _storageKey = 'ai_api_key';

  final FlutterSecureStorage _storage;

  /// Opsi Android yang benar-benar dipakai instance ini.
  ///
  /// Hanya untuk verifikasi (test SEC-003); tidak dipakai kode produksi.
  AndroidOptions get androidOptions => _storage.aOptions;

  @override
  Future<String?> read() => _storage.read(key: _storageKey);

  @override
  Future<void> write(String value) =>
      _storage.write(key: _storageKey, value: value);

  @override
  Future<void> delete() => _storage.delete(key: _storageKey);
}
