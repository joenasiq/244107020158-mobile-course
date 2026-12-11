# Prompt AI — Week 9: AI-Assisted Development (Pencarian Judul Notes)

> **Catatan penting (audit 6 Des 2026).** File ini sebelumnya adalah
> `ai_prompt.md` **milik minggu 7** yang ikut tersalin bersama folder project
> ke `09-week-9-ai-assisted-development/`. Sudah ditulis ulang sebagai milik
> minggu 9. Versi minggu 7 tetap ada di tempatnya:
> `07-week-7-clean-architecture/week5_offline_notes/docs/ai_prompt.md`.
>
> **Disclosure**: percakapan AI minggu ini adalah **simulasi** — prompt dan
> outputnya ditulis sendiri (`ai-log.md` §2 dan §6.2 mengatakannya di baris
> pertama masing-masing). Yang latihan ini uji adalah mekanisme verifikasi
> (grep, test merah, analyze, refactor), bukan kemampuan AI pihak ketiga.
> Bukti chat asli tidak bisa dibuat setelahnya; lihat bagian "Bukti Chat".

## Konteks (slot 1: Peran + siapa saya)

Saya mahasiswa D4 Teknik Informatika (244107020158 — TI-3D) mengerjakan
portofolio Pemrograman Mobile minggu ke-9. Topik: AI-assisted development /
vibe coding. AI boleh mengusulkan kode, tetapi saya wajib membaca tiap baris,
memverifikasi API, menguji, me-refactor, dan menjelaskan keputusan tanpa
membuka AI. Nilai ada pada kualitas verifikasi dan alasan keputusan, bukan
pada banyaknya kode AI.

**Peran yang diminta ke AI**: Senior Flutter Developer (Clean Architecture,
Riverpod, SQLite).

## Prompt utama (formula 5 slot)

```
PERAN
Senior Flutter Developer. Kuasai Clean Architecture feature-first, Riverpod 3,
sqflite, dan dependency rule. Jawab dengan kode siap-tempel per file.

KONTEKS
Project: week5_offline_notes (catatan offline-first), hasil refactor
Clean Architecture minggu 7. Struktur: presentation -> domain <- data.
- presentation: widget, notifier, wiring provider
- domain     : entity, repository INTERFACE, use case
- data       : model + mapping, repository impl, SQLite
Dependency rule: domain TIDAK BOLEH mengimport Flutter, Dio, SQLite, Firebase.
Kontrak yang sudah ada (jangan diubah, pakai apa adanya):

  // features/notes/domain/entities/note.dart
  class Note {
    const Note({this.id, required this.title, this.body = '',
      required this.updatedAt, this.dirty = false});
    final int? id; final String title; final String body;
    final DateTime updatedAt; final bool dirty;
  }

  // features/notes/domain/repositories/note_repository.dart
  abstract class NoteRepository {
    Future<({List<Note> notes, Failure? failure})> fetchNotes();
  }

Versi package (dari pubspec.yaml): flutter_riverpod ^3.4.3, sqflite ^2.3.0,
go_router ^13.0.0.

TUGAS
Tambah fitur pencarian JUDUL notes (case-insensitive) + empty state:
1. Use case SearchNotes di features/notes/domain/usecases/search_notes.dart
   - murni Dart, tanpa import Flutter/Dio/SQLite
   - terima String query, kembalikan Future<({List<Note> notes, Failure? failure})>
2. Provider pencarian di features/notes/presentation/providers/notes_providers.dart
   - NotifierProvider untuk state query + AsyncNotifierProvider untuk hasil
   - retry: (retryCount, error) => null
3. Widget pencarian: TextField di atas daftar catatan pada notes_page.dart,
   tampilkan hasil bila query tidak kosong, dan empty state
   "Tidak ada catatan yang cocok" bila query berisi tapi hasil kosong.
4. 2 test case di test/search_test.dart: query cocok (sukses) + query kosong
   (kembalikan semua).
5. Langkah uji manual: query "belanja" (case-insensitive), "" (kosong),
   "zzz-tidak-ada" (empty state).

BATAS
- Jangan ubah arsitektur (tetap 3 layer). Jangan panggil SQLite/Dio dari widget.
- Maksimal 80 baris kode baru (tidak termasuk test).
- Riverpod Notifier/AsyncNotifier saja — bukan StateProvider, bukan
  StateNotifier (deprecated di Riverpod 3).
- Tema tetap: colorSchemeSeed: Colors.indigo + useMaterial3.
- Komentar dalam Bahasa Indonesia.

OUTPUT
Kode terpisah per file + 2 test case + langkah uji manual.
Untuk tiap file, sebutkan layer tujuannya dan mengapa di sana.
```

