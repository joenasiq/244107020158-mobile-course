// AI Providers (Riverpod).
//
// Menyediakan `AiService` dan state API key ke seluruh aplikasi
// lewat dependency injection, sehingga UI tidak membuat service
// sendiri-sendiri.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../ai_service.dart';

/// Provider `AiService` tunggal untuk aplikasi.
///
/// HTTP client di dalam service ditutup otomatis saat provider
/// di-dispose (mis. saat test selesai).
final aiServiceProvider = Provider<AiService>((ref) {
  final service = AiService();
  ref.onDispose(service.dispose);
  return service;
});

/// Apakah API key sudah tersedia.
///
/// Dipakai UI untuk menyembunyikan fitur AI selama key belum diatur.
/// Auto-retry dimatikan agar kegagalan baca secure storage langsung
/// tampil sebagai error, bukan spinner panjang.
final hasApiKeyProvider = FutureProvider<bool>(
  (ref) => ref.watch(aiServiceProvider).hasApiKey(),
  retry: (retryCount, error) => null,
);

/// Notifier untuk menyimpan/menghapus API key.
class AiApiKeyNotifier extends Notifier<AsyncValue<bool>> {
  @override
  AsyncValue<bool> build() => const AsyncData(false);

  /// Simpan API key baru lalu segarkan [hasApiKeyProvider].
  Future<void> saveApiKey(String key) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(aiServiceProvider).saveApiKey(key);
      ref.invalidate(hasApiKeyProvider);
      return true;
    });
  }

  /// Hapus API key lalu segarkan [hasApiKeyProvider].
  Future<void> deleteApiKey() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(aiServiceProvider).deleteApiKey();
      ref.invalidate(hasApiKeyProvider);
      return false;
    });
  }

  /// Cek ulang apakah API key tersedia.
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      return ref.read(aiServiceProvider).hasApiKey();
    });
  }
}

/// Provider notifier API key.
final aiApiKeyProvider = NotifierProvider<AiApiKeyNotifier, AsyncValue<bool>>(
  AiApiKeyNotifier.new,
);
