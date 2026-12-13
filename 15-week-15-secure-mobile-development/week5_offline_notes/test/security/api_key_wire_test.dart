// Test transport API key di atas SOCKET NYATA (Minggu 15 — SEC-001).
//
// Kenapa tidak cukup `MockClient`:
// `MockClient` memotong permintaan di level Dart sebelum apa pun
// diserialisasi. Test itu membuktikan objek permintaan, tetapi tidak
// membuktikan byte yang benar-benar dikirim. Test ini menutup celah itu:
//
//   AiService  ->  http.Client  ->  TCP  ->  HttpServer lokal
//
// Server lokal menerima HTTP sungguhan dan membaca:
//   - request line (path + query) apa adanya,
//   - header apa adanya.
//
// Satu-satunya hal yang diubah test adalah tujuan koneksi (skema/host/port
// diganti ke 127.0.0.1) supaya tidak menghubungi Google. Header dan query
// TIDAK disentuh — keduanya justru yang diperiksa.
//
// Catatan: ini tetap bukan pengamatan jaringan pasif (butuh root/mitmproxy
// di perangkat). Yang dibuktikan adalah isi permintaan yang keluar dari
// `http.Client`, yaitu lapisan tempat kebocoran query string terjadi.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:week5_offline_notes/ai/ai_service.dart';
import 'package:week5_offline_notes/ai/storage/api_key_store.dart';

const _kDummyKey = 'DUMMY-KEY-WIRE-0123456789';

class _MemStore implements ApiKeyStore {
  _MemStore(this.value);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async => this.value = value;

  @override
  Future<void> delete() async => value = null;
}

/// Client yang meneruskan permintaan ke server lokal, tanpa mengubah
/// header/query. Hanya skema, host, dan port yang dialihkan.
///
/// `BaseRequest.url` bersifat final di http 1.6.0, jadi permintaan disalin
/// ke instance baru. Header dan body disalin apa adanya; hanya
/// `content-length` yang dibuang karena body disalin ulang.
class _RedirectToLocal extends http.BaseClient {
  _RedirectToLocal(this._inner, this._port);

  final http.Client _inner;
  final int _port;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final target = request.url.replace(
      scheme: 'http',
      host: '127.0.0.1',
      port: _port,
    );

    final copy = http.Request(request.method, target)
      ..followRedirects = request.followRedirects
      ..maxRedirects = request.maxRedirects
      ..persistentConnection = request.persistentConnection;

    request.headers.forEach((name, value) {
      if (name.toLowerCase() == 'content-length') return;
      copy.headers[name] = value;
    });

    if (request is http.Request) {
      copy.bodyBytes = request.bodyBytes;
    }

    return _inner.send(copy);
  }
}

/// Rekaman satu permintaan seperti yang diterima server.
class _Captured {
  _Captured(this.method, this.uri, this.headers);

  final String method;
  final String uri;
  final Map<String, String> headers;

  /// Nilai header (nama header HTTP tidak peka huruf besar/kecil).
  String? header(String name) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == name.toLowerCase()) return entry.value;
    }
    return null;
  }
}

void main() {
  late HttpServer server;
  late _Captured captured;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    // ignore: unawaited_futures
    server.forEach((request) async {
      final received = <String, String>{};
      request.headers.forEach((name, values) {
        received[name.toLowerCase()] = values.join(', ');
      });
      captured = _Captured(request.method, request.uri.toString(), received);

      // Balasan minimal yang sah untuk Gemini (satu kandidat teks).
      request.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Halo juga!'},
                  ],
                  'role': 'model',
                },
                'finishReason': 'STOP',
              },
            ],
          }),
        );
      await request.response.close();
    });
  });

  tearDown(() async => server.close(force: true));

  AiService buildService() => AiService(
    keyStore: _MemStore(_kDummyKey),
    httpClient: _RedirectToLocal(IOClient(), server.port),
  );

  group('SEC-001 — API key pada HTTP sungguhan', () {
    test('server menerima key di header x-goog-api-key', () async {
      final reply = await buildService().ask('Halo');

      expect(reply, 'Halo juga!');
      expect(captured.method, 'POST');
      expect(captured.header('x-goog-api-key'), _kDummyKey);
    });

    test('request line di socket tidak memuat key maupun ?key=', () async {
      await buildService().ask('Halo');

      // `uri` di sini adalah target permintaan apa adanya dari socket.
      expect(captured.uri, isNot(contains(_kDummyKey)));
      expect(captured.uri, isNot(contains('key=')));
      expect(captured.uri, isNot(contains('?')));
      expect(captured.uri, contains(':generateContent'));
    });

    test('header lain tidak menyelipkan key', () async {
      await buildService().ask('Halo');

      final leakedHeaders = captured.headers.entries
          .where((e) => e.key != 'x-goog-api-key')
          .where((e) => e.value.contains(_kDummyKey))
          .map((e) => e.key)
          .toList();
      expect(leakedHeaders, isEmpty);
    });
  });
}
