# Output AI — Week 9: AI-Assisted Development (Pencarian Judul Notes)

## Rangkuman Output

### File yang dibuat / diubah

| File                                                             | Baris                                                        | Aksi               | Keputusan                                                                                   |
| ---------------------------------------------------------------- | ------------------------------------------------------------ | ------------------ | ------------------------------------------------------------------------------------------- |
| `lib/features/notes/domain/usecases/search_notes.dart`           | 32                                                           | **baru**           | terima + refactor (filter dipindah keluar dari widget)                                      |
| `lib/features/notes/presentation/widgets/search_bar.dart`        | 30                                                           | **baru**           | terima + refactor (dipecah dari `NotesPage` karena > 40 baris)                              |
| `lib/features/notes/presentation/providers/notes_providers.dart` | 174 total; segmen pencarian 46 (baris 35–80)                 | modifikasi         | terima (3 provider: `searchNotesProvider`, `searchQueryProvider`, `searchedNotesProvider`)  |
| `lib/features/notes/presentation/pages/notes_page.dart`          | 346 total; kelas `_SearchResults` 89 (229–317) + 4 integrasi | modifikasi         | terima + refactor (2 varian empty state ditulis sendiri)                                    |
| `test/search_test.dart`                                          | 98                                                           | **baru**           | terima 2 test AI + **tulis sendiri 3 test tambahan** (case-insensitive, tak cocok, failure) |
| `test/search_widget_test.dart`                                   | 140                                                          | **baru (6 Des)**   | tulisan manual — syarat codelab "+1 widget test untuk empty state"                          |
| `test/harness.dart`                                              | 89                                                           | **baru (6 Des)**   | tulisan manual — wiring test bersama                                                        |
| `test/screenshot_test.dart`                                      | ~400                                                         | modifikasi (6 Des) | tulisan manual — `captureFrame()` + assertion per test pencarian                            |
| `lib/features/posts/presentation/providers/posts_providers.dart` | +2                                                           | modifikasi (6 Des) | tambal lint `curly_braces_in_flow_control_structures`                                       |

Tidak ada file lama yang dihapus. 2 file test lama (`fakes.dart`,
`format_test.dart`, dll.) tidak berubah.

### Inventaris test (6 Des 2026)

| Suite                     | Test                           |
| ------------------------- | ------------------------------ |
| `format_test.dart`        | 3                              |
| `get_notes_test.dart`     | 2                              |
| `note_test.dart`          | 5                              |
| `sync_test.dart`          | 3                              |
| `screenshot_test.dart`    | 12                             |
| `search_test.dart`        | 5                              |
| `search_widget_test.dart` | 5                              |
| **Total**                 | **35** — `flutter test` exit 0 |

Gerbang lain: `flutter analyze` → `No issues found!`;
`dart format --output=none --set-exit-if-changed lib test` → 37 files (0 changed).

## Tabel usulan AI vs keputusan final

| #   | Usulan AI (simulasi)                                                                                  | Keputusan                                | Alasan teknis                                                                                                                                                                                                                                                                                                                                                                                                   |
| --- | ----------------------------------------------------------------------------------------------------- | ---------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1   | `SearchNotes` ditaruh di `presentation/` karena "pencarian adalah perilaku UI"                        | **Ditolak**                              | Dependency rule minggu 7: use case = logika bisnis = domain. Menempatkannya di presentation membuat filter tidak bisa diunit-test tanpa Flutter, dan justru 5 test di `search_test.dart` (murni Dart, lewat `FakeNoteRepository`) tidak bisa ditulis. Bukti grep: `search_notes.dart` hanya mengimport `core/failures.dart` + entity + repository contract.                                                     |
| 2   | `note.title.toLowerCase().contains(query.toLowerCase())`                                              | **Diterima**                             | `String.toLowerCase()` tidak pernah null pada `String` non-null, jadi aman; dan ini satu-satunya cara memenuhi harapan "case-insensitive" yang tidak diberikan `contains()`. Ini juga tambal bug yang AI sendiri hasilkan di usulan pertama.                                                                                                                                                                    |
| 3   | Satu widget gabungan di dalam `NotesPage` untuk TextField + daftar + empty state                      | **Diterima + refactor**                  | Fungsi/widget di atas 40 baris wajib dipecah (codelab §Refactor). `SearchBar` (30 baris) keluar; `_SearchResults` (89 baris) tetap di `notes_page.dart` karena ia butuh `dirtyCount` + `isOffline` dari halaman — dipaksa keluar akan menyalin 2 parameter itu ke semua pemanggil. Trade-off ini dicatat, bukan disembunyikan.                                                                                  |
| 4   | Query kosong → kembalikan semua catatan dari `notesProvider` (`ref.watch(notesProvider).value ?? []`) | **Diterima, dengan catatan**             | Menghindari fetch SQLite kedua, tapi punya konsekuensi: saat `notesProvider` sedang error, `.value` null → hasil `[]` → UI menampilkan empty state "kosong" padahal yang gagal adalah penyedia datanya. Halaman induk sudah menangkap error itu di cabang `notesAsync.when(error:)` (baris 73–90), jadi pengguna tetap melihat pesan gagal + tombol "Coba lagi". Ditest di `search_widget_test.dart` test ke-5. |
| 5   | `searchQueryProvider` memakai `StateProvider`                                                         | **Ditolak (koreksi sendiri)**            | Riverpod 3 memindahkan `StateProvider` ke `flutter_riverpod/legacy.dart` dan tidak mengekspornya dari `flutter_riverpod.dart`; analyzer menolak. Diganti `NotifierProvider<_SearchQueryNotifier, String>` sesuai aturan portofolio.                                                                                                                                                                             |
| 6   | Test: 2 case (sukses + query kosong)                                                                  | **Diterima + ditambah**                  | Kedua test AI hijau **meski logikanya salah** — bukti bahwa jumlah test tidak mengukur kualitas. Ditulis sendiri 3 test tambahan: case-insensitive (yang membuktikan halusinasi), query tak cocok (`isEmpty`), dan kegagalan repository (`isA<LocalFailure>()`).                                                                                                                                                |
| 7   | (tidak diusulkan AI) 3 screenshot test pencarian                                                      | **Ditulis manual, lalu dikoreksi 6 Des** | Versi pertama memanggil `captureApp()` dua kali dan **tidak mengassert apa pun** tentang frame yang dipotret — hijau tanpa membuktikan klaim. Kini: pump sekali → interaksi → assert isi frame → `captureFrame()`. Detail + hash: `ai-log.md` §9 (A.3).                                                                                                                                                         |
| 8   | (tidak diusulkan AI) `captureSearchApp()`                                                             | **Dihapus 6 Des**                        | Dead code: didefinisikan, tidak pernah dipanggil (1 hit `rg` = baris definisinya). Pola di dalamnya juga salah (capture sebelum interaksi, lalu timpa). Menghapusnya lebih murah daripada merawatnya.                                                                                                                                                                                                           |

