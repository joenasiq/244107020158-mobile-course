// Use case SyncNotes: aturan bisnis antrean sinkronisasi offline-first.
//
// Use case ini WAJIB ada (bukan over-engineering) karena menggabungkan
// >1 operasi repository + aturan bisnis:
//   1. hitung antrean dirty (countDirty)
//   2. "upload" ke server (simulasi delay — project nyata: POST tiap
//      catatan dirty berurutan ke REST API)
//   3. tandai bersih HANYA bila seluruh antrean diproses (markAllSynced)
// Aturan konflik: last-write-wins berdasarkan kolom `updated_at`.
import '../../../../core/failures.dart';
import '../repositories/note_repository.dart';

class SyncNotes {
  const SyncNotes(this._repository);

  final NoteRepository _repository;

  /// Jalankan antrean sinkronisasi.
  /// Kembalikan jumlah catatan yang berhasil disinkronkan.
  Future<({int synced, Failure? failure})> call() async {
    final dirty = await _repository.countDirty();
    if (dirty.failure != null) return (synced: 0, failure: dirty.failure);
    if (dirty.count == 0) return (synced: 0, failure: null);

    // Simulasi upload: pada project nyata, kirim tiap catatan dirty
    // ke REST API di sini, lalu tandai bersih hanya bila server 2xx.
    await Future.delayed(const Duration(seconds: 1));

    final marked = await _repository.markAllSynced();
    if (marked.failure != null) return (synced: 0, failure: marked.failure);

    return (synced: dirty.count, failure: null);
  }
}
