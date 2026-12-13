// Test keamanan transport API key (Minggu 15 — SEC-001 & SEC-002).
//
// Dua hal yang dibuktikan di sini:
//
// 1. **Tempat API key.** Sebelum perbaikan, `AiService` menempelkan key ke
//    query string (`?key=...`). Query string lebih mudah bocor daripada
//    header: ia tercatat di log proxy, riwayat URL, alat network, dan
//    pesan error yang menyertakan URL. Test ini mengunci perilaku aman:
//    key HANYA di header `x-goog-api-key`, tidak di query, tidak di body.
//
// 2. **Pesan error tidak memantulkan isi server.** Sebelum perbaikan,
//    `_messageForStatus` meneruskan `error.message` dari respons Gemini
//    apa adanya ke UI. Kalau server (atau proxy di tengah) memantulkan
//    nilai sensitif, teks itu sampai ke layar pengguna dan ke tangkapan
//    layar. Test ini mengunci perilaku aman: pesan SELALU pesan tetap
//    milik aplikasi, dan tidak pernah memuat key.
//
// Kedua test memakai `MockClient` (bukan jaringan nyata) dan API key
// dummy yang tidak pernah valid di Google.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:week5_offline_notes/ai/ai_service.dart';
import 'package:week5_offline_notes/ai/storage/api_key_store.dart';

/// API key dummy. Nilai ini sengaja mudah dicari di output test.
const _kDummyKey = 'DUMMY-KEY-BUKAN-RAHASIA-0123456789';

/// Penyimpanan API key in-memory (tanpa platform channel).
class _MemStore implements ApiKeyStore {
  _MemStore([this.value]);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async => this.value = value;

  @override
  Future<void> delete() async => value = null;
}

String _successBody(String text) => jsonEncode({
  'candidates': [
    {
      'content': {
        'parts': [
          {'text': text},
        ],
        'role': 'model',
      },
      'finishReason': 'STOP',
    },
  ],
});

void main() {
  group('SEC-001 — transport API key', () {
    test('API key dikirim lewat header x-goog-api-key', () async {
      http.Request? captured;
      final service = AiService(
        keyStore: _MemStore(_kDummyKey),
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response(_successBody('Halo juga!'), 200);
        }),
      );

      await service.ask('Halo');

      expect(captured, isNotNull);
      expect(captured!.headers['x-goog-api-key'], _kDummyKey);
    });

    test('API key TIDAK ada di query string maupun URL', () async {
      http.Request? captured;
      final service = AiService(
        keyStore: _MemStore(_kDummyKey),
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response(_successBody('OK'), 200);
        }),
      );

      await service.ask('Halo');

      expect(captured!.url.query, isEmpty);
      expect(captured!.url.queryParameters.containsKey('key'), isFalse);
      expect(captured!.url.toString(), isNot(contains(_kDummyKey)));
      expect(captured!.url.toString(), isNot(contains('key=')));
    });

    test('API key TIDAK ada di body permintaan', () async {
      http.Request? captured;
      final service = AiService(
        keyStore: _MemStore(_kDummyKey),
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response(_successBody('OK'), 200);
        }),
      );

      await service.ask('Halo');

      expect(captured!.body, isNot(contains(_kDummyKey)));
    });

    test('OCR juga memakai header, bukan query', () async {
      http.Request? captured;
      final service = AiService(
        keyStore: _MemStore(_kDummyKey),
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response(_successBody('teks'), 200);
        }),
      );

      // Berkas gambar minimal (isinya tidak dibaca server; yang diuji hanya
      // cara key dikirim).
      final tmp = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}w15-ocr.jpg',
      );
      addTearDown(() {
        if (tmp.existsSync()) tmp.deleteSync();
      });
      await tmp.writeAsBytes(const [0xFF, 0xD8, 0xFF, 0xD9]);

      await service.recognizeText(tmp);

      expect(captured!.headers['x-goog-api-key'], _kDummyKey);
      expect(captured!.url.query, isEmpty);
      expect(captured!.url.toString(), isNot(contains(_kDummyKey)));
    });
  });

  group('SEC-002 — pesan error tidak memantulkan isi server', () {
    test('HTTP 400 tidak meneruskan teks server apa adanya', () async {
      final service = AiService(
        keyStore: _MemStore(_kDummyKey),
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'error': {
                'message': 'API key not valid. Please pass a valid key.',
              },
            }),
            400,
          ),
        ),
      );

      await expectLater(
        () => service.ask('Halo'),
        throwsA(
          isA<AiException>()
              .having(
                (e) => e.message,
                'tidak memuat teks server',
                isNot(contains('API key not valid')),
              )
              .having(
                (e) => e.message,
                'tidak memuat teks server (2)',
                isNot(contains('Please pass')),
              ),
        ),
      );
    });

    test(
      'pesan error tidak memuat API key walau server memantulkannya',
      () async {
        final service = AiService(
          keyStore: _MemStore(_kDummyKey),
          httpClient: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'error': {'message': 'invalid key: $_kDummyKey'},
              }),
              400,
            ),
          ),
        );

        await expectLater(
          () => service.ask('Halo'),
          throwsA(
            isA<AiException>().having(
              (e) => e.message,
              'tidak memuat API key',
              isNot(contains(_kDummyKey)),
            ),
          ),
        );
      },
    );

    test('HTTP 500 tetap pesan tetap milik aplikasi', () async {
      final service = AiService(
        keyStore: _MemStore(_kDummyKey),
        httpClient: MockClient(
          (_) async => http.Response(
            '<html>Internal Server Error: stack trace ...</html>',
            500,
          ),
        ),
      );

      await expectLater(
        () => service.ask('Halo'),
        throwsA(
          isA<AiException>()
              .having((e) => e.message, 'tanpa HTML', isNot(contains('<')))
              .having(
                (e) => e.message,
                'tanpa stack',
                isNot(contains('stack')),
              ),
        ),
      );
    });
  });
}
