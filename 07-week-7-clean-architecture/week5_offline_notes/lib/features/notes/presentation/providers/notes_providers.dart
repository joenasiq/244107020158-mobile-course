// Provider fitur notes — SATU-SATUNYA tempat wiring dependency.
//
// Arah panah dependensi (dependency rule):
//   data (NoteRepositoryImpl)  -->  domain (NoteRepository)
//   domain (GetNotes, SyncNotes, AddNote) menerima ABSTRAKSI, bukan implementasi
//   presentation (notifier) memanggil use case / repository via ref
// Widget tidak pernah `new Repository()` sendiri (Dependency Inversion).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failures.dart';
import '../../../posts/presentation/providers/posts_providers.dart';
import '../../data/repositories/note_repository_impl.dart';
import '../../domain/entities/note.dart';
import '../../domain/repositories/note_repository.dart';
import '../../domain/usecases/add_note.dart';
import '../../domain/usecases/get_notes.dart';
import '../../domain/usecases/sync_notes.dart';

/// Data layer: implementasi repository disuntik ke kontrak domain.
/// `openDb` memakai database default; test mengganti provider ini
/// dengan fake yang mengimplementasikan [NoteRepository].
final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return NoteRepositoryImpl();
});

/// Domain layer: use case menerima abstraksi, bukan implementasi.
final getNotesProvider = Provider<GetNotes>((ref) {
  return GetNotes(ref.watch(noteRepositoryProvider));
});

final syncNotesProvider = Provider<SyncNotes>((ref) {
  return SyncNotes(ref.watch(noteRepositoryProvider));
});

/// Domain layer: use case validasi + simpan catatan baru (review minggu 8).
final addNoteProvider = Provider<AddNote>((ref) {
  return AddNote(ref.watch(noteRepositoryProvider));
});

/// Notifier daftar catatan lokal.
///
/// Seluruh mutasi (tambah/hapus) disimpan ke local dulu dengan dirty
/// flag, lalu provider di-invalidate agar UI tersegarkan (UI tidak
/// menunggu sync). Kegagalan data dikemas sebagai [Failure] ramah
/// (Refactoring Challenge #3) — UI hanya menerima pesannya.
class NotesNotifier extends AsyncNotifier<List<Note>> {
  @override
  Future<List<Note>> build() async {
    final result = await ref.watch(getNotesProvider).call();
    if (result.failure != null) throw result.failure!;
    return result.notes;
  }

  /// Tambah catatan baru (selalu dirty karena belum tersinkron).
  ///
  /// Review minggu 8 (PR feat/notes-validation): aturan "judul tidak boleh
  /// kosong" dipindah ke use case [AddNote]; notifier tidak lagi memanggil
  /// repository langsung. Return [Failure]? supaya UI bisa menampilkan
  /// pesan validasi — sebelumnya kegagalan di dialog bersifat silent.
  Future<Failure?> addNote({required String title, String body = ''}) async {
    final result = await ref.read(addNoteProvider)(title: title, body: body);
    if (result.failure != null) return result.failure;
    ref.invalidateSelf();
    return null;
  }

  /// Hapus catatan berdasarkan ID.
  Future<void> deleteNote(int id) async {
    await ref.read(noteRepositoryProvider).deleteNote(id);
    ref.invalidateSelf();
  }
}

/// Provider global daftar catatan (AsyncValue: loading/error/data).
///
/// `retry: null` mematikan auto-retry bawaan Riverpod 3 (10x backoff
/// hingga 6,4 detik per percobaan). Tanpa ini, error jaringan akan
/// menampilkan spinner lama sebelum masuk state error; lebih baik
/// langsung tampilkan AsyncError dengan tombol "Coba lagi".
final notesProvider = AsyncNotifierProvider<NotesNotifier, List<Note>>(
  NotesNotifier.new,
  retry: (retryCount, error) => null,
);

/// Detail satu catatan berdasarkan ID.
/// Dibaca langsung dari repository lokal (bukan state halaman list),
/// sehingga halaman tetap valid bila dibuka lewat deep-link
/// (Refactoring Challenge #3 minggu 5).
final noteDetailProvider = FutureProvider.family<Note?, int>((ref, id) async {
  final result = await ref.watch(noteRepositoryProvider).fetchNote(id);
  if (result.failure != null) throw result.failure!;
  return result.note;
}, retry: (retryCount, error) => null);

/// Jumlah catatan yang belum tersinkron (untuk badge antrean sync).
final dirtyCountProvider = FutureProvider<int>((ref) async {
  final result = await ref.watch(noteRepositoryProvider).countDirty();
  if (result.failure != null) throw result.failure!;
  return result.count;
}, retry: (retryCount, error) => null);

/// Notifier antrean sinkronisasi catatan dirty.
///
/// State `AsyncValue<int>`: loading = sedang sync, data = jumlah
/// tersinkron, error = sinkronisasi ditunda/gagal (mis. sedang offline).
/// Logika antrean sendiri tinggal di use case [SyncNotes] (domain) —
/// notifier hanya orkestrasi state + keputusan offline.
class SyncNotifier extends Notifier<AsyncValue<int>> {
  @override
  AsyncValue<int> build() => const AsyncData(0);

  /// Jalankan sinkronisasi. Saat offline, operasi ditunda — catatan
  /// tetap mengambang dengan dirty flag dan diproses saat online.
  Future<void> runSync() async {
    if (state.isLoading) return; // cegah sinkronisasi ganda

    if (ref.read(forceOfflineProvider)) {
      state = const AsyncError(
        LocalFailure('Mode offline aktif. Catatan menunggu koneksi kembali.'),
        StackTrace.empty,
      );
      return;
    }

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final result = await ref.read(syncNotesProvider).call();
      if (result.failure != null) throw result.failure!;
      // Segarkan daftar catatan & badge setelah antrean diproses.
      ref.invalidate(notesProvider);
      ref.invalidate(dirtyCountProvider);
      return result.synced;
    });
  }
}

final syncProvider = NotifierProvider<SyncNotifier, AsyncValue<int>>(
  SyncNotifier.new,
);
