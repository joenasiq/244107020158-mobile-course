// Instance Dio terpusat (layer data — hanya dipakai repository posts).
//
// Dipindah dari `data/api_client.dart`. Diletakkan di data (bukan core)
// karena grep sterilitas melarang import `package:dio` di `lib/core` —
// core harus murni Dart.
import 'package:dio/dio.dart';

/// baseUrl dan timeout didefinisikan satu kali, tidak tersebar.
Dio createDio() {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://jsonplaceholder.typicode.com',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Accept': 'application/json'},
    ),
  );
  dio.interceptors.add(
    LogInterceptor(requestBody: true, responseBody: false),
  );
  return dio;
}
