// Kontrak repository posts (layer domain — ABSTRAK).
//
// Domain hanya tahu APA yang dibutuhkan (posts ter-cache, refresh
// jaringan), bukan BAGAIMANA (Dio, tabel SQLite). Implementasi
// [PostRepositoryImpl] di layer data memegang strategi cache-first.
import '../entities/post.dart';

import 'package:week5_offline_notes/core/failures.dart';

abstract class PostRepository {
  /// Cache-first: kembalikan cache lokal seketika agar UI tidak blank
  /// saat offline; bila [online], segarkan dari jaringan di background
  /// dan simpan hasilnya untuk kunjungan berikutnya.
  Future<({List<Post> posts, Failure? failure})> loadCacheFirst({
    required bool online,
  });

  /// Segarkan dari jaringan secara eksplisit (pull-to-refresh); hasil
  /// disimpan ke cache. Kegagalan dikemas [NetworkFailure], bukan
  /// exception mentah (Refactoring Challenge #3).
  Future<({List<Post> posts, Failure? failure})> refresh();
}
