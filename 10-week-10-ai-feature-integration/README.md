# WEEK 10: AI Feature Integration (Chat Google Gemini)

---

## Praktikum — Fitur Chat dengan AI

Satu fitur AI terintegrasi ke aplikasi catatan offline-first: **chat dengan
Google Gemini** sebagai tab ketiga (`Asisten AI`).

| Komponen | Lokasi | Peran |
| --- | --- | --- |
| `AiService` | `lib/ai/ai_service.dart` | HTTP ke Gemini, timeout 30 dtk, `AiException` dengan pesan ramah |
| DTO request/response | `lib/ai/models/` | `generateContent` + `systemInstruction`, `finishReason`, `promptFeedback` |
| `ApiKeyStore` | `lib/ai/storage/api_key_store.dart` | kontrak penyimpanan key + impl `flutter_secure_storage` |
| Provider AI | `lib/ai/providers/ai_providers.dart` | `aiServiceProvider`, `hasApiKeyProvider`, `AiApiKeyNotifier` |
| `ChatNotifier` | `lib/features/chat/providers/chat_providers.dart` | state percakapan, system prompt, kirim, **fallback retry** |
| UI chat | `lib/features/chat/{pages,widgets}/` | bubble 4 varian, input, 3 state `AsyncValue.when` |
| Kartu API Key | `lib/features/settings/presentation/pages/settings_page.dart` | simpan/hapus key + peringatan privasi |

Fitur ini **offline-first-nya tidak diganggu**: chat hanya menambah tab,
semua perilaku catatan/sync/tema tetap seperti Minggu 5–9.

---

## Screenshots

Dihasilkan otomatis oleh `test/screenshot_test.dart` (widget test yang
menulis PNG lewat `RenderRepaintBoundary`), bukan tangkapan layar manual —
jadi deterministik dan bisa di-regenerate dengan `flutter test`.

| State | Keterangan | File |
| --- | --- | --- |
| Chat, API key tersedia, percakapan kosong | empty state "Mulai percakapan" + input | `screenshots/chat_empty.png` |
| Chat berisi percakapan | bubble user kanan, bubble AI kiri, timestamp | `screenshots/chat_conversation.png` |
| Chat tanpa API key | ajakan mengatur key + tombol "Buka Pengaturan" | `screenshots/chat_no_api_key.png` |
| Pengaturan (diskroll ke kartu AI) | field key ter-mask + peringatan privasi | `screenshots/settings_ai_key.png` |

> **Batas verifikasi**: screenshot di atas dirender pada canvas headless
> oleh widget test, **bukan** di emulator/device. Penulis portofolio ini
> memakai model teks-murni tanpa visi, jadi gambar-gambar itu **tidak
> dilihat** — yang dibuktikan hanyalah *ter-render* (test hijau + ukuran
> file wajar). Konfirmasi visual tetap harus dilakukan manusia.

12 screenshot lama (catatan, sync, pencarian, tema) tetap ada dan tetap
hijau — tidak ada regresi UI dari penambahan fitur AI.

---

## Workflow (6 Langkah)

### 1. Prompt (5 slot)
- **Peran**: Senior Flutter Developer (Clean Architecture, Riverpod 3, HTTP)
- **Konteks**: project hasil refactor Minggu 7, dependency rule dijaga grep,
  `retry: (retryCount, error) => null` di semua async provider
- **Tugas**: satu fitur AI terintegrasi (chat) + layer AI terpisah + key di
  secure storage + error handling & fallback + test tanpa jaringan/native
- **Batas**: jangan ubah arsitektur 3 layer; Riverpod `Notifier` saja;
  Material 3 + `Colors.indigo`; GoRouter; `const` constructor; komentar Indonesia
- **Output**: kode per file + test + dokumentasi + trade-off

Prompt utuh: [`week5_offline_notes/docs/ai_prompt.md`](week5_offline_notes/docs/ai_prompt.md)

### 2. Generate
AI menghasilkan 8 file dengan struktur layer yang **benar** (`lib/ai/`
terpisah dari `features/chat/`), memakai secure storage (bukan hardcode),
dan `AsyncValue.when` di halaman chat.

### 3. Verify — 17 cacat ditemukan
4 reproducible oleh analyzer, **13 hanya terlihat oleh pembacaan** karena
analyzer tetap hijau. Contoh yang paling berbahaya:

