// Use case pencarian judul notes (domain layer — murni Dart).
//
// Refactoring Challenge minggu 9: filter pencarian dipindah ke use case
// murni agar bisa diunit-test tanpa widget dan dipanggil dari mana pun
// (mis. notifier, handler notifikasi di masa depan).
//
// Catatan: AI awalnya lupa case-insensitive (halusinasi).
// Perbaikan: gunakan toLowerCase() di keduanya.
import '../../../../core/failures.dart';
import '../entities/note.dart';
import '../repositories/note_repository.dart';

/// Use case pencarian catatan berdasarkan judul (case-insensitive).
class SearchNotes {
  const SearchNotes(this._repository);

  final NoteRepository _repository;

  /// Pencarian catatan dengan [query] (case-insensitive).
  /// Query kosong mengembalikan seluruh catatan.
  Future<({List<Note> notes, Failure? failure})> call(String query) async {
    final result = await _repository.fetchNotes();
    if (result.failure != null) {
      return (notes: const <Note>[], failure: result.failure);
    }

    final filtered = result.notes
        .where((note) => note.title.toLowerCase().contains(query.toLowerCase()))
        .toList();
    return (notes: filtered, failure: null);
  }
}
