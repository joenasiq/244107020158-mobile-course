// Bukti MERAH: test yang menuntut perilaku aman, dijalankan terhadap
// REKONSTRUKSI kode minggu 14 (bukan terhadap kode yang sudah diperbaiki).
//
// Kenapa berkas ini ada di `tool/probes/`, bukan di `test/`:
// Ia memang HARUS gagal. Kalau diletakkan di `test/`, gate `flutter test`
// akan selalu merah. Di sini ia dijalankan sekali secara sengaja:
//
//   flutter test tool/probes/red_baseline_test.dart
//
// lalu keluarannya disimpan di docs/evidence/tests-red.txt.
//
// Kenapa tidak cukup "test gagal karena belum bisa dikompilasi":
// kegagalan kompilasi hanya membuktikan API belum ada, bukan bahwa
// perilaku lama memang tidak aman. Berkas ini merekonstruksi perilaku
// lama APA ADANYA (URL `?key=`, opsi storage default, interceptor tanpa
// syarat) lalu menguji tiga klaim keamanan terhadapnya. Setiap kegagalan
// di bawah adalah bukti bahwa kode lama melanggar klaim tersebut.
//
// Isi rekonstruksi diambil dari kode minggu 14 (lihat baseline.txt:
// salinan identik, 0 beda hash).
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

/// Rekonstruksi `_sendRequest` minggu 14: API key di query string.
Uri legacyUrl({required String apiKey, required String model}) => Uri.parse(
  'https://generativelanguage.googleapis.com/v1beta/models/'
  '$model:generateContent?key=$apiKey',
);

/// Rekonstruksi `_messageForStatus` minggu 14: body server diteruskan.
String legacyMessageForStatus(int status, String body) {
  final decoded = jsonDecode(body);
  final message = (decoded as Map<String, dynamic>)['error']['message'];
  return message as String;
}

/// Rekonstruksi `createDio` minggu 14: interceptor tanpa syarat.
Dio legacyCreateDio() {
  final dio = Dio(BaseOptions(baseUrl: 'https://jsonplaceholder.typicode.com'));
  dio.interceptors.add(LogInterceptor(requestBody: true, responseBody: false));
  return dio;
}

const _kKey = 'DUMMY-KEY-RED-0123456789';

void main() {
  group('MERAH — kode minggu 14 melanggar klaim keamanan', () {
    test('SEC-001: URL lama memuat API key di query string', () {
      final url = legacyUrl(apiKey: _kKey, model: 'gemini-3.6-flash');

      // Klaim keamanan: key tidak boleh ada di URL.
      expect(url.toString(), isNot(contains(_kKey)));
      // Kegagalan di bawah ini yang diharapkan:
      //   Expected: not contains 'DUMMY-KEY-RED-...'
      //   Actual: 'https://...?key=DUMMY-KEY-RED-...'
    });

    test('SEC-002: pesan error lama memantulkan teks server', () {
      final message = legacyMessageForStatus(
        400,
        jsonEncode({
          'error': {'message': 'API key not valid. Please pass a valid key.'},
        }),
      );

      // Klaim keamanan: pesan ke pengguna tidak boleh berasal dari server.
      expect(message, isNot(contains('API key not valid')));
    });

    test('SEC-003: opsi storage default plugin bukan EncryptedSharedPreferences', () {
      // Klaim keamanan: jalur terenkripsi modern harus aktif secara eksplisit.
      expect(
        AndroidOptions.defaultOptions.toMap()['encryptedSharedPreferences'],
        'true',
      );
      // Nilai sebenarnya 'false' — inilah yang dipakai kode minggu 14
      // (`const FlutterSecureStorage()` tanpa aAndroidOptions).
    });

    test('SEC-005: interceptor log terpasang tanpa syarat', () {
      final dio = legacyCreateDio();

      // Klaim keamanan: tidak ada LogInterceptor di luar build debug.
      expect(dio.interceptors.whereType<LogInterceptor>(), isEmpty);
    });
  });
}