| Cacat | Kenapa lolos alat |
| --- | --- |
| System prompt disisipkan sebagai pesan user di `contents` | Sintaks benar, semantics salah |
| Tidak ada `.timeout()` | Future menggantung = spinner abadi, compile mulus |
| `addErrorMessage('… ${e.toString()}')` | Compiler tidak peduli itu **kebocoran informasi** |
| Rute `/chat` di luar `ShellRoute` | `NavigationBar` hilang, tidak ada error |
| Mock `FlutterSecureStorage` tulisan tangan | **Ini yang tertangkap**: 4× `invalid_override` |

Detail: `docs/ai-log.md` §3.

### 4. Test — bukti, bukan pendapat
```
flutter analyze  → No issues found!
dart format      → 47 files (0 changed)
flutter test     → +94: All tests passed!
```
64 test baru (29 `ai_service_test` + 24 `chat_test` + 7 `chat_page_test`
+ 4 screenshot AI). Semua test AI **tanpa jaringan** (`MockClient`) dan
**tanpa plugin native** (`ApiKeyStore` in-memory).

### 5. Refactor
- **Buang `mockito` + `build_runner`** dari `pubspec.yaml` → ganti abstraksi
  `ApiKeyStore` + `MockClient` bawaan `package:http`. Dev dependency turun
  2 paket, test lebih cepat, tanpa codegen.
- System prompt pindah ke field `systemInstruction`.
- 15 kondisi kegagalan dipetakan ke `AiException` (semua punya test).
- Fallback: tombol **"Coba lagi"** pada bubble error → `retryLastMessage()`
  mengulang prompt terakhir **tanpa menduplikasi bubble user**.
- Rute `/chat` masuk ke dalam `ShellRoute`; path hardcoded → `AppRoutes.chat`.
- `ChatInput` jadi `ConsumerStatefulWidget` dengan controller (teks dibersihkan,
  tombol kirim bisa di-disable per keadaan).

### 6. Explain (tanpa buka AI)
- **Kenapa `lib/ai/` di luar fitur?** Infrastruktur **bersama lintas-fitur**
  (chat sekarang, OCR nanti), kedudukannya sama dengan `lib/core/`.
  Membuktikannya: `lib/ai/` tidak mengimpor `features/` sama sekali.
- **Kenapa `ApiKeyStore` berupa interface?** `flutter_secure_storage`
  butuh platform channel → tidak bisa dipakai di test. Abstraksi membuat
  test deterministik tanpa mock framework.
- **Kenapa `systemInstruction`?** Riwayat tidak memanjang tiap putaran dan
  model tidak mengiranya percakapan nyata.
- **Kenapa fallback bukan jawaban offline?** Chat tanpa jaringan memang
  mustahil; jawaban palsu lebih buruk daripada mengakui gagal.

---

## Temuan Terpenting Minggu Ini: "Perbaikan" Saya Juga Halusinasi

Bukan temuan AI — temuan **terhadap diri sendiri**, dan ini inti pelajaran
Minggu 10.

| Langkah | Model yang dipakai | Sumber pengetahuan | Status |
| --- | --- | --- | --- |
| 1 | model tua usulan AI | training data AI | basi |
| 2 | `gemini-2.0-flash` (usulan **saya**) | training data **saya** | **juga basi** |
| 3 | `gemini-3.6-flash` | dokumen resmi, diakses 6 Des 2026 | benar |

