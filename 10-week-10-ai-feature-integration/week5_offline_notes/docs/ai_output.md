# Output AI — Week 10: AI Feature Integration

## Rangkuman Output

### File yang dibuat

| File                                              | Baris | Layer                 | Keterangan                                                                                                |
| ------------------------------------------------- | ----- | --------------------- | --------------------------------------------------------------------------------------------------------- |
| `lib/ai/ai_service.dart`                          | 320   | infrastruktur bersama | `ask()` + `recognizeText()`, `AiException`, timeout 30 dtk, peta status HTTP, daftar hitam model shutdown |
| `lib/ai/models/ai_request.dart`                   | 152   | infrastruktur bersama | DTO `generateContent` + `systemInstruction`                                                               |
| `lib/ai/models/ai_response.dart`                  | 152   | infrastruktur bersama | DTO respons + `promptFeedback`, `finishReason`                                                            |
| `lib/ai/storage/api_key_store.dart`               | 47    | infrastruktur bersama | kontrak `ApiKeyStore` + impl secure storage                                                               |
| `lib/ai/providers/ai_providers.dart`              | 68    | infrastruktur bersama | `aiServiceProvider`, `hasApiKeyProvider`, `AiApiKeyNotifier`                                              |
| `lib/features/chat/models/chat_message.dart`      | 105   | domain-fitur          | value object pesan + `copyWith`, equality                                                                 |
| `lib/features/chat/providers/chat_providers.dart` | 221   | presentation          | `ChatNotifier`, system prompt, `sendMessage`, `retryLastMessage`                                          |
| `lib/features/chat/widgets/message_bubble.dart`   | 237   | presentation          | bubble 4 varian + `ChatInput` + tombol "Coba lagi"                                                        |
| `lib/features/chat/pages/chat_page.dart`          | 165   | presentation          | 3 state `AsyncValue.when` + empty state                                                                   |
| `test/ai/ai_service_test.dart`                    | 575   | test                  | 29 test (MockClient + ApiKeyStore in-memory, 15 peta error, 3 regresi "model basi")                       |
| `test/features/chat/chat_test.dart`               | 408   | test                  | 24 test (notifier + fallback)                                                                             |
| `test/features/chat/chat_page_test.dart`          | 177   | test                  | 7 widget test                                                                                             |

File yang **diubah** (bukan baru): `lib/router.dart` (chat masuk
`ShellRoute`), `lib/core/routes.dart` (`AppRoutes.chat`),
`settings_page.dart` (kartu API key + peringatan privasi),
`pubspec.yaml` (+`http`, +`flutter_secure_storage`, **−**`mockito`,
**−**`build_runner`).

### Tabel usulan AI vs keputusan final

Ringkas di sini; alasan utuh per baris ada di `ai-log.md` §9.

| #   | Usulan / kondisi dari output AI                                   | Keputusan    | Alasan singkat                                                                                                                                              |
| --- | ----------------------------------------------------------------- | ------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1   | Mock `FlutterSecureStorage` dengan `mockito` + `build_runner`     | **Ditolak**  | `build_runner` gagal di lingkungan ini; mock tulisan tangan salah signature 4×. Ganti `ApiKeyStore` + `MockClient` → tanpa dependensi baru, test tetap kuat |
| 2   | System prompt disisipkan sebagai pesan user pertama di `contents` | **Ditolak**  | Gemini punya `systemInstruction`. Disisipkan ke `contents` = riwayat memanjang tiap putaran                                                                 |
| 3   | Cukup cek `candidates` kosong, tidak perlu `finishReason`         | **Ditolak**  | Konten yang diblokir safety terlihat sebagai "respons kosong" → pesan menyesatkan                                                                           |
| 4   | Tab chat di luar `ShellRoute`                                     | **Ditolak**  | `NavigationBar` hilang; chat bukan tab sejajar                                                                                                              |
| 5   | Model Gemini lama                                                 | **Ditolak**  | Sudah tidak dilayani; analyzer tetap hijau (cacat paling berbahaya, B2)                                                                                     |
| 6   | Bubble error menghapus diri saat retry                            | **Diterima** | Tanpa itu error menumpuk ganda tiap kali gagal                                                                                                              |
| 7   | Batasi riwayat (maks 10 pesan)                                    | **Diterima** | Biaya token tak terukur + risiko melebihi konteks model                                                                                                     |
| 8   | `ChatInput` stateful dengan controller                            | **Diterima** | Versi stateless tidak pernah membersihkan teks & tak bisa disable per keadaan                                                                               |
| 9   | `addErrorMessage('… ${e.toString()}')`                            | **Ditolak**  | Membocorkan detail exception internal ke layar pengguna → `AiException` + pesan generik                                                                     |

## Yang **benar** sejak output pertama

Bukan hanya cacat yang layak dicatat. Ini yang tidak perlu saya ubah:

- Pemisahan `lib/ai/` dari `features/chat/` (service vs state UI).
- Pemilihan **secure storage**, bukan hardcode dan bukan
  shared_preferences.
- `AsyncValue.when` untuk 3 state di halaman chat.
- Penempatan chat sebagai tab ketiga (iduenya benar, wiring-nya yang salah).
- Bentuk DTO request/response yang mengikuti skema Gemini.
