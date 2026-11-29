# Output AI — Week 7: Clean Architecture (Feature-First Refactor)

> **Catatan**: File ini berisi rangkuman output AI + keputusan final saya.
> Paste screenshot percakapan AI Anda sendiri di bawah bagian "Bukti Chat".

## Rangkuman Output

### File yang Dibuat / Dipindah

| File lama (sebelum) | Tujuan baru (sesudah) | Aksi |
| --- | --- | --- |
| `data/local/note.dart` | `features/notes/domain/entities/note.dart` + `features/notes/data/models/note_model.dart` | **pecah** (entity murni / mapping) |
| `data/repositories/note_repository.dart` | `features/notes/domain/repositories/note_repository.dart` + `features/notes/data/repositories/note_repository_impl.dart` | **pecah** (kontrak / impl) |
| `data/sync.dart` | `features/posts/data/repositories/post_repository_impl.dart` + `features/notes/domain/usecases/sync_notes.dart` | **pecah** (mekanisme cache / aturan bisnis) |
| `data/local/post.dart` | `features/posts/domain/entities/post.dart` + `features/posts/data/models/post_model.dart` | **pecah** (entity / mapping) |
| `data/api_client.dart` | `features/posts/data/dio_client.dart` | pindah |
| `data/local/db.dart` | `features/notes/data/db.dart` | pindah |
| `data/prefs.dart` | `features/settings/domain/repositories/prefs_repository.dart` + `features/settings/data/repositories/prefs_repository_impl.dart` | **pecah** (kontrak / impl) |
| `data/providers.dart` | 3 file provider per fitur di `features/*/presentation/providers/` | **pecah** |
| `pages/notes_page.dart` | `features/notes/presentation/pages/notes_page.dart` | pindah |
| `pages/note_detail_page.dart` | `features/notes/presentation/pages/note_detail_page.dart` | pindah |
| `pages/settings_page.dart` | `features/settings/presentation/pages/settings_page.dart` + `features/settings/presentation/providers/settings_providers.dart` | **pecah** (UI / notifier) |
| `widgets/note_tile.dart` | `features/notes/presentation/widgets/note_tile.dart` + `core/format.dart` | **pecah** (widget / fungsi format) |
| `router.dart`, `main.dart` | tetap di root `lib/` | update (import + `AppRoutes`) |
| — (baru) | `core/failures.dart`, `core/routes.dart`, `features/notes/domain/usecases/get_notes.dart`, `features/posts/domain/repositories/post_repository.dart` | **baru** |

### Tabel usulan AI vs keputusan final

