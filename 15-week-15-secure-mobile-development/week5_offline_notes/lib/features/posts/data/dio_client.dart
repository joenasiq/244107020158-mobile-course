// Instance Dio terpusat (layer data — hanya dipakai repository posts).
//
// Dipindah dari `data/api_client.dart`. Diletakkan di data (bukan core)
// karena grep sterilitas melarang import `package:dio` di `lib/core` —
// core harus murni Dart.
//
// **Minggu 15 (SEC-005) — log HTTP hanya dipasang di build debug.**
//
// Sebelumnya `LogInterceptor(requestBody: true)` dipasang TANPA SYARAT,
// jadi ia ikut terpasang di semua build. Dampaknya diukur di perangkat
// (docs/evidence/device-logging-probe.txt), bukan diperkirakan:
//
//   build DEBUG   : jalur produksi ini mencetak
//                   "*** Request ***" + URL + header + body ke logcat.
//   build RILIS   : tidak mencetak — TETAPI bukan karena ada kontrol di
//                   aplikasi ini. dio 5.11.1 membungkus `print` milik
//                   `logPrint` bawaannya di dalam `assert`
//                   (log.dart baris 180), dan `assert` dibuang di build
//                   rilis. Kontrol D pada evidence di atas menunjukkan
//                   bahwa mengganti `logPrint` dengan satu fungsi biasa
//                   sudah cukup membuatnya mencetak lagi di build rilis.
//
// Jadi alasan perbaikan ini bukan "menutup kebocoran rilis", melainkan:
// build debug/profile (yang dipegang penguji dan dipakai saat demo)
// memang membocorkan, dan perilaku rilis bergantung pada detail internal
// pustaka yang tidak kita kendalikan.
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Membuat [Dio] dengan konfigurasi terpusat.
///
/// [enableLogging] `null` (default) berarti mengikuti [kDebugMode].
/// Parameter eksplisit dipakai test untuk membuktikan kedua cabang tanpa
/// harus mengubah mode build.
Dio createDio({bool? enableLogging}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://jsonplaceholder.typicode.com',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Accept': 'application/json'},
    ),
  );

  final shouldLog = enableLogging ?? kDebugMode;
  if (shouldLog) {
    // `responseBody: false`: body respons tidak perlu masuk log dan bisa
    // memuat data yang lebih besar dari yang dibutuhkan.
    dio.interceptors.add(
      LogInterceptor(requestBody: true, responseBody: false),
    );
  }

  return dio;
}
