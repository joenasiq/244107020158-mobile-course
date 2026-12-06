// Kontrak repository catatan (layer domain — ABSTRAK).
//
// Domain hanya tahu INI (apa yang dibutuhkan), bukan BAGAIMANA
// (SQLite, Dio, dsb.) — implementasinya tinggal di data layer
// (NoteRepositoryImpl) dan disuntikkan lewat provider (Dependency
// Inversion Principle).
//
// Refactoring Challenge #3: setiap method mengembalikan *record*
// sukses+failure secara eksplisit — tidak ada exception mentah yang
// bocor ke presentation.
import '../entities/note.dart';

import 'package:week5_offline_notes/core/failures.dart';

abstract class NoteRepository {
  /// Ambil seluruh catatan (terbaru dulu).
  Future<({List<Note> notes, Failure? failure})> fetchNotes();

  /// Ambil satu catatan berdasarkan [id]; null bila tidak ditemukan.
  Future<({Note? note, Failure? failure})> fetchNote(int id);

  /// Simpan catatan baru (selalu mulai dengan dirty: true).
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  });

  /// Hapus catatan berdasarkan [id].
  Future<({Failure? failure})> deleteNote(int id);

  /// Jumlah catatan yang belum tersinkron (untuk badge antrean).
  Future<({int count, Failure? failure})> countDirty();

  /// Tandai seluruh catatan bersih (antrean sync selesai diproses).
  Future<({Failure? failure})> markAllSynced();
}
