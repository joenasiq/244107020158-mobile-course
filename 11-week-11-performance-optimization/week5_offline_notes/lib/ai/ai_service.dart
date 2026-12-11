// AI Service — integrasi Google Gemini API.
//
// Fitur yang disediakan:
// - Chat / text generation (`ask`)
// - OCR / text extraction dari gambar (`recognizeText`)
//
// Prinsip keamanan & privasi:
// 1. API key TIDAK PERNAH ditulis di kode sumber atau di-commit.
// 2. API key disimpan di `flutter_secure_storage` (Keystore/Keychain).
// 3. API key tidak pernah ditampilkan kembali di UI setelah disimpan.
// 4. Hanya teks yang diketik pengguna yang dikirim ke API — tidak ada
//    data pribadi lain (NIK, nomor telepon, alamat) yang diambil
//    otomatis dari perangkat.
// 5. Semua kegagalan jaringan/HTTP dipetakan menjadi pesan yang ramah
//    pengguna, tanpa membocorkan detail internal.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'models/ai_request.dart';
import 'models/ai_response.dart';
import 'storage/api_key_store.dart';

/// Model default Gemini (multimodal: teks + gambar).
///
/// **Kenapa model ini, dan kenapa bukan `gemini-2.0-flash`:**
/// Verifikasi ke dokumentasi resmi pada 6 Desember 2026:
/// - https://ai.google.dev/gemini-api/docs/deprecations → `gemini-2.0-flash`
///   ada di tabel *Deprecated models* dengan tanggal shutdown **1 Juni 2026**
///   (sudah lewat), pengganti resmi: `gemini-3.6-flash`.
/// - https://ai.google.dev/gemini-api/docs/models → `gemini-2.0-flash`
///   bertanda "(Shut down)"; `gemini-3.6-flash` berbadge **Stable** dan
///   dipakai Google sebagai contoh model stabil.
///
/// Pelajaran yang dicatat di `docs/ai-log.md` §3.3: model lama usulan AI
/// diganti oleh model lama versi *saya*. Keduanya basi. Nama model tidak
/// bisa diverifikasi oleh compiler maupun test — hanya oleh dokumen hidup.
const kDefaultAiModel = 'gemini-3.6-flash';

/// Model yang **tidak boleh** dipakai lagi (sudah shutdown per
/// 6 Desember 2026). Dipakai test regresi di `test/ai/ai_service_test.dart`
/// agar kesalahan "model basi" tidak terulang diam-diam.
const kShutdownAiModels = <String>[
  'gemini-pro',
  'gemini-1.5-flash',
  'gemini-2.0-flash',
  'gemini-2.0-flash-lite',
  'gemini-2.5-flash',
  'gemini-2.5-pro',
];

/// Base URL Gemini API.
const _kGeminiApiBase =
    'https://generativelanguage.googleapis.com/v1beta/models';

/// Batas waktu satu permintaan AI.
const _kRequestTimeout = Duration(seconds: 30);

/// Error yang aman ditampilkan ke pengguna.
///
/// Pesannya sudah ramah pengguna dan tidak memuat API key,
/// stack trace, atau detail internal.
class AiException implements Exception {
  const AiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Service untuk berinteraksi dengan Google Gemini API.
class AiService {
  AiService({ApiKeyStore? keyStore, http.Client? httpClient})
    : _keyStore = keyStore ?? SecureApiKeyStore(),
      _httpClient = httpClient ?? http.Client();

  final ApiKeyStore _keyStore;
  final http.Client _httpClient;

  // ==========================================================================
  // Manajemen API Key
  // ==========================================================================

  /// Simpan API key ke secure storage.
  Future<void> saveApiKey(String key) => _keyStore.write(key.trim());

  /// Hapus API key dari secure storage.
  Future<void> deleteApiKey() => _keyStore.delete();

  /// Apakah API key sudah tersedia.
  Future<bool> hasApiKey() async {
    final key = await _keyStore.read();
    return key != null && key.trim().isNotEmpty;
  }

  /// Ambil API key atau lempar [AiException] bila belum diatur.
  Future<String> _requireApiKey() async {
    final key = await _keyStore.read();
    if (key == null || key.trim().isEmpty) {
      throw const AiException(
        'API key belum diatur. Buka Pengaturan → AI API Key.',
      );
    }
    return key.trim();
  }

  // ==========================================================================
  // Chat (text generation)
  // ==========================================================================

  /// Kirim pertanyaan ke AI dan kembalikan jawaban teks.
  ///
  /// [prompt] pertanyaan pengguna, [systemPrompt] persona/aturan,
  /// [temperature] 0.0–1.0, [maxTokens] batas panjang jawaban.
  ///
  /// Melempar [AiException] dengan pesan ramah pengguna bila gagal.
  Future<String> ask(
    String prompt, {
    String? systemPrompt,
    double temperature = 0.7,
    int? maxTokens,
    String model = kDefaultAiModel,
  }) async {
    final apiKey = await _requireApiKey();
    final trimmedPrompt = prompt.trim();

    if (trimmedPrompt.isEmpty) {
      throw const AiException('Pesan tidak boleh kosong.');
    }

    final trimmedSystemPrompt = systemPrompt?.trim();

    final request = AiRequest(
      systemInstruction:
          (trimmedSystemPrompt == null || trimmedSystemPrompt.isEmpty)
          ? null
          : AiRequestContent(parts: [AiRequestPart.text(trimmedSystemPrompt)]),
      contents: [
        AiRequestContent(
          role: AiRequestRole.user,
          parts: [AiRequestPart.text(trimmedPrompt)],
        ),
      ],
      generationConfig: AiRequestGenerationConfig(
        temperature: temperature,
        maxOutputTokens: maxTokens,
      ),
    );

    return _sendRequest(apiKey: apiKey, model: model, request: request);
  }

