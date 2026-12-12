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

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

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
/// Di Android data dienkripsi dengan Keystore, di iOS memakai Keychain.
class SecureApiKeyStore implements ApiKeyStore {
  SecureApiKeyStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  /// Kunci penyimpanan; sengaja tidak diekspos ke layer lain.
  static const _storageKey = 'ai_api_key';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: _storageKey);

  @override
  Future<void> write(String value) =>
      _storage.write(key: _storageKey, value: value);

  @override
  Future<void> delete() => _storage.delete(key: _storageKey);
}
