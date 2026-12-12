// Chat Message model untuk fitur chat AI.
//
// Model ini merepresentasikan satu pesan dalam percakapan dengan AI.
//
// Catatan desain: konstruktor ditandai `const` dan `timestamp` WAJIB
// diisi oleh pemanggil (bukan default `DateTime.now()` di dalam
// konstruktor). Default `DateTime.now()` di initializer list membuat
// konstruktor TIDAK BISA const sama sekali — itu yang diperbaiki di
// sini.
//
// PENTING (hasil verifikasi analyzer, bukan asumsi): meskipun
// konstruktor ini sah ditandai `const`, ia tidak pernah bisa
// di-invokasi sebagai const, karena `DateTime` di Dart tidak punya
// const constructor — analyzer menolak `const DateTime(2026, 1, 1)`.
// Jadi `const` di sini menyatakan niat (immutable value object) dan
// mencegah regresi default `DateTime.now()`, bukan sebagai cache.
// Bila suatu saat benar-benar butuh const-invocation, satu-satunya
// jalan adalah menyimpan epoch millis sebagai `int`, bukan `DateTime`.

import 'package:flutter/foundation.dart';

/// Role pengirim dalam percakapan.
enum MessageRole {
  /// Pesan dari pengguna.
  user,

  /// Pesan dari AI/assistant.
  assistant,

  /// Pesan sistem (mis. error, info).
  system,
}

/// Satu pesan dalam percakapan chat.
///
/// Setiap pesan memiliki:
/// - [role]: siapa yang mengirim (user/assistant/system)
/// - [content]: isi pesan (teks)
/// - [timestamp]: waktu pesan dibuat
/// - [isLoading]: apakah pesan masih diproses (placeholder streaming)
/// - [error]: pesan error bila permintaan gagal
@immutable
class ChatMessage {
  const ChatMessage({
    required this.role,
    required this.content,
    required this.timestamp,
    this.isLoading = false,
    this.error,
  });

  /// Role pengirim pesan.
  final MessageRole role;

  /// Konten pesan (teks).
  final String content;

  /// Waktu pesan dibuat.
  final DateTime timestamp;

  /// Apakah pesan masih diproses (bubble loading).
  final bool isLoading;

  /// Pesan error bila permintaan ke AI gagal.
  final String? error;

  /// Cek apakah pesan dari pengguna.
  bool get isUser => role == MessageRole.user;

  /// Cek apakah pesan dari AI.
  bool get isAssistant => role == MessageRole.assistant;

  /// Cek apakah pesan sistem.
  bool get isSystem => role == MessageRole.system;

  /// Cek apakah pesan gagal.
  bool get hasError => error != null;

  /// Salinan dengan sebagian field diganti (dipakai saat response tiba).
  ChatMessage copyWith({String? content, bool? isLoading, String? error}) {
    return ChatMessage(
      role: role,
      content: content ?? this.content,
      timestamp: timestamp,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }

  @override
  String toString() => '${role.name}: $content';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChatMessage &&
          other.role == role &&
          other.content == content &&
          other.timestamp == timestamp &&
          other.isLoading == isLoading &&
          other.error == error);

  @override
  int get hashCode => Object.hash(role, content, timestamp, isLoading, error);
}
