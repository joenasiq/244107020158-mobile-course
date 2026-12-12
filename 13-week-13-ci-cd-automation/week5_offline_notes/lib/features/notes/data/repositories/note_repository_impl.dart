// Implementasi [NoteRepository] memakai SQLite (layer data).
//
// Layer data memenuhi kontrak domain: semua baris SQLite dikonversi
// `NoteModel.fromMap(...).toEntity()` di batas data → domain, sehingga
// presentation TIDAK PERNAH menerima model — hanya entity. Kesalahan
// SQLite ditangkap dan dikemas sebagai [LocalFailure] (bukan exception
// mentah) sesuai Refactoring Challenge #3.
import 'package:sqflite/sqflite.dart';

import '../../../../core/failures.dart';
import '../../domain/entities/note.dart';
import '../../domain/repositories/note_repository.dart';
import '../db.dart';
import '../models/note_model.dart';

class NoteRepositoryImpl implements NoteRepository {
  NoteRepositoryImpl({Future<Database> Function()? openDb})
    : _openDb = openDb ?? openNotesDb;

  final Future<Database> Function() _openDb;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async {
    try {
      final db = await _openDb();
      final rows = await db.query('notes', orderBy: 'updated_at DESC');
      final notes = rows
          .map((row) => NoteModel.fromMap(row).toEntity())
          .toList();
      return (notes: notes, failure: null);
    } catch (e) {
      return (
        notes: const <Note>[],
        failure: LocalFailure('Gagal membaca catatan dari penyimpanan lokal.'),
      );
    }
  }

  @override
  Future<({Note? note, Failure? failure})> fetchNote(int id) async {
    try {
      final db = await _openDb();
      final rows = await db.query('notes', where: 'id = ?', whereArgs: [id]);
      if (rows.isEmpty) return (note: null, failure: null);
      return (note: NoteModel.fromMap(rows.first).toEntity(), failure: null);
    } catch (e) {
      return (note: null, failure: LocalFailure('Catatan tidak ditemukan.'));
    }
  }

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    try {
      final db = await _openDb();
      final now = DateTime.now();
      final id = await db.insert(
        'notes',
        NoteModel(
          title: title,
          body: body,
          updatedAt: now,
          dirty: true,
        ).toMap(),
      );
      return (
        note: Note(
          id: id,
          title: title,
          body: body,
          updatedAt: now,
          dirty: true,
        ),
        failure: null,
      );
    } catch (e) {
      return (
        note: null,
        failure: LocalFailure('Gagal menyimpan catatan ke penyimpanan lokal.'),
      );
    }
  }

  @override
  Future<({Failure? failure})> deleteNote(int id) async {
    try {
      final db = await _openDb();
      await db.delete('notes', where: 'id = ?', whereArgs: [id]);
      return (failure: null);
    } catch (e) {
      return (failure: LocalFailure('Gagal menghapus catatan.'));
    }
  }

  @override
  Future<({int count, Failure? failure})> countDirty() async {
    try {
      final db = await _openDb();
      final rows = await db.rawQuery(
        'SELECT COUNT(*) AS c FROM notes WHERE dirty = 1',
      );
      return (count: ((rows.first['c'] as num?)?.toInt() ?? 0), failure: null);
    } catch (e) {
      return (count: 0, failure: LocalFailure('Gagal membaca antrean sync.'));
    }
  }

  @override
  Future<({Failure? failure})> markAllSynced() async {
    try {
      final db = await _openDb();
      await db.update('notes', {'dirty': 0}, where: 'dirty = 1');
      return (failure: null);
    } catch (e) {
      return (failure: LocalFailure('Gagal memperbarui status sinkronisasi.'));
    }
  }
}