  // ==========================================================================
  // OCR (multimodal: teks + gambar)
  // ==========================================================================

  /// Ekstrak teks dari gambar memakai model multimodal Gemini.
  Future<String> recognizeText(
    File imageFile, {
    String? prompt,
    String model = kDefaultAiModel,
  }) async {
    final apiKey = await _requireApiKey();

    final bytes = await imageFile.readAsBytes();
    final base64Image = base64Encode(bytes);

    final parts = <AiRequestPart>[
      AiRequestPart.inlineData({'mimeType': 'image/jpeg', 'data': base64Image}),
      AiRequestPart.text(
        (prompt == null || prompt.trim().isEmpty)
            ? 'Ekstrak seluruh teks yang terlihat pada gambar ini.'
            : prompt.trim(),
      ),
    ];

    final request = AiRequest(
      contents: [AiRequestContent(role: AiRequestRole.user, parts: parts)],
    );

    return _sendRequest(apiKey: apiKey, model: model, request: request);
  }

  // ==========================================================================
  // HTTP internal
  // ==========================================================================

  /// Kirim request ke Gemini dan ubah semua kegagalan menjadi [AiException].
  Future<String> _sendRequest({
    required String apiKey,
    required String model,
    required AiRequest request,
  }) async {
    final url = Uri.parse(
      '$_kGeminiApiBase/$model:generateContent?key=$apiKey',
    );

    http.Response response;
    try {
      response = await _httpClient
          .post(
            url,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(request.toJson()),
          )
          .timeout(_kRequestTimeout);
    } on TimeoutException {
      throw const AiException(
        'Permintaan AI melebihi batas waktu. Periksa koneksi lalu coba lagi.',
      );
    } on SocketException {
      throw const AiException(
        'Tidak ada koneksi internet. Periksa koneksi lalu coba lagi.',
      );
    } on http.ClientException {
      throw const AiException(
        'Koneksi ke layanan AI gagal. Coba lagi sebentar lagi.',
      );
    }

    if (response.statusCode != 200) {
      throw AiException(_messageForStatus(response.statusCode, response.body));
    }

    final AiResponse aiResponse;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Bukan objek JSON');
      }
      aiResponse = AiResponse.fromJson(decoded);
    } on FormatException {
      throw const AiException(
        'Respons AI tidak dapat dibaca. Coba lagi nanti.',
      );
    }

    final promptBlock = aiResponse.promptFeedback?.blockReason;
    if (promptBlock != null && promptBlock.isNotEmpty) {
      throw const AiException(
        'Pertanyaan diblokir oleh filter keamanan AI. Ubah pertanyaan Anda.',
      );
    }

    if (aiResponse.candidates.isEmpty) {
      throw const AiException(
        'AI tidak mengembalikan jawaban. Coba ubah pertanyaan.',
      );
    }

    final candidate = aiResponse.candidates.first;
    if (candidate.finishReason == 'SAFETY' ||
        candidate.finishReason == 'PROHIBITED_CONTENT' ||
        candidate.finishReason == 'BLOCKLIST') {
      throw const AiException(
        'Jawaban diblokir oleh filter keamanan AI. Ubah pertanyaan Anda.',
      );
    }

    if (!aiResponse.isValid) {
      throw const AiException(
        'Respons AI kosong. Coba tanyakan dengan kalimat lain.',
      );
    }

    return aiResponse.firstText!.trim();
  }

  /// Petakan status HTTP menjadi pesan ramah pengguna.
  String _messageForStatus(int status, String body) {
    final apiMessage = _extractApiMessage(body);

    switch (status) {
      case 400:
        return apiMessage ?? 'Permintaan AI tidak valid.';
      case 401:
      case 403:
        return 'API key tidak valid atau tidak punya akses. '
            'Periksa kembali API key di Pengaturan.';
      case 404:
        return 'Model AI tidak ditemukan. Periksa pengaturan model.';
      case 429:
        return 'Kuota AI habis atau terlalu banyak permintaan. '
            'Tunggu sebentar lalu coba lagi.';
      case 500:
      case 502:
      case 503:
      case 504:
        return 'Layanan AI sedang gangguan. Coba lagi nanti.';
      default:
        return apiMessage ?? 'Layanan AI error ($status). Coba lagi.';
    }
  }

  /// Ambil pesan error dari body JSON Gemini (bila ada).
  String? _extractApiMessage(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final error = decoded['error'];
        if (error is Map<String, dynamic>) {
          final message = error['message'];
          if (message is String && message.trim().isNotEmpty) {
            return message.trim();
          }
        }
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  /// Tutup HTTP client (dipanggil saat provider di-dispose).
  void dispose() => _httpClient.close();
}