## Prompt AI Review (AI Prompt Challenge codelab)

```
Review kode search Flutter ini sebagai senior dev.
Konteks: feature-first (presentation -> domain <- data), Riverpod, SQLite + Dio.
Fokus: kebenaran, arsitektur, test. Abaikan style.
Beri 3 temuan + level blocker/saran + alasan.
```

Tiga temuan yang dijawab (simulasi) dan keputusannya ada di `ai-log.md` §6.3
dan `docs/ai_output.md`: 2 diterima (#2 null-safety `toLowerCase`, #3 widget

> 40 baris), 1 ditolak (#1 pindahkan `SearchNotes` ke presentation —
> melanggar dependency rule).

## Yang saya ubah pada prompt setelah melihat hasilnya

| #   | Perubahan                                                                        | Sebab                                                                                                                                                                                                                      |
| --- | -------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1   | Menempelkan **kontrak repository + entity** apa adanya, bukan mendeskripsikannya | Tanpa itu AI mengarang nama method (`controller.searchFuzzy()` adalah pola halusinasi #1 codelab). Ini juga yang diminta codelab: "Tempel potongan kode relevan, bukan screenshot kabur."                                  |
| 2   | Menyebut **versi package** (`flutter_riverpod ^3.4.3`)                           | Menutup pola halusinasi #2 (API v1 dipakai di pubspec v3). Riverpod 3 memindahkan `StateProvider` ke `legacy.dart` — tanpa versi, AI akan memakai pola lama.                                                               |
| 3   | Menuliskan yang **TIDAK boleh diubah** (struktur 3 layer, kontrak, tema)         | Prompt kabur menghasilkan kode kabur; codelab: "Sebutkan yang TIDAK boleh diubah."                                                                                                                                         |
| 4   | Meminta **2** test case, bukan "test secukupnya"                                 | Yang datang memang 2 test — dan keduanya hijau meski logikanya salah. Dari sini belajar: jumlah test tidak mengukur kualitas; test yang membuktikan bug harus ditulis oleh saya, bukan diminta dari AI (`ai-log.md` §4.3). |
| 5   | Batas "maks 80 baris" seharusnya dinyatakan **per file**, bukan per fitur        | Batas total tidak bisa diperiksa: hasil nyata ≈201 baris tersebar di 4 file, dan §5.4 melaporkan "~65 baris ✅" yang salah. Lihat `ai-log.md` §9 (Addendum A.7).                                                           |

## Privasi: apa yang sengaja TIDAK dikirim ke AI

- Tidak ada token, API key, password, atau secret. Project ini tidak memakai
  Firebase (itu minggu 6) — dan ketika mengerjakan minggu 6 pun potongan
  `google-services.json` tidak pernah ditempel ke assistant.
- Tidak mengirim seluruh repo (1436 file ter-track). Yang dikirim hanya
  2 file kontrak + potongan `pubspec.yaml`.
- Untuk minggu 6 aturan yang berlaku: ganti nilai rahasia dengan
  `TOKEN_PLACEHOLDER` sebelum prompting (codelab §"Beri konteks, bukan secret").

## Perintah verifikasi yang dijalankan sendiri (tanpa AI)

Ini bagian yang tidak boleh diserahkan ke AI, karena klaim AI adalah hipotesis
sampai ada bukti:

```powershell
$env:PUB_CACHE    = "C:\PubCache"
$env:FLUTTER_ROOT = "C:\Users\H P\flutter"

flutter analyze                                          # harus 0 issue
dart format --output=none --set-exit-if-changed lib test  # exit 0
flutter test                                             # +35 (6 Des 2026)

# Sterilitas layer (kontrol positif WAJIB, supaya "0 hasil" berarti)
rg -n "Dio\(|openDatabase|getDatabasesPath|FlutterSecureStorage|SharedPreferences\.getInstance|jsonDecode" `
   lib/features/notes/presentation lib/features/posts/presentation        # -> 0
rg -n "import 'package:flutter" lib/features/notes/presentation           # -> 8 (kontrol positif)
rg -l "import 'package:(sqflite|dio|shared_preferences|firebase)" lib     # -> 5 file, semua di data/
```
