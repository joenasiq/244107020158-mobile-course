# week5_offline_notes

Aplikasi catatan **offline-first** dengan **asisten AI** (Google Gemini).
Project ini berkembang lintas minggu praktikum Pemrograman Mobile:

| Minggu | Kontribusi ke project ini |
| --- | --- |
| 5 | Catatan lokal (SQLite) + antrean sync dirty-flag + cache posts offline-first |
| 7 | Refactor ke Clean Architecture feature-first (`presentation → domain ← data`) |
| 9 | Fitur pencarian judul catatan (case-insensitive) |
| 10 | **Integrasi fitur AI**: chat dengan Google Gemini + penyimpanan API key aman |
| 11 | **Optimasi performa**: rebuild root 1→0 di 3 halaman, `GoRouter` sekali, kebocoran controller 10→0 |
| 12 | **Pengujian & QA**: 23 test unit/widget baru, 1 integration test alur utama, 3 bug diperbaiki dengan bukti merah→hijau |
| 13 | **CI/CD**: workflow GitHub Actions (format/analyze/test/build), artefak APK+AAB, versi `1.1.0+13`; trigger CI yang mati diperbaiki |

Tugas/analisis per minggu ada di README folder induk
(`../README.md`); file ini hanya mendeskripsikan aplikasinya.

---

## Fitur

- **Catatan offline** — CRUD ke SQLite; setiap catatan punya *dirty flag*
  yang ditandai di UI sampai berhasil tersinkron.
- **Antrean sync** — saat toggle *Paksa Offline* aktif, perubahan disimpan
  lokal dan diantrekan; saat online, antrean dikirim (last-write-wins).
- **Cache posts** — feed dari Dio di-cache lokal agar tetap terbaca offline.
- **Pencarian judul** — filter case-insensitive dengan empty state.
- **Tema terang/gelap** — preferensi di `SharedPreferences`.
- **Chat AI** (Minggu 10) — tab ketiga; percakapan berbahasa Indonesia,
  jawaban singkat, error ramah, dan fallback *Coba lagi*.
- **OCR** — `AiService.recognizeText()` sudah tersedia (multimodal Gemini),
  **belum ada UI**-nya.

---

## Struktur

```
lib/
├── main.dart                 # composition root + tema Material 3
├── router.dart               # GoRouter: ShellRoute 3 tab + detail catatan
├── core/                     # murni Dart, lintas fitur (tanpa import framework)
│   ├── failures.dart         # sealed class Failure + pesan ramah
│   ├── format.dart           # fungsi format tanggal (dipakai banyak widget)
│   └── routes.dart           # AppRoutes — satu sumber kebenaran path
├── ai/                       # lapisan AI (modul inti bersama, seperti core/)
│   ├── ai_service.dart       # HTTP Gemini, AiException, timeout, peta status
│   ├── models/               # DTO generateContent (request + response)
│   ├── providers/            # aiServiceProvider, hasApiKeyProvider, AiApiKeyNotifier
│   └── storage/              # ApiKeyStore (kontrak) + SecureApiKeyStore (native)
└── features/
    ├── chat/                 # models, providers, widgets, pages
    ├── notes/                # domain (entity, repo kontrak, use cases),
    │                         # data (db, model, repo impl), presentation
    ├── posts/                # domain, data (dio_client, repo impl), presentation
    └── settings/             # domain (kontrak prefs), data (impl), presentation
```

**Aturan dependensi** yang dijaga:

- `domain/` tidak mengimpor Flutter, sqflite, dio, http, firebase,
  shared_preferences, atau flutter_secure_storage.
- `presentation/` tidak menyentuh infrastruktur mentah (`openDatabase`,
  `Dio()`, `jsonDecode`, `SharedPreferences.getInstance`,
  `FlutterSecureStorage`) — semuanya lewat provider/repository.
- `lib/ai/` tidak pernah mengimpor `features/` (jadi ia daun, bukan
  lapisan yang mencuri dependensi).

Buktinya dijalankan sebagai grep, dicatat di
[`docs/grep_verification.md`](docs/grep_verification.md).

---

## Menjalankan

```bash
flutter pub get
flutter run                  # atau: flutter run -d <device-id>
```

Catatan lingkungan mesin pengembangan:

```powershell
$env:PUB_CACHE    = "C:\PubCache"
$env:FLUTTER_ROOT = "C:\Users\H P\flutter"
```

### Mengaktifkan chat AI

Aplikasi **tidak** membawa API key apa pun (sengaja — tidak ada
kredensial yang ikut ter-commit).

1. Buat key di https://ai.google.dev/
2. Jalankan aplikasi → tab **Pengaturan** → kartu **AI API Key**.
3. Tempel key → **Simpan API Key**. Key masuk secure storage perangkat
   (Android Keystore / iOS Keychain) dan **tidak pernah** ditampilkan balik.
4. Buka tab **Chat AI**.

Selama key belum ada, chat menampilkan ajakan mengatur key dan input
pesannya disembunyikan — aplikasi tetap bisa dipakai penuh untuk catatan,
pencarian, dan pengaturan.

Model default: **`gemini-3.6-flash`** (badge *Stable* per dokumen resmi
Google, 6 Des 2026). Gantinya di `lib/ai/ai_service.dart` (`kDefaultAiModel`)
— perbarui juga test regresinya bila model berganti.

---

## Test

```bash
flutter analyze                                     # No issues found!
dart format --output=none --set-exit-if-changed .    # 47 files (0 changed)
flutter test                                        # +94: All tests passed!
```

| Suite | Test | Menjelaskan |
| --- | --- | --- |
| `test/ai/ai_service_test.dart` | 29 | peta error 15 kondisi, serialisasi `systemInstruction`, key tidak masuk body, regresi model shutdown |
| `test/features/chat/chat_test.dart` | 24 | model pesan, `ChatNotifier`, fallback retry |
| `test/features/chat/chat_page_test.dart` | 7 | 3 state halaman, kirim pesan, tombol "Coba lagi" |
| `test/screenshot_test.dart` | 16 | render semua layar → PNG ke `../screenshots/` |
| `test/` lainnya (`format_test` 3, `get_notes_test` 2, `note_test` 5, `search_test` 5, `sync_test` 3) | 18 | perilaku lama yang tidak boleh regresi |

**Semua test AI berjalan tanpa jaringan dan tanpa plugin native**:
`http.Client` diganti `MockClient` (bawaan `package:http`) dan
`ApiKeyStore` diganti implementasi in-memory. Karena itu tidak ada test
yang membutuhkan `build_runner`, Android emulator, atau kunci asli.

Konsekuensi yang perlu disadari: test hijau **tidak** membuktikan fitur AI
berfungsi melawan Gemini sungguhan. Uji manual dengan key nyata tetap
wajib — lihat `docs/ai-log.md` §11.

---

## Dokumen

- [`docs/ai-log.md`](docs/ai-log.md) — log AI Minggu 10: prompt design,
  17 cacat pada output AI beserta buktinya, debug, error handling,
  fallback, privasi, keputusan terima/tolak, dan batasan yang belum terbukti.
- [`docs/ai_prompt.md`](docs/ai_prompt.md) — prompt 5 slot + system prompt Gemini.
- [`docs/ai_output.md`](docs/ai_output.md) — daftar file hasil AI vs keputusan final.
- [`docs/grep_verification.md`](docs/grep_verification.md) — verifikasi layer & privasi.
- [`../README.md`](../README.md) — laporan tugas Minggu 11 (metrik before/after, temuan, refleksi).
