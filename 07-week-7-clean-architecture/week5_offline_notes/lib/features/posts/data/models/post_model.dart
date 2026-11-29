// Model Post (layer data) — SATU-SATUNYA tempat mapping JSON.
//
// Entity [Post] (domain) tetap murni; [PostModel] mewarisi [Post]
// (Liskov Substitution) dan menyediakan to/fromJson + [toEntity].
import '../../domain/entities/post.dart';

class PostModel extends Post {
  const PostModel({
    required super.id,
    required super.title,
    super.body = '',
  });

  /// Null-safe: field yang hilang bernilai fallback aman (0 / '').
  factory PostModel.fromJson(Map<String, dynamic> json) {
    return PostModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
      };

  /// Konversi ke entity domain murni (tanpa mapping).
  Post toEntity() => Post(id: id, title: title, body: body);
}
