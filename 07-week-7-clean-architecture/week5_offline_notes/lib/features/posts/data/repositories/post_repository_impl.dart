// Implementasi [PostRepository] — strategi cache-first offline-first
// (layer data).
//
// Dipisah dari fitur notes: fitur notes fokus CRUD + antrean dirty,
// fitur posts fokus baca jaringan + cache lokal. Tiga mekanisme inti
// offline-first tinggal di sini:
//  1. Cache-first read     -> loadCacheFirst()
//  2. Refresh background   -> _refreshInBackground()
//  3. Penyimpanan cache    -> readCachedPosts / saveCachedPosts
//
// Kesalahan jaringan/SQLite dikemas [NetworkFailure]/[LocalFailure]
// (bukan exception mentah) sesuai Refactoring Challenge #3. `openDb`
// dan [Dio] diinjeksikan agar test memakai fake tanpa SQLite/jaringan.
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/failures.dart';
import '../../../notes/data/db.dart';
import '../../domain/entities/post.dart';
import '../../domain/repositories/post_repository.dart';
import '../dio_client.dart';
import '../models/post_model.dart';

class PostRepositoryImpl implements PostRepository {
  PostRepositoryImpl({
    Future<Database> Function()? openDb,
    Dio? dio,
  })  : _openDb = openDb ?? openNotesDb,
        _dio = dio ?? createDio();

  final Future<Database> Function() _openDb;
  final Dio _dio;

  @override
  Future<({List<Post> posts, Failure? failure})> loadCacheFirst({
    required bool online,
  }) async {
    final cached = await _readCached();
    if (cached.failure != null) {
      return (posts: const <Post>[], failure: cached.failure);
    }

    // Jangan sentuh jaringan bila aplikasi sedang offline.
    if (online) {
      unawaited(_refreshInBackground());
    }
    return (posts: cached.posts, failure: null);
  }

  @override
  Future<({List<Post> posts, Failure? failure})> refresh() async {
    try {
      final posts = await _fetchRemote();
      await _saveCached(posts);
      return (posts: posts, failure: null);
    } catch (_) {
      return (
        posts: const <Post>[],
        failure: NetworkFailure(
            'Gagal memuat data dari jaringan. Gunakan cache lokal.'),
      );
    }
  }

  // ─── Detail teknis (privat) ───────────────────────────────────────

  /// Membaca seluruh cache posts dari tabel `cached_posts`.
  Future<({List<Post> posts, Failure? failure})> _readCached() async {
    try {
      final db = await _openDb();
      final rows = await db.query('cached_posts', orderBy: 'id ASC');
      final posts = rows
          .map((row) {
            final payload = row['payload'] as String? ?? '{}';
            return PostModel.fromJson(jsonDecode(payload)).toEntity();
          })
          .toList();
      return (posts: posts, failure: null);
    } catch (e) {
      return (
        posts: const <Post>[],
        failure: LocalFailure('Gagal membaca cache posts lokal.'),
      );
    }
  }

  /// Menyimpan hasil terbaru ke cache (mengganti seluruh isi lama).
  Future<void> _saveCached(List<Post> posts) async {
    final db = await _openDb();
    final cachedAt = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.delete('cached_posts');
      for (final post in posts) {
        await txn.insert(
          'cached_posts',
          {
            'id': post.id,
            'payload': jsonEncode(PostModel(
              id: post.id,
              title: post.title,
              body: post.body,
            ).toJson()),
            'cached_at': cachedAt,
          },
        );
      }
    });
  }

  /// Ambil posts terbaru dari jaringan melalui Dio.
  Future<List<Post>> _fetchRemote() async {
    final response = await _dio.get<List>('/posts');
    final data = response.data ?? const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map((json) => PostModel.fromJson(json).toEntity())
        .toList();
  }

  /// Refresh background: fetch Dio -> simpan ke cached_posts.
  /// Kegagalan (offline) tidak dibalikkan ke UI; cache lama dipertahankan.
  Future<void> _refreshInBackground() async {
    try {
      final posts = await _fetchRemote();
      await _saveCached(posts);
    } catch (_) {
      // Gagal (offline/error jaringan): pertahankan cache lama,
      // akan dicoba lagi pada refresh berikutnya.
    }
  }
}
