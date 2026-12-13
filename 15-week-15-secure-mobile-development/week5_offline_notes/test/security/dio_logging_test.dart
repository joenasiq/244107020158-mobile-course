// Test redaksi log HTTP (Minggu 15 — SEC-005).
//
// Sebelum perbaikan, `createDio()` SELALU memasang
// `LogInterceptor(requestBody: true, responseBody: false)`. Interceptor
// itu mencetak URL, header, dan body permintaan ke logcat.
//
// Yang dibuktikan di perangkat (docs/evidence/device-logging-probe.txt):
//   - build DEBUG: jalur produksi ini benar-benar mencetak
//     "*** Request ***" + URI + header ke logcat;
//   - build RILIS: tidak mencetak, tetapi hanya karena dio 5.11.1
//     membungkus `print` bawaannya di dalam `assert`, yang dibuang di
//     build rilis. Itu detail internal pustaka, bukan kontrol aplikasi —
//     mengganti `logPrint` dengan fungsi biasa sudah cukup membuatnya
//     mencetak lagi di rilis (kontrol D pada evidence).
//
// Perbaikan: interceptor hanya dipasang bila `enableLogging` true, dan
// default-nya `kDebugMode`. Test di bawah mengunci kontrak itu.
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/features/posts/data/dio_client.dart';

int _logInterceptorCount(Dio dio) =>
    dio.interceptors.whereType<LogInterceptor>().length;

void main() {
  group('SEC-005 — log HTTP hanya dipasang saat diminta', () {
    test('enableLogging: false tidak memasang LogInterceptor', () {
      expect(_logInterceptorCount(createDio(enableLogging: false)), 0);
    });

    test('enableLogging: true memasang tepat satu LogInterceptor', () {
      expect(_logInterceptorCount(createDio(enableLogging: true)), 1);
    });

    test('default mengikuti kDebugMode', () {
      // Di `flutter test` kDebugMode == true, jadi default memasang log.
      // Yang penting bukan nilai true-nya, melainkan bahwa default
      // DIKENDALIKAN oleh kDebugMode dan bukan selalu true. Cabang rilis
      // (kDebugMode == false) diuji terpisah di perangkat, karena VM test
      // tidak bisa mengubah kDebugMode.
      expect(kDebugMode, isTrue);
      expect(_logInterceptorCount(createDio()), 1);
    });

    test('interceptor tidak menyalakan responseBody (data server)', () {
      final dio = createDio(enableLogging: true);
      final interceptor = dio.interceptors.whereType<LogInterceptor>().single;
      expect(interceptor.responseBody, isFalse);
    });
  });
}
