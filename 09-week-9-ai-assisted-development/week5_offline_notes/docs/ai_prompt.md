# Prompt AI — Week 7: Clean Architecture (Feature-First Refactor)

## Konteks
Saya mahasiswa D4 Teknik Informatika (244107020158 - TI-3D) mengerjakan
portofolio Pemrograman Mobile minggu ke-7. Topik: Clean Architecture
feature-first. AI boleh mengusulkan reorganisasi, tetapi saya yang menilai
trade-off-nya dan memutuskan struktur final.

## Prompt Utama (AI Prompt Challenge codelab, diadaptasi ke project ini)

> Project Flutter saya: `week5_offline_notes` (catatan offline: SQLite
> sqflite, antrean sync dirty flag, cache posts offline-first, preferensi
> tema).
> Kondisi kini: folder `lib/{data, pages, widgets}` + provider tercampur di
> `data/providers.dart`, repository tercampur dengan implementasi (interface
> dan impl satu kelas), entity `Note` masih membawa `toMap/fromMap`, logika
> sync + cache posts hidup di `data/sync.dart` tanpa kontrak, dan widget
> `note_tile.dart` memuat fungsi format tanggal.
> Tugas:
> 1. Usulkan struktur feature-first Clean Architecture (presentation/domain/
>    data) untuk fitur notes, posts, dan settings.
> 2. Untuk tiap file lama, sebutkan tujuan barunya (pindah/pecah/hapus).
> 3. Tandai bagian yang over-engineering bila diterapkan ke CRUD sederhana,
>    dan kapan use case benar-benar dibutuhkan vs repository langsung.
> 4. Tunjukkan wiring DI dengan Riverpod (tanpa package DI tambahan).
> Jelaskan trade-off setiap keputusan.

## Prompt Tambahan (kendala dari codelab & lingkungan)

- `lib/core` harus **murni Dart** — tidak boleh ada import
  `package:flutter...` (termasuk `flutter_riverpod`) karena grep
  sterilitas codelab memeriksa `lib/core` juga. Akibatnya `forceOfflineProvider`
  tidak bisa tinggal di core.
- Behavior harus **identik**: baseline sebelum refactor `flutter analyze`
  bersih + 15/15 test hijau (termasuk 9 screenshot widget test). Setelah
  refactor harus tetap hijau, dan screenshot before/after harus sama.
- Gaya tetap seperti minggu sebelumnya: komentar Indonesia, Riverpod
  Notifier/AsyncNotifier saja, GoRouter, `const` constructors,
  `colorSchemeSeed: Colors.indigo` + `useMaterial3`,
  `retry: (retryCount, error) => null` pada semua async provider.
- Jangan membuat fitur baru — hanya pindahkan & pisahkan kode yang sudah
  jalan (sesuai praktikum codelab).
