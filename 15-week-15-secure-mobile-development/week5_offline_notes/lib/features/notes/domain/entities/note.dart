// Entity Note — objek bisnis MURNI (layer domain).
//
// Tanpa toMap/fromMap/toJson: mapping data (SQLite/JSON) TIDAK PERNAH
// tinggal di domain, hanya di model layer data (NoteModel). Inilah yang
// membedakan entity dari model dalam Clean Architecture — domain bebas
// dari teknologi penyimpanan, sehingga bisa di-unit-test murni.
class Note {
  const Note({
    this.id,
    required this.title,
    this.body = '',
    required this.updatedAt,
    this.dirty = false,
  });

  /// ID dari database. Null untuk catatan yang belum disimpan.
  final int? id;

  final String title;
  final String body;
  final DateTime updatedAt;

  /// Flag offline-first: true bila catatan belum tersinkron ke server.
  final bool dirty;
}