Bukti dari [`ai.google.dev/gemini-api/docs/deprecations`](https://ai.google.dev/gemini-api/docs/deprecations):
`gemini-2.0-flash` → rilis 5 Feb 2025, **shutdown 1 Jun 2026**, pengganti
resmi `gemini-3.6-flash`. Dan [`docs/models`](https://ai.google.dev/gemini-api/docs/models)
mencantumkan "Gemini 2.0 Flash **(Shut down)**". Hari ini 6 Des 2026 —
sudah lewat lima bulan.

**Tidak ada satu pun alat yang memperingatkan**: analyzer hijau, 94 test
hijau, format bersih. Penyebabnya struktural — semua test memakai
`MockClient`, dan mock yang baik menerima model apa pun karena mock tidak
mengenal katalog model Google.

Tindakan (ada kodenya, bukan niat):
1. `kDefaultAiModel = 'gemini-3.6-flash'` + komentar berisi **URL & tanggal verifikasi**.
2. `kShutdownAiModels` — daftar hitam model shutdown.
3. 3 test regresi: model default tidak di daftar hitam; string-nya eksplisit;
   override model dihormati.
4. Aturan kerja baru: **klaim tentang dunia nyata (versi API, harga, kuota,
   tanggal shutdown) tidak boleh diambil dari training data.**

---

## AI Review (terima / tolak)

| # | Temuan | Level | Keputusan | Alasan |
| --- | --- | --- | --- | --- |
| 1 | Pakai `mockito` + `build_runner` untuk mock secure storage | Saran | **❌ TOLAK** | `build_runner` gagal di lingkungan ini; mock tulisan tangan salah signature 4×. `ApiKeyStore` + `MockClient` sama kuat tanpa dependensi baru |
| 2 | Simpan key di `SharedPreferences` agar konsisten dengan `darkMode` | Saran | **❌ TOLAK** | `SharedPreferences` tidak terenkripsi. Key = kredensial → wajib Keystore/Keychain. Konsistensi tidak boleh mengorbankan keamanan |
| 3 | System prompt sebagai pesan user pertama di `contents` | Blocker | **❌ TOLAK** | Gemini punya `systemInstruction` khusus |
| 4 | Cukup cek `candidates` kosong, tak perlu `finishReason` | Saran | **❌ TOLAK** | Konten terblokir safety terlihat sebagai "respons kosong" → pesan menyesatkan |
| 5 | Tab chat di luar `ShellRoute` | Saran | **❌ TOLAK** | `NavigationBar` hilang, indeks tab kacau |
| 6 | Bubble error menghapus diri saat retry | Blocker | **✅ TERIMA** | Tanpa itu error menumpuk ganda |
| 7 | Batasi riwayat (maks 10 pesan) | Saran | **✅ TERIMA** | Biaya token tak terukur + risiko melebihi konteks model |
| 8 | `ChatInput` stateful dengan controller | Saran | **✅ TERIMA** | Versi stateless tidak pernah membersihkan teks |

**3 diterima, 5 ditolak.** Disclosure penting (mengikuti pola Minggu 9):
#1–#5 adalah pendekatan yang muncul dari **kode hasil generate**;
#6–#8 adalah **audit manusia** saya, bukan usulan AI. Yang paling berisiko
diterima tanpa pikir panjang: **#2** (konsistensi > keamanan) dan
**#1** ("standar industri" terdengar selalu benar).

---

## Refactoring Challenge (3)

| # | Challenge | Status | Bukti |
| --- | --- | --- | --- |
| 1 | Hilangkan dependensi yang tidak perlu | ✅ | `mockito` + `build_runner` dibuang; test AI justru naik 20 → 29 |
| 2 | Jaga dependency rule 3 layer saat menambah lapisan baru | ✅ | grep: 16 benturan infrastruktur di `lib/`, **0** di `presentation/` dan `domain/` (`docs/grep_verification.md` §1) |
| 3 | Pisahkan kontrak dari implementasi untuk hal yang tidak bisa di-test | ✅ | `ApiKeyStore` (kontrak) vs `SecureApiKeyStore` (impl native) |

---

## Verifikasi Mesin

```bash
flutter analyze
# No issues found!

dart format --output=none --set-exit-if-changed .
# Formatted 47 files (0 changed)

flutter test
# 00:11 +94: All tests passed!
```

Rincian 94 = 30 test lama (18 unit + 12 screenshot) + 64 test baru.

---

## Ringkasan Kode Baru

| File | Baris | Test |
| --- | --- | --- |
| `lib/ai/ai_service.dart` | 320 | — |
| `lib/ai/models/ai_request.dart` | 152 | 4 (serialisasi) |
| `lib/ai/models/ai_response.dart` | 152 | — |
| `lib/ai/storage/api_key_store.dart` | 47 | — |
| `lib/ai/providers/ai_providers.dart` | 68 | — |
| `lib/features/chat/models/chat_message.dart` | 105 | 8 |
| `lib/features/chat/providers/chat_providers.dart` | 221 | 16 |
| `lib/features/chat/widgets/message_bubble.dart` | 237 | 7 (widget) |
| `lib/features/chat/pages/chat_page.dart` | 165 | ↑ |
| `test/ai/ai_service_test.dart` | 575 | 29 |
| `test/features/chat/chat_test.dart` | 408 | 24 |
| `test/features/chat/chat_page_test.dart` | 177 | 7 |
| **Total kode produksi baru** | **1467** | — |
| **Total test baru** | **1160** | **60** (+4 screenshot AI = 64) |

Satu catatan jujur soal angka: 1467 baris itu **termasuk komentar
Indonesia yang panjang** (banyak file berdoc-comment 15–25 baris). Kode
operasionalnya jauh lebih kecil. Minggu 9 menambah ~115 baris; Minggu 10
menambah ~1.4k karena integrasi API nyata membutuhkan DTO, peta error,
dan lapisan keamanan — bukan karena arsitekturnya embellished.

### Satu aturan portofolio yang TIDAK bisa dipenuhi penuh: `const`

Aturan melarang `DateTime.now()` di dalam konstruktor, dan itu sudah
diperbaiki (`timestamp` kini required, dikendalikan pemanggil). Tapi
klaim awal saya — "jadikan required → konstruktor bisa `const`" —
**salah**: `DateTime` tidak punya const constructor, analyzer menolak
`const DateTime(2026, 1, 1)`. Jadi `ChatMessage` sah ditandai `const`
namun **tidak akan pernah** bisa di-invokasi sebagai const. Satu-satunya
jalan adalah menyimpan epoch millis sebagai `int`; trade-off keterbacaan
itu tidak sepadan sekarang. Detail: `docs/ai-log.md` §8.2.

---

## Stack Teknologi

- **Flutter / Dart** (Material 3, `colorSchemeSeed: Colors.indigo`)
- **Riverpod 3** — `Notifier`, `FutureProvider`, `retry: (retryCount, error) => null`
- **GoRouter** — `ShellRoute` 3 tab
- **`http` ^1.2.0** — Gemini REST (bukan Dio; Dio tetap untuk fitur posts)
- **`flutter_secure_storage` ^9.0.0** — API key (Android Keystore / iOS Keychain)
- **SQLite (sqflite)** — penyimpanan catatan (tak diubah)
- **Tanpa mockito / build_runner** — test memakai `MockClient` + abstraksi

---

## Cara Menjalankan

```bash
cd 10-week-10-ai-feature-integration/week5_offline_notes
$env:PUB_CACHE = "C:\PubCache"        # lingkungan mesin ini
$env:FLUTTER_ROOT = "C:\Users\H P\flutter"
flutter pub get
flutter analyze                       # No issues found!
flutter test                          # +94: All tests passed!
flutter run
```

**Syarat fitur AI**: aplikasi **tidak** menyertakan API key apa pun
(sengaja — tidak ada kredensial di repo). Dapatkan key di
https://ai.google.dev/ , lalu:

### Langkah uji manual
1. Buka aplikasi → tab **Pengaturan** → kartu **AI API Key**.
2. Tempel key → **Simpan API Key** → snackbar "API Key berhasil disimpan!",
   field menjadi ter-mask dengan hint *"API Key sudah tersimpan"*.
3. Pindah ke tab **Chat AI** → empty state "Mulai percakapan".
4. Ketik *"Apa itu Clean Architecture?"* → kirim → bubble loading →
   jawaban AI (Bahasa Indonesia, 2–3 kalimat).
5. Matikan internet → kirim → bubble error + tombol **"Coba lagi"**.
6. Nyalakan internet → ketuk **"Coba lagi"** → jawaban datang, dan bubble
   pertanyaan **tidak ganda** (ini perilaku fallback yang diuji otomatis).
7. Kembali ke Pengaturan → **Hapus** → chat kembali menampilkan ajakan
   mengatur key.

---

## Dokumentasi Pendukung

| File | Isi |
| --- | --- |
| [`week5_offline_notes/docs/ai-log.md`](week5_offline_notes/docs/ai-log.md) | prompt design, 17 cacat + buktinya, debug, error handling, fallback, privasi, terima/tolak, **§11 batasan** |
| [`week5_offline_notes/docs/ai_prompt.md`](week5_offline_notes/docs/ai_prompt.md) | teks prompt 5 slot + system prompt Gemini apa adanya |
| [`week5_offline_notes/docs/ai_output.md`](week5_offline_notes/docs/ai_output.md) | daftar file hasil AI + tabel usulan vs keputusan |
| [`week5_offline_notes/docs/grep_verification.md`](week5_offline_notes/docs/grep_verification.md) | verifikasi layer + privasi, **termasuk jebakan grep palsu** yang hampir saya tanda tangani |

---

## Refleksi

### Satu halusinasi AI apa yang Anda temukan dan bagaimana membuktikannya?

**Halusinasi AI**: mock `FlutterSecureStorage` ditulis tangan dengan
parameter posisi, padahal API-nya bernama. **Bukti**: analyzer menolak —
`'MockFlutterSecureStorage.write' isn't a valid override of
'FlutterSecureStorage.write'` (4×). Yang menarik, **halusinasi yang paling
berbahaya justru milik saya**: saya "memperbaiki" model basi AI dengan
`gemini-2.0-flash`, yang menurut dokumen resmi Google sudah **shutdown
1 Juni 2026**. Analyzer dan 94 test tidak bisa menangkapnya karena nama
model adalah fakta dunia nyata, bukan fakta bahasa Dart. Buktinya:
`ai.google.dev/gemini-api/docs/deprecations`, diakses 6 Des 2026.

### Prompt mana yang paling membantu dan apa yang Anda ubah?

**Paling membantu**: slot **Batas** yang berbunyi *"test harus berjalan
tanpa jaringan dan tanpa plugin native"*. Batas itulah yang memaksa
munculnya abstraksi `ApiKeyStore` + `MockClient` — dan ketika kemudian
dibutuhkan test regresi model, fondasinya sudah ada. **Yang diubah**:
setelah `build_runner` gagal di mesin ini, saya menambahkan batas eksplisit
*"jangan gunakan package yang butuh codegen"*, karena AI akan terus
menyarankan mockito selama batas itu tidak diucapkan.

### Satu refactor apa yang Anda lakukan pada kode AI?

**Membuang `mockito` + `build_runner`** dan menggantinya dengan kontrak
in-memory. Refactor ini *mengurangi* dependensi sambil *menambah* cakupan
test (20 → 29). Biasanya refactor berarti menambah abstraksi; di sini
justru membuang lapisan, karena lapisan itu tidak pernah benar-benar
menyelesaikan masalah (mock-nya sendiri salah signature).

### Keputusan terima/tolak mana yang paling sulit?

**Menolak saran menyimpan API key di `SharedPreferences`** (temuan #2).
Alasan sulit: argumennya rapi — aplikasi ini sudah menyimpan preferensi
tema di sana, jadi "konsisten". Risikonya tidak terlihat di test apa pun
dan tidak terlihat di UI; yang ada hanya fakta bahwa `SharedPreferences`
adalah XML/plist **tidak terenkripsi** di storage aplikasi. Keputusan ini
bergantung sepenuhnya pada pengetahuan tentang dunia nyata yang **tidak
ada di kode**, persis seperti bug model basi di atas.

### Apa yang belum terbukti? (pertanyaan tambahan khas Minggu 10)

Bahwa fitur ini **hidup**. Semua test memakai response yang saya karang
sendiri. Uji manual dengan API key nyata (langkah 1–7 di atas) adalah
satu-satunya bukti bahwa request benar-benar diterima Gemini — dan
ketiadaan bukti itu justru tempat bug model basi bersembunyi. Rinciannya
di `docs/ai-log.md` §11.

---

## Peta File

```
10-week-10-ai-feature-integration/
├── week5_offline_notes/
│   ├── lib/
│   │   ├── ai/                                   # BARU: lapisan AI (modul inti bersama)
│   │   │   ├── ai_service.dart                   # BARU (320)
│   │   │   ├── models/
│   │   │   │   ├── ai_request.dart               # BARU (152)
│   │   │   │   └── ai_response.dart              # BARU (152)
│   │   │   ├── providers/
│   │   │   │   └── ai_providers.dart             # BARU (68)
│   │   │   └── storage/
│   │   │       └── api_key_store.dart            # BARU (47)
│   │   ├── features/
│   │   │   ├── chat/                             # BARU: fitur chat AI
│   │   │   │   ├── models/chat_message.dart      # BARU (105)
│   │   │   │   ├── providers/chat_providers.dart # BARU (221)
│   │   │   │   ├── widgets/message_bubble.dart   # BARU (237)
│   │   │   │   └── pages/chat_page.dart          # BARU (165)
│   │   │   └── settings/presentation/pages/
│   │   │       └── settings_page.dart            # kartu API key + peringatan privasi
│   │   ├── core/routes.dart                      # + AppRoutes.chat
│   │   └── router.dart                           # /chat masuk ShellRoute (3 tab)
│   ├── test/
│   │   ├── ai/ai_service_test.dart               # BARU (29 test)
│   │   └── features/chat/
│   │       ├── chat_test.dart                    # BARU (24 test)
│   │       └── chat_page_test.dart               # BARU (7 widget test)
│   ├── docs/
│   │   ├── ai-log.md                             # Week 10 (prompt, 17 cacat, fallback, privasi, batasan)
│   │   ├── ai_prompt.md                          # Week 10
│   │   ├── ai_output.md                          # Week 10
│   │   └── grep_verification.md                  # Week 10
│   ├── pubspec.yaml                              # +http, +flutter_secure_storage, −mockito, −build_runner
│   └── README.md                                 # README aplikasi
├── screenshots/                                  # 16 PNG (4 baru: chat_empty, chat_conversation,
│                                                 #   chat_no_api_key, settings_ai_key)
└── README.md                                     # File ini
```

> Log Week 9 (fitur pencarian) **tidak ditimpa** — masih utuh di
> `09-week-9-ai-assisted-development/week5_offline_notes/docs/ai-log.md`.
> Folder Week 10 adalah salinan project, jadi dokumen `docs/` di dalamnya
> ditulis ulang untuk Week 10.
