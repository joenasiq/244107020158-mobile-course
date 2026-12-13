import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/note_validation.dart';
import '../../../../core/routes.dart';
import '../../../../core/telemetry.dart';
import '../../../posts/presentation/providers/posts_providers.dart';
import '../providers/notes_providers.dart';
import '../widgets/note_tile.dart';
import '../widgets/search_bar.dart' as search_bar;

/// Halaman daftar catatan offline.
///
/// Berfungsi penuh tanpa internet: membaca, menambah, dan menghapus
/// catatan dari SQLite lokal, dengan banner antrean sinkronisasi
/// (dirty flag) sebagai indikator sync. Halaman ini TIDAK menyentuh
/// Dio/SQLite/JSON — hanya membaca state dari provider (dependency rule).
///
/// **Minggu 11 (optimasi rebuild)**: root halaman ini `StatelessWidget`
/// dan tidak menonton provider apa pun. Tombol sinkron, banner, dan daftar
/// adalah `ConsumerWidget` terpisah dengan slice masing-masing, sehingga
/// menekan tombol sinkron atau mengganti status offline tidak lagi
/// membangun ulang seluruh halaman. Dibuktikan
/// `test/performance/rebuild_probe_test.dart` — probe
/// `notes_force_offline` turun dari 1 menjadi 0.
class NotesPage extends StatelessWidget {
  const NotesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Offline'),
        actions: const [_SyncActionButton()],
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('add-note-fab'),
        tooltip: 'Tambah Catatan',
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => const _AddNoteDialog(),
        ),
        child: const Icon(Icons.add),
      ),
      body: const _NotesBody(),
    );
  }
}

/// Tombol sinkronisasi antrean dirty di AppBar.
///
/// Dipisah agar status `syncProvider` (loading/idle) hanya membangun ulang
/// tombol 18x18, bukan seluruh halaman.
class _SyncActionButton extends ConsumerWidget {
  const _SyncActionButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // `select` mempersempit perubahan ke satu boolean: transisi
    // AsyncData(0) -> AsyncLoading -> AsyncData(3) hanya memicu rebuild
    // saat status loading benar-benar berubah.
    final isLoading = ref.watch(syncProvider.select((s) => s.isLoading));

    return IconButton(
      tooltip: 'Sinkronkan',
      icon: isLoading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.cloud_upload_outlined),
      onPressed: isLoading
          ? null
          : () => ref.read(syncProvider.notifier).runSync(),
    );
  }
}

/// Isi halaman: search bar, banner sync, dan daftar catatan.
class _NotesBody extends ConsumerWidget {
  const _NotesBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notesAsync = ref.watch(notesProvider);

    // Umpan balik hasil sinkronisasi lewat SnackBar.
    // `ref.listen` tidak memicu rebuild — aman diletakkan di widget isi.
    ref.listen(syncProvider, (_, next) {
      final messenger = ScaffoldMessenger.of(context);
      if (next.hasValue && (next.value ?? 0) > 0) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('${next.value} catatan tersinkron.')),
          );
      } else if (next.hasError) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(next.error.toString())));
      }
    });

    return notesAsync.when(
      // Kondisi 1: Loading — spinner saat catatan pertama kali dimuat.
      loading: () => const Center(child: CircularProgressIndicator()),

      // Kondisi 2: Error — pesan Failure ramah + tombol Coba lagi.
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 12),
              Text('$err', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => ref.invalidate(notesProvider),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      ),

      // Kondisi 3: Data — pencarian + daftar catatan / empty state.
      data: (notes) => Column(
        children: [
          const search_bar.SearchBar(),
          // Banner indikator antrean sinkronisasi / status offline.
          if (notes.isNotEmpty) const _SyncBanner(),
          const Expanded(child: _SearchResults()),
        ],
      ),
    );
  }
}

/// Dialog tambah catatan baru (judul + isi opsional).
///
/// **Minggu 11 (perbaikan kebocoran)**: sebelumnya dua `TextEditingController`
/// dibuat di dalam fungsi `_showAddDialog` dan tidak pernah di-dispose.
/// Sekarang dialog adalah `StatefulWidget` yang memiliki controller-nya
/// sendiri dan membersihkannya di `dispose()`. Dibuktikan
/// `test/performance/controller_leak_test.dart` (10 dibuat / 0 dibuang →
/// 10 dibuat / 10 dibuang).
class _AddNoteDialog extends ConsumerStatefulWidget {
  const _AddNoteDialog();

  @override
  ConsumerState<_AddNoteDialog> createState() => _AddNoteDialogState();
}

