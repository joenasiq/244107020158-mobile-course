# Cakupan Kode (Coverage) — Minggu 12

Dihasilkan otomatis oleh `tool/coverage_summary.dart` dari `coverage/lcov.info` (perintah: `flutter test --coverage`).

## Ringkasan

| Metrik | Nilai |
|---|---|
| Baris dieksekusi | 815 |
| Baris terukur | 1097 |
| Persentase | 74.29% |
| File dengan data | 35 |

## Per file (terendah lebih dulu)

| File | Baris hit | Baris ditemukan | Persen |
|---|---:|---:|---:|
| `lib/features/notes/data/db.dart` | 0 | 7 | 0.0% |
| `lib/features/notes/data/repositories/note_repository_impl.dart` | 0 | 34 | 0.0% |
| `lib/features/posts/data/dio_client.dart` | 0 | 5 | 0.0% |
| `lib/features/posts/data/models/post_model.dart` | 0 | 8 | 0.0% |
| `lib/features/posts/data/repositories/post_repository_impl.dart` | 0 | 36 | 0.0% |
| `lib/features/settings/data/repositories/prefs_repository_impl.dart` | 0 | 12 | 0.0% |
| `lib/ai/providers/ai_providers.dart` | 2 | 22 | 9.1% |
| `lib/ai/storage/api_key_store.dart` | 1 | 7 | 14.3% |
| `lib/features/posts/presentation/providers/posts_providers.dart` | 5 | 18 | 27.8% |
| `lib/features/notes/presentation/providers/notes_providers.dart` | 35 | 50 | 70.0% |
| `lib/features/notes/presentation/pages/note_detail_page.dart` | 35 | 46 | 76.1% |
| `lib/features/settings/presentation/pages/settings_page.dart` | 106 | 137 | 77.4% |
| `lib/ai/models/ai_request.dart` | 24 | 31 | 77.4% |
| `lib/features/settings/presentation/providers/settings_providers.dart` | 11 | 14 | 78.6% |
| `lib/ai/ai_service.dart` | 70 | 87 | 80.5% |
| `lib/ai/models/ai_response.dart` | 46 | 57 | 80.7% |
| `lib/main.dart` | 13 | 16 | 81.3% |
| `lib/router.dart` | 26 | 32 | 81.3% |
| `lib/features/notes/presentation/pages/notes_page.dart` | 130 | 155 | 83.9% |
| `lib/features/chat/pages/chat_page.dart` | 55 | 62 | 88.7% |
| `lib/features/chat/models/chat_message.dart` | 21 | 23 | 91.3% |
| `lib/features/chat/widgets/message_bubble.dart` | 72 | 75 | 96.0% |
| `lib/core/failures.dart` | 5 | 5 | 100.0% |
| `lib/core/format.dart` | 4 | 4 | 100.0% |
| `lib/core/note_validation.dart` | 3 | 3 | 100.0% |
| `lib/core/routes.dart` | 1 | 1 | 100.0% |
| `lib/features/chat/providers/chat_providers.dart` | 77 | 77 | 100.0% |
| `lib/features/notes/data/models/note_model.dart` | 21 | 21 | 100.0% |
| `lib/features/notes/domain/entities/note.dart` | 1 | 1 | 100.0% |
| `lib/features/notes/domain/usecases/get_notes.dart` | 3 | 3 | 100.0% |
| `lib/features/notes/domain/usecases/search_notes.dart` | 5 | 5 | 100.0% |
| `lib/features/notes/domain/usecases/sync_notes.dart` | 6 | 6 | 100.0% |
| `lib/features/notes/presentation/widgets/note_tile.dart` | 28 | 28 | 100.0% |
| `lib/features/notes/presentation/widgets/search_bar.dart` | 8 | 8 | 100.0% |
| `lib/features/posts/domain/entities/post.dart` | 1 | 1 | 100.0% |

## Cara membaca

- Angka ini **petunjuk**, bukan target. 100% baris tidak menjamin perilaku benar; test yang salah tetap bisa menyentuh semua baris.
- File dengan 0% biasanya adalah kode platform/entry point (`main.dart`, widget platform) yang tidak dijalankan di unit test, atau lapisan data yang sengaja diganti fake.
- Cabang penting yang tidak terukur (mis. jalur SQLite nyata) diuji terpisah lewat `integration_test/app_test.dart` di emulator.