## Perbaikan manual atas draf (bukan usulan AI)

| #   | Yang diperbaiki                                                                                      | Jenis            | Bukti                                                                                                                                                                     |
| --- | ---------------------------------------------------------------------------------------------------- | ---------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1   | 2 lint `curly_braces_in_flow_control_structures` (`search_notes.dart:24`, `posts_providers.dart:56`) | gaya/konsistensi | `flutter analyze` → 2 issue sebelum, 0 sesudah. README minggu 9 mengklaim "No issues found!" padahal tidak.                                                               |
| 2   | `screenshot_test.dart` belum terformat                                                               | gaya             | `dart format` → 1 file berubah sebelum, 0 sesudah.                                                                                                                        |
| 3   | Klaim README "tampil 2 catatan" untuk query `belanja`                                                | klaim salah      | seed `seedDirtyNotes()` = 5 catatan, hanya 1 mengandung `belanja` (baris 36). Dijaga assertion `findsOneWidget` + `findsNothing`.                                         |
| 4   | Klaim README "screenshots diambil dari aplikasi yang berjalan"                                       | klaim salah      | PNG ditulis oleh `RenderRepaintBoundary.toImageSync()` + `File('../screenshots/…').writeAsBytesSync()` di dalam widget test. Tidak ada emulator, tidak ada `flutter run`. |
| 5   | Angka test README (+27) dan `ai-log.md` (+24/+27/+24)                                                | angka salah      | Nyata +30 saat audit, +35 setelah widget test ditambahkan. Baseline "22 lama" terverifikasi benar (3+2+5+3+9).                                                            |
| 6   | `docs/ai_prompt.md` + `docs/ai_output.md` berisi dokumen minggu 7                                    | salah alamat     | Ditulis ulang sebagai milik minggu 9 (file ini).                                                                                                                          |
| 7   | `docs/grep_verification.md` tanpa keterangan asal                                                    | salah alamat     | Diberi kepala dokumen: itu catatan minggu 7; bukti `before_*.png`-nya ada di folder minggu 7 (10 file terverifikasi), bukan di folder minggu 9 (0 file).                  |
| 8   | Klaim "`rg` tidak terpasang di mesin ini"                                                            | basi             | `rg --version` → ripgrep 16.0.0. Perintah codelab kini dijalankan apa adanya.                                                                                             |
| 9   | Anggaran "maks 80 baris" dilaporkan "~65 ✅"                                                         | angka salah      | Ukuran nyata ≈201 baris (32+30+46+89+4). Yang di bawah 80 hanya 2 file baru.                                                                                              |

## Keputusan Arsitektur

1. **Filter di use case, bukan di widget/notifier** — supaya bisa diunit-test
   murni Dart. Ini inti Refactoring Challenge minggu 9.
2. **Dua provider terpisah untuk query dan hasil** (`searchQueryProvider` =
   `Notifier<String>`, `searchedNotesProvider` = `AsyncNotifier<List<Note>>`) —
   query adalah state sinkron sederhana, hasilnya async; menggabungkannya
   memaksa spinner muncul tiap ketukan huruf.
3. **`retry: (retryCount, error) => null`** pada `searchedNotesProvider` —
   aturan portofolio; pencarian yang gagal tidak boleh memicu loop retry.
4. **Dua varian empty state dibedakan eksplisit** (`query.isEmpty && kosong` →
   `_EmptyState()` default; `query.isNotEmpty && kosong` → empty state
   pencarian dengan `Icons.search_off`). Versi AI hanya punya satu dan akan
   menampilkan "Tidak ada catatan yang cocok" kepada pengguna yang sebenarnya
   belum punya catatan sama sekali.
5. **Wiring test diangkat ke `test/harness.dart`** — screenshot test dan widget
   test harus memakai aplikasi yang sama persis. Salinan wiring adalah cara
   test jadi tidak membuktikan hal yang sama dengan yang dilihat pengguna.
   Bukti refactor ini tidak mengubah perilaku: 9 PNG ter-track tetap
   byte-identik.
