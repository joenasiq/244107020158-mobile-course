// Entity Post — objek bisnis MURNI (layer domain).
//
// Data dari endpoint JSONPlaceholder `GET /posts`, dipakai strategi
// cache-first: payload disimpan di tabel `cached_posts` agar tetap
// bisa dibaca saat aplikasi offline. Tanpa to/fromJson di sini —
// mapping tinggal di [PostModel] (layer data).
class Post {
  const Post({
    required this.id,
    required this.title,
    this.body = '',
  });

  final int id;
  final String title;
  final String body;
}