| # | Usulan AI | Keputusan final | Alasan teknis |
| --- | --- | --- | --- |
| 1 | Buat `core/providers.dart` untuk provider lintas fitur (template codelab) | **Ditolak** — `core` hanya berisi pure Dart: `failures.dart`, `format.dart`, `routes.dart` | Grep sterilitas codelab #2 memeriksa `lib/core` dengan pola `import 'package:flutter` yang juga kecocokan-awalan dengan `flutter_riverpod`. Core yang mengimpor Riverpod akan menggagalkan grep sendiri. Toggle `forceOfflineProvider` akhirnya ditaruh di `features/posts/presentation/providers/posts_providers.dart` (lihat #8). |
| 2 | Use case untuk **setiap** operasi CRUD (`AddNote`, `DeleteNote`, `GetNote`, `CountDirty`, `MarkAllSynced`, …) | **Ditolak** — hanya `GetNotes` + `SyncNotes` | Operasi satu baris tanpa aturan bisnis (validasi/sorting/multi-repo) hanya akan menjadi pass-through: menambah file yang harus dibaca, dinavigasi, dan dirawat tanpa menambah perilaku. `SyncNotes` dipertahankan karena benar-benar menggabungkan >1 operasi repo + aturan (hitung dirty → upload → tandai bersih, last-write-wins). Justifikasi anti-over-engineering ini bagian dari nilai AI Challenge minggu ini. |
| 3 | Repository mengembalikan entity dan melempar exception mentah saat gagal | **Disesuaikan** — kontrak mengembalikan **record** `({T data, Failure? failure})`; impl mengemas semua `catch` menjadi `LocalFailure`/`NetworkFailure` | Refactoring Challenge #3: tidak ada exception mentah (SQLite `SQLException`, `DioException`) yang boleh bocor ke UI. Record membuat sukses/gagal eksplisit dan mudah diuji tanpa `try/catch` di test. Alternatif industri `fpdart Either<Failure, T>` ditolak: pola kontraknya sama, tapi menambah dependensi untuk app kecil — record Dart native sudah cukup. |
| 4 | `Failure` kelas biasa | **Disesuaikan** — `sealed class Failure` + `toString() => message` | `sealed` memaksa UI memperlakukannya sebagai data (tidak bisa dibuat di luar `failures.dart`), dan `toString()` menjamin bila Failure sampai tercetak di UI (mis. lewat `AsyncError`), yang tampil pesan ramahnya, bukan `Instance of 'LocalFailure'`. |
| 5 | Entity boleh tetap membawa `toMap/fromMap` agar praktis | **Ditolak** — entity `Note`/`Post` murni; semua mapping pindah ke `NoteModel`/`PostModel` (mewarisi entity, Liskov) + `toEntity()` di batas data → domain | Ini inti praktikum minggu 7: domain bebas teknologi penyimpanan sehingga use case bisa diunit-test murni. `NoteModel extends Note` dipilih (bukan composition) supaya kode lama yang mengharapkan `Note` tidak perlu diubah. |
| 6 | `dio_client.dart` ditaruh di `core/` agar dipakai bersama | **Ditolak** — ditaruh di `features/posts/data/dio_client.dart` | Core wajib bebas import `package:dio` (grep #2). Saat ini hanya `PostRepositoryImpl` yang memakai Dio; bila fitur jaringan kedua muncul, baru dipertimbangkan naik level (dengan konsekuensi grep). |
| 7 | (tidak diusulkan AI — keputusan saya) teks error UI | **Diubah disengaja**: `'Gagal memuat catatan: $err'` → `'$err'` | Sebelum refactor, `$err` di-interpolasi dari exception mentah sehingga UI perlu prefix "Gagal memuat catatan:". Sesudah refactor, `Failure.message` sudah membawa konteks lengkap ("Gagal membaca catatan dari penyimpanan lokal."), jadi prefix ganda justru membebani. Perubahan ini satu-satunya yang terlihat di screenshot error, dan disengaja. |
| 8 | — (AI tidak mengusulkan; saya putuskan) | `forceOfflineProvider` di `posts_providers.dart`; `notes_providers.dart`, `notes_page.dart`, `settings_page.dart` mengimpor provider posts lintas fitur | Trade-off terdokumentasi: core tidak boleh memegang provider Riverpod (#1), dan file `lib/providers.dart` global justru pola layer-first yang sedang ditinggalkan. Toggle ini milik perilaku offline-first yang diwakili fitur posts (pemilik strategi cache jaringan), jadi itu penempatannya yang paling beralasan. Konsekuensinya: 3 import presentation lintas fitur — smell yang **diterima** dan dicatat di sini, bukan disembunyikan. Arahnya tetap presentation-level (bukan domain→fitur lain), sehingga dependency rule 3 layer tidak dilanggar. |
| 9 | — | `PostRepositoryImpl` mengimpor `openNotesDb` dari `features/notes/data/db.dart` | Kedua fitur berbagi **satu file SQLite** (tabel `cached_posts` ikut dibuat oleh skema `notes`). `db.dart` tidak bisa naik ke core (import `sqflite` → grep #2), jadi fitur posts mengimpor data notes — dependensi data → data antar fitur, arah ke dalam, dan menjadi titik yang harus diuraikan bila kedua fitur someday dipisah database-nya. |
| 10 | `DarkModeNotifier` dibiarkan di dalam `settings_page.dart` | **Dipindah** ke `settings_providers.dart` | Refactoring Challenge #1: fitur kedua (dan ketiga) harus bersih dengan pola yang sama — state tidak boleh tinggal di file widget; page jadi murni UI dan notifier bisa di-override test. |

## Bukti Chat

> _Paste screenshot percakapan AI (ChatGPT / Claude / Gemini) di sini._
