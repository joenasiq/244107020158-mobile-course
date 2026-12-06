// Use case AddNote: satu operasi bisnis dengan aturan validasi.
//
// Lahir dari review minggu 8 (PR feat/notes-validation). Sebelum ada
// use case ini, aturan "judul tidak boleh kosong" hanya hidup di dialog
// notes_page.dart dan gagal diam-diam: tombol Simpan menutup dialog tanpa
// pesan, dan jalur lain (test, handler masa depan, edit-screen) bisa
// menyimpan catatan tanpa judul.
//
// Alasan aturan di domain, bukan di repository impl (usulan reviewer AI
// yang ditolak — lihat docs/ai-review-vs-keputusan.md di folder minggu 8):
//  - dependency rule: aturan bisnis milik domain; data layer hanyalah
//    penyimpan yang "bodoh" (menerima apa pun yang diperintahkan domain);
//  - NoteRepository diimplementasi juga oleh fake test — bila aturan
//    ada di impl, setiap fake harus meniru aturan itu (duplikasi logika).
//
// Kontrak tetap gaya record eksplisit (Refactoring Challenge #3):
// tidak ada exception mentah yang bocor ke presentation.
import '../../../../core/failures.dart';
import '../entities/note.dart';
import '../repositories/note_repository.dart';

class AddNote {
  const AddNote(this._repository);

  final NoteRepository _repository;

  /// Simpan catatan baru setelah memvalidasi [title] dan [body].
  ///
  /// Judul di-trim dulu; bila kosong (termasuk hanya spasi) dikembalikan
  /// [ValidationFailure] dan TIDAK ada catatan yang disimpan.
  Future<({Note? note, Failure? failure})> call({
    required String title,
    String body = '',
  }) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      return (
        note: null,
        failure: const ValidationFailure('Judul catatan tidak boleh kosong.'),
      );
    }
    return _repository.addNote(title: trimmedTitle, body: body.trim());
  }
}
