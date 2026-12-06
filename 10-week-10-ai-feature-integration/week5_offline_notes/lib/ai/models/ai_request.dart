// AI Request DTO untuk Google Gemini API.
//
// Model ini merepresentasikan request body `generateContent`.
// Dipakai untuk chat, OCR, dan fitur AI lain.
//
// Catatan keamanan: JANGAN PERNAH menyertakan data sensitif (NIK,
// nomor telepon, alamat) dalam prompt yang dikirim ke AI API.

/// Request body untuk Google Gemini `generateContent`.
///
/// ```json
/// {
///   "systemInstruction": {
///     "parts": [{"text": "Kamu adalah asisten kampus..."}]
///   },
///   "contents": [
///     {"role": "user", "parts": [{"text": "Halo"}]}
///   ],
///   "generationConfig": {"temperature": 0.7}
/// }
/// ```
class AiRequest {
  const AiRequest({
    required this.contents,
    this.systemInstruction,
    this.safetySettings,
    this.generationConfig,
  });

  /// Riwayat percakapan yang dikirim ke model.
  final List<AiRequestContent> contents;

  /// Instruksi sistem (persona/aturan), dikirim terpisah dari pesan
  /// pengguna agar tidak dianggap sebagai bagian percakapan.
  final AiRequestContent? systemInstruction;

  /// Pengaturan keamanan (opsional).
  final List<AiRequestSafetySetting>? safetySettings;

  /// Konfigurasi generasi (opsional).
  final AiRequestGenerationConfig? generationConfig;

  /// Konversi ke JSON untuk HTTP request.
  Map<String, dynamic> toJson() => {
    if (systemInstruction != null)
      'systemInstruction': systemInstruction!.toJson(),
    'contents': contents.map((content) => content.toJson()).toList(),
    if (safetySettings != null)
      'safetySettings': safetySettings!
          .map((setting) => setting.toJson())
          .toList(),
    if (generationConfig != null)
      'generationConfig': generationConfig!.toJson(),
  };
}

/// Satu unit konten dalam percakapan (user/model) atau instruksi sistem.
class AiRequestContent {
  const AiRequestContent({required this.parts, this.role});

  final AiRequestRole? role;
  final List<AiRequestPart> parts;

  Map<String, dynamic> toJson() => {
    if (role != null) 'role': role!.name,
    'parts': parts.map((part) => part.toJson()).toList(),
  };
}

/// Bagian dari konten: teks atau inline data (gambar).
class AiRequestPart {
  const AiRequestPart.text(String text) : this._(text: text);

  const AiRequestPart.inlineData(Map<String, dynamic> inlineData)
    : this._(inlineData: inlineData);

  const AiRequestPart._({this.text, this.inlineData});

  final String? text;
  final Map<String, dynamic>? inlineData;

  Map<String, dynamic> toJson() => {'text': ?text, 'inlineData': ?inlineData};
}

/// Role dalam percakapan Gemini.
enum AiRequestRole { user, model }

/// Pengaturan keamanan untuk AI request.
class AiRequestSafetySetting {
  const AiRequestSafetySetting({
    required this.category,
    required this.threshold,
  });

  final AiRequestSafetyCategory category;
  final AiRequestSafetyThreshold threshold;

  Map<String, dynamic> toJson() => {
    'category': category.name,
    'threshold': threshold.name,
  };
}

/// Kategori keamanan Gemini.
enum AiRequestSafetyCategory {
  harmCategorySexuallyExplicit,
  harmCategoryHateSpeech,
  harmCategoryHarassment,
  harmCategoryDangerousContent,
}

/// Ambang pemblokiran keamanan.
enum AiRequestSafetyThreshold {
  blockNone,
  blockOnlyHigh,
  blockMediumAndAbove,
  blockAll,
}

/// Konfigurasi generasi response.
class AiRequestGenerationConfig {
  const AiRequestGenerationConfig({
    this.temperature,
    this.topP,
    this.topK,
    this.maxOutputTokens,
    this.stopSequences,
  });

  /// Suhu (0.0-1.0): semakin tinggi semakin kreatif/acak.
  final double? temperature;

  /// Top-P sampling (0.0-1.0).
  final double? topP;

  /// Top-K sampling.
  final int? topK;

  /// Maksimal token output.
  final int? maxOutputTokens;

  /// Stop sequences (opsional).
  final List<String>? stopSequences;

  Map<String, dynamic> toJson() => {
    'temperature': ?temperature,
    'topP': ?topP,
    'topK': ?topK,
    'maxOutputTokens': ?maxOutputTokens,
    'stopSequences': ?stopSequences,
  };
}
