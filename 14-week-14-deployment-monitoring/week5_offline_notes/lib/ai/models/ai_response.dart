// AI Response DTO untuk Google Gemini API.
//
// Model ini merepresentasikan response `generateContent`.

/// Response utama dari Google Gemini.
class AiResponse {
  const AiResponse({required this.candidates, this.promptFeedback});

  /// Daftar kandidat response (umumnya satu).
  final List<AiResponseCandidate> candidates;

  /// Feedback tentang prompt (mis. diblokir filter keamanan).
  final AiResponsePromptFeedback? promptFeedback;

  /// Factory constructor dari JSON.
  factory AiResponse.fromJson(Map<String, dynamic> json) {
    final rawCandidates = json['candidates'] as List<dynamic>? ?? const [];
    final rawFeedback = json['promptFeedback'];

    return AiResponse(
      candidates: rawCandidates
          .whereType<Map<String, dynamic>>()
          .map(AiResponseCandidate.fromJson)
          .toList(),
      promptFeedback: rawFeedback is Map<String, dynamic>
          ? AiResponsePromptFeedback.fromJson(rawFeedback)
          : null,
    );
  }

  /// Teks response pertama, `null` jika kosong.
  String? get firstText {
    if (candidates.isEmpty) return null;
    final parts = candidates.first.content.parts;
    if (parts.isEmpty) return null;
    return parts.first.text;
  }

  /// Apakah response berisi teks yang bisa ditampilkan.
  bool get isValid {
    final text = firstText;
    return text != null && text.trim().isNotEmpty;
  }
}

/// Satu kandidat response dari AI.
class AiResponseCandidate {
  const AiResponseCandidate({
    required this.content,
    required this.finishReason,
    required this.index,
    this.safetyRatings,
  });

  final AiResponseContent content;
  final String finishReason;
  final int index;
  final List<AiResponseSafetyRating>? safetyRatings;

  factory AiResponseCandidate.fromJson(Map<String, dynamic> json) {
    final rawContent = json['content'];
    final rawRatings = json['safetyRatings'];

    return AiResponseCandidate(
      content: rawContent is Map<String, dynamic>
          ? AiResponseContent.fromJson(rawContent)
          : const AiResponseContent(parts: []),
      finishReason: json['finishReason'] as String? ?? 'UNKNOWN',
      index: json['index'] as int? ?? 0,
      safetyRatings: rawRatings is List<dynamic>
          ? rawRatings
                .whereType<Map<String, dynamic>>()
                .map(AiResponseSafetyRating.fromJson)
                .toList()
          : null,
    );
  }
}

/// Konten dari kandidat response.
class AiResponseContent {
  const AiResponseContent({required this.parts, this.role});

  final List<AiResponsePart> parts;
  final String? role;

  factory AiResponseContent.fromJson(Map<String, dynamic> json) {
    final rawParts = json['parts'] as List<dynamic>? ?? const [];

    return AiResponseContent(
      parts: rawParts
          .whereType<Map<String, dynamic>>()
          .map(AiResponsePart.fromJson)
          .toList(),
      role: json['role'] as String?,
    );
  }
}

/// Bagian dari konten response (teks atau media).
class AiResponsePart {
  const AiResponsePart({this.text, this.inlineData});

  final String? text;
  final Map<String, dynamic>? inlineData;

  factory AiResponsePart.fromJson(Map<String, dynamic> json) => AiResponsePart(
    text: json['text'] as String?,
    inlineData: json['inlineData'] as Map<String, dynamic>?,
  );
}

/// Rating keamanan untuk konten.
class AiResponseSafetyRating {
  const AiResponseSafetyRating({
    required this.category,
    required this.probability,
  });

  final String category;

  /// `NEGLIGIBLE`, `LOW`, `MEDIUM`, atau `HIGH`.
  final String probability;

  factory AiResponseSafetyRating.fromJson(Map<String, dynamic> json) =>
      AiResponseSafetyRating(
        category: json['category'] as String? ?? 'UNKNOWN',
        probability: json['probability'] as String? ?? 'UNKNOWN',
      );
}

/// Feedback tentang prompt.
class AiResponsePromptFeedback {
  const AiResponsePromptFeedback({this.blockReason, this.safetyRatings});

  final String? blockReason;
  final List<AiResponseSafetyRating>? safetyRatings;

  factory AiResponsePromptFeedback.fromJson(Map<String, dynamic> json) {
    final rawRatings = json['safetyRatings'];

    return AiResponsePromptFeedback(
      blockReason: json['blockReason'] as String?,
      safetyRatings: rawRatings is List<dynamic>
          ? rawRatings
                .whereType<Map<String, dynamic>>()
                .map(AiResponseSafetyRating.fromJson)
                .toList()
          : null,
    );
  }
}
