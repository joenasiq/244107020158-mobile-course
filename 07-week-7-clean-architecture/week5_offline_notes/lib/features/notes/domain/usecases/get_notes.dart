// Use case GetNotes: satu operasi bisnis — ambil daftar catatan.
//
// Kapan use case perlu? Bila operasi menggabungkan >1 repository atau
// punya aturan bisnis. GetNotes hari ini hanya meneruskan panggil,
// namun tetap dipertahankan sebagai PINTU MASUK DOMAIN yang stabil:
// aturan sorting/filtering yang tumbuh nanti cukup mengubah use case
// ini tanpa menyentuh presentation (Open/Closed Principle).
import '../../../../core/failures.dart';
import '../entities/note.dart';
import '../repositories/note_repository.dart';

class GetNotes {
  const GetNotes(this._repository);

  final NoteRepository _repository;

  Future<({List<Note> notes, Failure? failure})> call() =>
      _repository.fetchNotes();
}
