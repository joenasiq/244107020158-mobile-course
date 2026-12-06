// Provider fitur posts (layer presentation).
//
// [forceOfflineProvider] juga tinggal di sini: ia adalah toggle global
// "simulasi offline" yang menggerakkan strategi offline-first (cache
// posts + antrean sync notes). Keputusan penempatannya (bukan di core,
// karena core wajib bebas import Riverpod) didokumentasikan di README
// bagian AI Verification Checklist.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/post.dart';
import '../../domain/repositories/post_repository.dart';
import '../../data/repositories/post_repository_impl.dart';

/// Data layer: implementasi repository disuntik ke kontrak domain.
final postRepositoryProvider = Provider<PostRepository>((ref) {
  return PostRepositoryImpl();
});

/// Toggle simulasi offline deterministik.
///
/// Dipakai demo & testing agar tidak bergantung kondisi Wi-Fi kelas:
/// saat aktif, aplikasi tidak melakukan panggilan jaringan sama sekali.
class ForceOfflineNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setForceOffline(bool value) => state = value;
}

final forceOfflineProvider = NotifierProvider<ForceOfflineNotifier, bool>(
  ForceOfflineNotifier.new,
);

/// Notifier cache posts dengan strategi cache-first.
///
/// Keputusan offline/online ada di presentation (read [forceOfflineProvider]),
/// mekanisme cache-first-nya ada di data layer ([PostRepositoryImpl]).
class PostsCacheNotifier extends AsyncNotifier<List<Post>> {
  @override
  Future<List<Post>> build() async {
    final result = await ref
        .watch(postRepositoryProvider)
        .loadCacheFirst(online: !ref.read(forceOfflineProvider));
    if (result.failure != null) throw result.failure!;
    return result.posts;
  }

  /// Segarkan cache dari jaringan. Saat offline/gagal, UI tetap
  /// menampilkan cache lama (layar tidak dikosongkan).
  Future<void> refresh() async {
    if (ref.read(forceOfflineProvider)) return;
    final result = await ref.read(postRepositoryProvider).refresh();
    if (result.failure != null) {
      // Gagal (misal offline): pertahankan data lama bila ada.
      if (!state.hasValue) {
        state = AsyncError(result.failure!, StackTrace.empty);
      }
      return;
    }
    state = AsyncData(result.posts);
  }
}

final postsCacheProvider =
    AsyncNotifierProvider<PostsCacheNotifier, List<Post>>(
      PostsCacheNotifier.new,
      retry: (retryCount, error) => null,
    );
