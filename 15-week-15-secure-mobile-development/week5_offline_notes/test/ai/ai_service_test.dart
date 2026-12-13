// Test AiService (Week 10).
//
// Strategi:
// - `ApiKeyStore` diganti implementasi in-memory → tidak menyentuh
//   secure storage native (tanpa mockito / build_runner).
// - `http.Client` diganti `MockClient` dari package:http → tidak ada
//   panggilan jaringan nyata, response bisa dikontrol per test.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:week5_offline_notes/ai/ai_service.dart';
import 'package:week5_offline_notes/ai/models/ai_request.dart';
import 'package:week5_offline_notes/ai/storage/api_key_store.dart';

/// Penyimpanan API key in-memory untuk test.
class _InMemoryApiKeyStore implements ApiKeyStore {
  _InMemoryApiKeyStore([this.value]);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async {
    this.value = value;
  }

  @override
  Future<void> delete() async {
    value = null;
  }
}

/// Body response Gemini yang valid.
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
      'index': 0,
    },
  ],
});

void main() {
  group('AiService — manajemen API key', () {
    late _InMemoryApiKeyStore store;
    late AiService service;

    setUp(() {
      store = _InMemoryApiKeyStore();
      service = AiService(keyStore: store);
    });

    test('saveApiKey menyimpan key (di-trim)', () async {
      await service.saveApiKey('  test-api-key-1234567890  ');
      expect(store.value, 'test-api-key-1234567890');
    });

    test('hasApiKey true jika key tersedia', () async {
      store.value = 'test-api-key';
      expect(await service.hasApiKey(), isTrue);
    });

    test('hasApiKey false jika key null', () async {
      expect(await service.hasApiKey(), isFalse);
    });

    test('hasApiKey false jika key kosong', () async {
      store.value = '   ';
      expect(await service.hasApiKey(), isFalse);
    });

    test('deleteApiKey menghapus key', () async {
      store.value = 'test-api-key';
      await service.deleteApiKey();
      expect(store.value, isNull);
    });
  });

  group('AiService — ask()', () {
    test('melempar AiException jika API key belum diatur', () async {
      final service = AiService(keyStore: _InMemoryApiKeyStore());

      expect(
        () => service.ask('Halo'),
        throwsA(
          isA<AiException>().having(
            (error) => error.message,
            'message',
            contains('API key belum diatur'),
          ),
        ),
      );
    });

    test('melempar AiException jika prompt kosong', () async {
      final service = AiService(keyStore: _InMemoryApiKeyStore('test-key'));

      expect(() => service.ask('   '), throwsA(isA<AiException>()));
    });

    test(
      'mengirim systemInstruction, prompt, dan config dengan benar',
      () async {
        String? capturedBody;
        Uri? capturedUrl;

        final service = AiService(
          keyStore: _InMemoryApiKeyStore('test-key'),
          httpClient: MockClient((request) async {
            capturedUrl = request.url;
            capturedBody = request.body;
            return http.Response(_successBody('Halo juga!'), 200);
          }),
        );

        final answer = await service.ask(
          'Halo',
          systemPrompt: 'Kamu asisten kampus.',
          temperature: 0.3,
          maxTokens: 64,
        );

        expect(answer, 'Halo juga!');

        final body = jsonDecode(capturedBody!) as Map<String, dynamic>;
        expect(
          body['systemInstruction']['parts'][0]['text'],
          'Kamu asisten kampus.',
        );
        expect(body['contents'][0]['role'], 'user');
        expect(body['contents'][0]['parts'][0]['text'], 'Halo');
        expect(body['generationConfig']['temperature'], 0.3);
        expect(body['generationConfig']['maxOutputTokens'], 64);

        // Minggu 15 (SEC-001): API key lewat HEADER, bukan query parameter.
        // Test lama di sini justru mengunci perilaku berbahaya
        // (`queryParameters['key'] == 'test-key'`) sehingga perbaikan
        // terlihat seperti regresi. Assertion-nya dibalik dengan sengaja.
        expect(capturedUrl!.query, isEmpty);
        expect(capturedUrl!.queryParameters.containsKey('key'), isFalse);
        expect(capturedUrl!.toString(), isNot(contains('test-key')));
        expect(capturedUrl!.path, contains('$kDefaultAiModel:generateContent'));
        expect(capturedBody, isNot(contains('test-key')));
      },
    );

    test('system prompt kosong tidak dikirim', () async {
      String? capturedBody;

      final service = AiService(
        keyStore: _InMemoryApiKeyStore('test-key'),
        httpClient: MockClient((request) async {
          capturedBody = request.body;
          return http.Response(_successBody('OK'), 200);
        }),
      );

      await service.ask('Halo', systemPrompt: '   ');

      final body = jsonDecode(capturedBody!) as Map<String, dynamic>;
      expect(body.containsKey('systemInstruction'), isFalse);
    });

    test('HTTP 429 → pesan kuota yang ramah', () async {
      final service = AiService(
        keyStore: _InMemoryApiKeyStore('test-key'),
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'error': {'message': 'Quota exceeded'},
            }),
            429,
          ),
        ),
      );

      expect(
        () => service.ask('Halo'),
        throwsA(
          isA<AiException>().having(
            (error) => error.message,
            'message',
            contains('Kuota'),
          ),
        ),
      );
    });

    test('HTTP 400 memakai pesan tetap, bukan teks server (SEC-002)', () async {
      final service = AiService(
        keyStore: _InMemoryApiKeyStore('test-key'),
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'error': {'message': 'API key not valid'},
            }),
            400,
          ),
        ),
      );

      // Test lama menuntut pesan server ('API key not valid') diteruskan
      // apa adanya. Itu yang diperbaiki minggu 15: body respons adalah data
      // tak terpercaya. Sekarang yang diuji adalah sebaliknya.
      expect(
        () => service.ask('Halo'),
        throwsA(
          isA<AiException>()
              .having(
                (error) => error.message,
                'message',
                contains('tidak valid'),
              )
              .having(
                (error) => error.message,
                'bukan teks server',
                isNot(contains('API key not valid')),
              ),
        ),
      );
    });

    test('HTTP 403 → pesan periksa API key', () async {
      final service = AiService(
        keyStore: _InMemoryApiKeyStore('test-key'),
        httpClient: MockClient((_) async => http.Response('{}', 403)),
      );

      expect(
        () => service.ask('Halo'),
        throwsA(
          isA<AiException>().having(
            (error) => error.message,
            'message',
            contains('API key tidak valid'),
          ),
        ),
      );
    });

    test('kandidat kosong → pesan ramah', () async {
      final service = AiService(
        keyStore: _InMemoryApiKeyStore('test-key'),
        httpClient: MockClient(
          (_) async => http.Response(jsonEncode({'candidates': []}), 200),
        ),
      );

      expect(
        () => service.ask('Halo'),
        throwsA(
          isA<AiException>().having(
            (error) => error.message,
            'message',
            contains('tidak mengembalikan'),
          ),
        ),
      );
    });

    test('finishReason SAFETY → pesan filter keamanan', () async {
      final service = AiService(
        keyStore: _InMemoryApiKeyStore('test-key'),
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'candidates': [
                {
                  'content': {'parts': <Object>[]},
                  'finishReason': 'SAFETY',
                },
              ],
            }),
            200,
          ),
        ),
      );

      expect(
        () => service.ask('Halo'),
        throwsA(
          isA<AiException>().having(
            (error) => error.message,
            'message',
            contains('filter keamanan'),
          ),
        ),
      );
    });

    test('SocketException → pesan koneksi', () async {
      final service = AiService(
        keyStore: _InMemoryApiKeyStore('test-key'),
        httpClient: MockClient(
          (_) async => throw const SocketException('offline'),
        ),
      );

      expect(
        () => service.ask('Halo'),
        throwsA(
          isA<AiException>().having(
            (error) => error.message,
            'message',
            contains('koneksi internet'),
          ),
        ),
      );
    });

    test('JSON rusak → pesan respons tidak terbaca', () async {
      final service = AiService(
        keyStore: _InMemoryApiKeyStore('test-key'),
        httpClient: MockClient((_) async => http.Response('bukan-json', 200)),
      );

      expect(
        () => service.ask('Halo'),
        throwsA(
          isA<AiException>().having(
            (error) => error.message,
            'message',
            contains('tidak dapat dibaca'),
          ),
        ),
      );
    });

    test('HTTP 404 → pesan model tidak ditemukan', () async {
      final service = AiService(
        keyStore: _InMemoryApiKeyStore('test-key'),
        httpClient: MockClient((_) async => http.Response('{}', 404)),
      );

      expect(
        () => service.ask('Halo'),
        throwsA(
          isA<AiException>().having(
            (error) => error.message,
            'message',
            contains('tidak ditemukan'),
          ),
        ),
      );
    });

    test('HTTP 503 → pesan layanan gangguan', () async {
      final service = AiService(
        keyStore: _InMemoryApiKeyStore('test-key'),
        httpClient: MockClient((_) async => http.Response('', 503)),
      );

      expect(
        () => service.ask('Halo'),
        throwsA(
          isA<AiException>().having(
            (error) => error.message,
            'message',
            contains('sedang gangguan'),
          ),
        ),
      );
    });

    // Timeout disimulasikan dengan melempar TimeoutException dari MockClient,
    // bukan dengan delay 30 detik nyata. Yang diuji adalah PEMETAAN error ke
    // pesan ramah, bukan durasi `_kRequestTimeout` itu sendiri.
    test('TimeoutException → pesan batas waktu', () async {
      final service = AiService(
        keyStore: _InMemoryApiKeyStore('test-key'),
        httpClient: MockClient((_) async => throw TimeoutException('slow')),
      );

      expect(
        () => service.ask('Halo'),
        throwsA(
          isA<AiException>().having(
            (error) => error.message,
            'message',
            contains('batas waktu'),
          ),
        ),
      );
    });

    test('http.ClientException → pesan koneksi gagal', () async {
      final service = AiService(
        keyStore: _InMemoryApiKeyStore('test-key'),
        httpClient: MockClient(
          (_) async => throw http.ClientException('broken pipe'),
        ),
      );

      expect(
        () => service.ask('Halo'),
        throwsA(
          isA<AiException>().having(
            (error) => error.message,
            'message',
            contains('Koneksi ke layanan AI gagal'),
          ),
        ),
      );
    });

    test('promptFeedback.blockReason → pesan pertanyaan diblokir', () async {
      final service = AiService(
        keyStore: _InMemoryApiKeyStore('test-key'),
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'promptFeedback': {'blockReason': 'SAFETY'},
              'candidates': <Object>[],
            }),
            200,
          ),
        ),
      );

      expect(
        () => service.ask('Halo'),
        throwsA(
          isA<AiException>().having(
            (error) => error.message,
            'message',
            contains('Pertanyaan diblokir'),
          ),
        ),
      );
    });

    test(
      'finishReason PROHIBITED_CONTENT → tetap pesan filter keamanan',
      () async {
        final service = AiService(
          keyStore: _InMemoryApiKeyStore('test-key'),
          httpClient: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'candidates': [
                  {
                    'content': {'parts': <Object>[]},
                    'finishReason': 'PROHIBITED_CONTENT',
                  },
                ],
              }),
              200,
            ),
          ),
        );

        expect(
          () => service.ask('Halo'),
          throwsA(
            isA<AiException>().having(
              (error) => error.message,
              'message',
              contains('filter keamanan'),
            ),
          ),
        );
      },
    );
  });

  // ==========================================================================
  // Regresi "model basi"
  //
  // Test ini lahir dari kejadian nyata pada pengerjaan Week 10: output AI
  // memakai nama model lama, lalu "diperbaiki" oleh developer dengan nama
  // model lama yang lain (`gemini-2.0-flash`). Keduanya sudah shutdown.
  // Analyzer dan test jaringan-palsu TIDAK bisa menangkap kelas bug ini,
  // karena nama model adalah fakta dunia nyata, bukan fakta bahasa Dart.
  // Satu-satunya pertahanan: daftar hitam + kebiasaan verifikasi ke
  // dokumen hidup (https://ai.google.dev/gemini-api/docs/deprecations).
  // ==========================================================================
  group('Model Gemini — regresi deprecation', () {
    test('model default tidak boleh model yang sudah shutdown', () {
      expect(kShutdownAiModels, isNot(contains(kDefaultAiModel)));
    });

    test('model default memakai string yang diverifikasi 6 Des 2026', () {
      // Klaim eksplisit agar perubahan model berikutnya disengaja,
      // bukan tanpa sadar. Perbarui test ini bersama dokumen resmi Google.
      expect(kDefaultAiModel, 'gemini-3.6-flash');
    });

    test('override model tetap mengirim nama yang diminta pemanggil', () async {
      Uri? capturedUrl;
      final service = AiService(
        keyStore: _InMemoryApiKeyStore('test-key'),
        httpClient: MockClient((request) async {
          capturedUrl = request.url;
          return http.Response(_successBody('OK'), 200);
        }),
      );

      await service.ask('Halo', model: 'gemini-3.5-flash-lite');

      expect(
        capturedUrl!.path,
        contains('gemini-3.5-flash-lite:generateContent'),
      );
    });
  });

  group('AiRequest — serialisasi JSON', () {
    test('contents + role + parts', () {
      const request = AiRequest(
        contents: [
          AiRequestContent(
            role: AiRequestRole.user,
            parts: [AiRequestPart.text('Hello')],
          ),
        ],
      );

      final json = request.toJson();
      final contents = json['contents'] as List<dynamic>;

      expect(contents.length, 1);
      expect(contents[0]['role'], 'user');
      expect(contents[0]['parts'][0]['text'], 'Hello');
    });

    test('systemInstruction tanpa role', () {
      const request = AiRequest(
        systemInstruction: AiRequestContent(
          parts: [AiRequestPart.text('Persona')],
        ),
        contents: [
          AiRequestContent(
            role: AiRequestRole.user,
            parts: [AiRequestPart.text('Halo')],
          ),
        ],
      );

      final system = request.toJson()['systemInstruction'];
      expect(system['parts'][0]['text'], 'Persona');
      expect(system.containsKey('role'), isFalse);
    });

    test('generationConfig hanya memuat field yang diisi', () {
      const request = AiRequest(
        contents: [
          AiRequestContent(
            role: AiRequestRole.user,
            parts: [AiRequestPart.text('Hello')],
          ),
        ],
        generationConfig: AiRequestGenerationConfig(
          temperature: 0.7,
          maxOutputTokens: 100,
        ),
      );

      final config = request.toJson()['generationConfig'];
      expect(config['temperature'], 0.7);
      expect(config['maxOutputTokens'], 100);
      expect(config.containsKey('topP'), isFalse);
    });

    test('inlineData untuk gambar', () {
      const part = AiRequestPart.inlineData({
        'mimeType': 'image/jpeg',
        'data': 'base64-data',
      });

      final json = part.toJson();
      expect(json['inlineData']['mimeType'], 'image/jpeg');
      expect(json['inlineData']['data'], 'base64-data');
      expect(json.containsKey('text'), isFalse);
    });
  });
}