class _AddNoteDialogState extends ConsumerState<_AddNoteDialog> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  /// Pesan validasi yang ditampilkan di bawah field judul.
  String? _titleError;

  /// Mencegah tombol Simpan ditekan dua kali saat penyimpanan berjalan.
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  /// Validasi lalu simpan. Dialog hanya ditutup bila penyimpanan berhasil.
  ///
  /// Minggu 12 (perbaikan bug): versi lama menutup dialog apa pun yang
  /// terjadi — judul kosong tidak menyimpan tapi dialog hilang tanpa
  /// pesan, dan kegagalan repository tidak terlihat sama sekali.
  Future<void> _save() async {
    final error = noteTitleError(_titleController.text);
    if (error != null) {
      setState(() => _titleError = error);
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _titleError = null;
      _saving = true;
    });

    try {
      await ref
          .read(notesProvider.notifier)
          .addNote(title: _titleController.text, body: _bodyController.text);

      // Minggu 14: satu event Analytics non-sensitif, dicatat SETELAH
      // penyimpanan benar-benar berhasil (bukan saat tombol ditekan),
      // sehingga angka di dashboard berarti "catatan tersimpan".
      //
      // Yang dikirim hanya nama layar. Judul dan isi catatan TIDAK ikut:
      // keduanya adalah data pribadi pengguna dan tidak boleh masuk ke
      // Analytics. Dijaga `test/telemetry/telemetry_test.dart`.
      await ref.read(telemetryProvider).logEvent(kEventNoteSaved, const {
        kParamScreenName: kScreenNotes,
      });

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Catatan baru'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('note-title-field'),
            controller: _titleController,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Judul catatan',
              errorText: _titleError,
            ),
            onChanged: (_) {
              if (_titleError != null) {
                setState(() => _titleError = null);
              }
            },
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('note-body-field'),
            controller: _bodyController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Isi catatan (opsional)',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('cancel-note-button'),
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('save-note-button'),
          onPressed: _saving ? null : _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

/// Banner status sinkronisasi di atas daftar catatan.
///
/// Menonton dua provider kecil ([dirtyCountProvider] dan
/// [forceOfflineProvider]) sendiri, jadi banner bisa berubah tanpa
/// menyentuh daftar maupun halaman.
class _SyncBanner extends ConsumerWidget {
  const _SyncBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dirtyCount = ref.watch(dirtyCountProvider).value ?? 0;
    final isOffline = ref.watch(forceOfflineProvider);

    // Semua bersih & online: status hijau.
    if (dirtyCount == 0 && !isOffline) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: Colors.green.shade50,
        child: Row(
          children: [
            Icon(Icons.cloud_done, size: 16, color: Colors.green.shade700),
            const SizedBox(width: 8),
            Text(
              'Semua catatan tersinkron',
              style: TextStyle(fontSize: 12, color: Colors.green.shade900),
            ),
          ],
        ),
      );
    }

    // Ada catatan mengambang di antrean (atau sedang offline).
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: isOffline ? Colors.orange.shade100 : Colors.amber.shade50,
      child: Row(
        children: [
          Icon(
            isOffline ? Icons.cloud_off : Icons.schedule,
            size: 16,
            color: isOffline ? Colors.orange.shade800 : Colors.amber.shade800,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isOffline
                  ? 'Offline - $dirtyCount catatan menunggu sinkronisasi'
                  : '$dirtyCount catatan belum tersinkron',
              style: TextStyle(
                fontSize: 12,
                color: isOffline
                    ? Colors.orange.shade900
                    : Colors.amber.shade900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hasil pencarian catatan (presented di bawah SearchBar).
///
/// Widget ini menampilkan:
/// - Daftar catatan yang cocok dengan query pencarian
/// - Empty state "Tidak ada catatan yang cocok" bila hasil pencarian kosong
///   TETAPI ada catatan di database (query tidak kosong)
/// - Empty state default bila belum ada catatan sama sekali
class _SearchResults extends ConsumerWidget {
  const _SearchResults();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchAsync = ref.watch(searchedNotesProvider);
    final query = ref.watch(searchQueryProvider);

    return searchAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 12),
              Text('$err', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => ref.invalidate(searchedNotesProvider),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      ),
      data: (searchedNotes) {
        // Query kosong & tidak ada catatan sama sekali -> empty state default
        if (query.isEmpty && searchedNotes.isEmpty) {
          return const _EmptyState();
        }

        // Query berisi TAPI hasil kosong -> empty state pencarian
        if (query.isNotEmpty && searchedNotes.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.search_off,
                  size: 48,
                  color: Theme.of(context).colorScheme.outline,
                ),
                const SizedBox(height: 12),
                Text(
                  'Tidak ada catatan yang cocok',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Coba kata kunci lain',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ],
            ),
          );
        }

        // Ada hasil pencarian -> tampilkan daftar
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(notesProvider);
          },
          child: ListView.separated(
            padding: const EdgeInsets.only(top: 8),
            itemCount: searchedNotes.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final note = searchedNotes[index];
              return NoteTile(
                note: note,
                onTap: () => context.push(AppRoutes.noteById(note.id!)),
                onDelete: () async {
                  // Minggu 12 (perbaikan bug): kegagalan hapus dulu ditelan.
                  // Sekarang pesannya ditampilkan, bukan menjadi uncaught
                  // async error yang tidak terlihat user.
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await ref.read(notesProvider.notifier).deleteNote(note.id!);
                  } catch (e) {
                    messenger
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(content: Text('$e')));
                  }
                },
              );
            },
          ),
        );
      },
    );
  }
}

/// Tampilan kosong saat belum ada catatan.
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.note_alt_outlined,
            size: 56,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: 12),
          Text('Belum ada catatan', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Tekan + untuk membuat catatan pertama',
            style: TextStyle(color: theme.colorScheme.outline),
          ),
        ],
      ),
    );
  }
}
