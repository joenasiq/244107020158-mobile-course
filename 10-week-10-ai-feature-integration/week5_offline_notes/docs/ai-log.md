# AI Log — Week 10: AI Feature Integration (Chat Google Gemini)

Dokumen ini memuat **prompt design**, **output AI**, **verifikasi**,
**error handling**, **fallback**, **perlindungan privasi**, dan
**keputusan terima/tolak** untuk fitur **Chat dengan Google Gemini API**.

Berbeda dari Minggu 9 (AI sebagai *alat bantu menulis kode*), Minggu 10
memakai AI sebagai *fitur di dalam aplikasi*. Karena itu log ini mencatat
dua hal sekaligus:

1. **Bagaimana AI dipakai untuk membangun fitur** (workflow Minggu 9 diteruskan).
2. **Bagaimana fitur AI itu dirancang** agar aman: prompt, error, fallback, privasi.

---

## 0. Ringkasan Fitur

| Aspek | Keputusan |
|---|---|
| Provider | Google Gemini (`generativelanguage.googleapis.com/v1beta`) |
| Model default | `gemini-3.6-flash` (badge **Stable**; diverifikasi ke dokumen resmi 6 Des 2026, lihat §3.3) |
| Endpoint | `models/{model}:generateContent` |
| Transport | `package:http` (`http` ^1.2.0) |
| Penyimpanan key | `flutter_secure_storage` ^9.0.0 (Keystore/Keychain) |
| State | Riverpod 3 `Notifier` + `FutureProvider` |
| Arsitektur | Clean Architecture feature-first, `lib/ai/` = modul inti bersama |
| UI | Tab ketiga "Chat AI" pada `NavigationBar` (GoRouter `ShellRoute`) |

---

## 1. Prompt Design

### 1.1 Prompt untuk AI coding assistant (5 slot)

**Peran**: Senior Flutter Developer (Clean Architecture, Riverpod 3, HTTP).

**Konteks**:
- Project `week5_offline_notes` hasil refactor Minggu 7 (3 layer:
  `presentation → domain ← data`, dependency rule dijaga).
- Sungai kode sudah punya `Failure`, `retry: (retryCount, error) => null`
  di semua async provider, dan `AsyncValue.when` untuk 3 state.
- Yang diminta: **satu** fitur AI terintegrasi (chat), bukan banyak.

**Tugas**:
1. Layer AI terpisah (`lib/ai/`): service, DTO request/response, provider.
2. Fitur `chat` (model, notifier, bubble, page) mengikuti pola fitur lain.
3. API key dari secure storage — **tidak boleh** ada string key di kode.
4. Tangani error + fallback; jangan bocorkan detail internal ke pengguna.

**Batas**:
- Jangan ubah arsitektur 3 layer; `domain` tetap bebas framework.
- Riverpod **Notifier/AsyncNotifier** saja (`StateNotifier` sudah deprecated).
- `colorSchemeSeed: Colors.indigo` + `useMaterial3`.
- `retry: (retryCount, error) => null` pada async provider.
- `const` constructor di widget.
- Test harus jalan **tanpa jaringan** dan **tanpa plugin native**.

**Output yang diharapkan**: kode per file + test + dokumentasi.

### 1.2 System prompt (prompt yang dikirim ke Gemini)

Ini bagian yang paling berpengaruh dan paling sering diabaikan. System
prompt dikirim lewat field **`systemInstruction`** — *terpisah* dari
`contents`, bukan disisipkan sebagai pesan user. Alasannya dicatat di §5.

```text
Kamu adalah asisten kampus yang ramah dan membantu.
Jawab semua pertanyaan dalam Bahasa Indonesia.
Berikan jawaban yang singkat, maksimal 2-3 kalimat.
Jika tidak tahu jawabannya, katakan "Maaf, saya tidak tahu".
Jangan pernah meminta atau menampilkan data pribadi (NIK, alamat,
nomor telepon, password, atau token).
```

| Baris | Tujuan | Kenapa penting |
|---|---|---|
| "asisten kampus yang ramah" | Persona | Menahan model agar tidak menjawab generik ala customer-service global |
| "Bahasa Indonesia" | Bahasa keluaran | Tanpa ini model sering balas campur Inggris |
| "maksimal 2-3 kalimat" | Panjang | Chat di layar HP; jawaban 10 paragraf merusak UX + boros token |
| "kalau tidak tahu, bilang tidak tahu" | Anti-halusinasi | **Ini mitigasi halusinasi di sisi runtime**, bukan hanya di sisi pengembangan |
| "jangan minta/tampilkan data pribadi" | Lapis privasi ke-2 | Lapis ke-1 ada di kode (hanya kirim teks ketikan user) |

`temperature: 0.7` dipilih: cukup variatif untuk percakapan, cukup
terkendali untuk问答 faktual kampus. Nilai ini **dieksplisitkan** di
call-site, tidak mengandalkan default API.

---

## 2. Output AI (seperti apa usulan pertama)

Usulan awal AI assistant menghasilkan struktur file yang **benar**:

```
lib/ai/ai_service.dart, models/ai_request.dart, models/ai_response.dart,
providers/ai_providers.dart
lib/features/chat/models/chat_message.dart, providers/chat_providers.dart,
widgets/message_bubble.dart, pages/chat_page.dart
```

Yang benar sejak awal: pemisahan layer, arah dependensi, pilihan
secure storage (bukan hardcode), pemakaian `AsyncValue.when`, dan
penempatan chat sebagai tab ketiga.

Yang **salah**: 17 cacat, dirinci di §3. Sebagian besar justru **tidak**
terdeteksi alat apa pun.

---

## 3. Verifikasi — 17 Cacat, Dikelompokkan Menurut Cara Membuktikannya

Pembagian di bawah sengaja dibuat, karena kedua kelompok membutuhkan
metode verifikasi yang berbeda dan **kelompok B jauh lebih berbahaya**.

> **Catatan kejujuran (penting untuk dibaca).** Folder `10-week-10-…`
> belum di-track git (`git status` → `?? 10-week-10-ai-feature-integration/`),
> dan file hasil `generate` saya timpa saat refactor. Jadi **output mentah
> pra-refactor tidak bisa di-diff ulang** oleh pembaca. Konsekuensinya:
> - Temuan **kelompok A** masih **bisa direproduksi sekarang** — analyzer
>   atau test hari ini menolaknya. Daftarnya di §3.1.
> - Temuan **kelompok B** adalah **catatan sezaman** (dilihat langsung
>   selama sesi, lalu diperbaiki), bukan bukti yang bisa dijalankan ulang.
>   Saya tidak menyebutnya "dibuktikan mesin".
>
> Pelajaran prosesnya sendiri layak dicatat: **commit sebelum refactor.**
> Tanpa itu, bukti "AI salah" ikut hilang bersama kode salahnya.

### 3.1 Kelompok A — dibuktikan mesin, masih bisa direproduksi

| # | Cacat pada output AI | Bukti yang bisa dijalankan ulang |
|---|---|---|
| A1 | `ChatMessage` memakai `timestamp = timestamp ?? DateTime.now()` di initializer list → konstruktor **mustahil** `const` | `error - invalid_constant` saat mencoba invokasi `const ChatMessage(...)` |
| A2 | Rencana perbaikan saya sendiri ("jadikan required → bisa const") ternyata **salah**: `DateTime` tidak punya const constructor | `error - const_with_non_const` pada `const DateTime(2026, 11, 29, …)` |
| A3 | `retryLastMessage` mengecek `lastUserIndex == null` padahal `List.lastIndexWhere` mengembalikan `int` | `warning - unnecessary_null_comparison` |
| A4 | Mock `FlutterSecureStorage` ditulis tangan dengan parameter posisi, padahal API-nya bernama | `error - invalid_override` ×4 (`write`/`read`/`delete`/`containsKey`) |

A2 menarik karena yang salah bukan AI melainkan **rencana saya** — dan
analyzer tetap satu-satunya pihak yang benar (§8.2).

A4 adalah alasan `mockito` + `build_runner` dibuang dari `pubspec.yaml`
(`build_runner` juga gagal jalan di lingkungan ini). Gantinya:

- `ApiKeyStore` (kontrak in-memory) → tidak menyentuh plugin native.
- `MockClient` bawaan `package:http` → tidak menyentuh jaringan.

Hasilnya test **lebih cepat**, **tanpa codegen**, **tanpa dependensi
tambahan**, dan 23 test AI tetap hijau. Ini perbaikan yang muncul
*karena* AI salah, bukan meskipun AI salah.

### 3.2 Kelompok B — analyzer hijau, tetap salah (hasil pembacaan)

| # | Cacat | Kenapa salah | Dampak bila dibiarkan |
|---|---|---|---|
| B1 | System prompt disisipkan sebagai **pesan user pertama** di `contents` | Gemini punya field `systemInstruction` khusus | Riwayat memanjang tiap putaran; model mengiranya percakapan nyata |
| B2 | Nama model usulan AI sudah tidak dilayani | Model tua; request 404/400 di produksi | **Request gagal di produksi**, analyzer tetap hijau. Lihat §3.3 — "perbaikan" saya ikut salah |
| B3 | `try/catch` bersarang menelan error API yang sudah diparse | Pesan spesifik API hilang, tertutup pesan generik | Pengguna & developer sama-sama kehilangan diagnosis |
| B4 | Hanya `finishReason == 'SAFETY'` yang diblokir | Ada `PROHIBITED_CONTENT`, `BLOCKLIST`, dan `promptFeedback.blockReason` | Konten terblokir tampil sebagai "respons kosong" yang menyesatkan |
| B5 | Tidak ada `.timeout()` pada request HTTP | Future bisa menggantung selamanya | Spinner loading abadi di bubble |
| B6 | `hasApiKeyProvider` tanpa `retry: (retryCount, error) => null` | Melanggar kontrak portofolio + memicu retry beruntun | Gagal baca storage jadi spinner panjang |
| B7 | `http.Client` tidak pernah di-`close()` | Bocor resource | Client tertinggal saat provider dispose |
| B8 | Rute `/chat` ditempatkan **di luar** `ShellRoute` | Bukan tab sejajar | `NavigationBar` hilang saat masuk chat; indeks tab kacau |
| B9 | Path `'/settings'` ditulis manual di `chat_page.dart` | Ada `AppRoutes.settings` sebagai satu sumber kebenaran | Rute pecah bila path berubah |
| B10 | `ColorScheme.surfaceVariant` | Deprecated Material 3 | Nanti hilang; seharusnya `surfaceContainerHigh` |
| B11 | `ChatInput` stateless tanpa controller | Teks tidak pernah dibersihkan; tombol kirim tak bisa di-disable per keadaan | UX rusak + pesan bisa terkirim ganda |
| B12 | `addErrorMessage('… ${e.toString()}')` | **Membocorkan detail exception internal ke layar pengguna** | Kebocoran informasi + pesan tak dimengerti user |
| B13 | Unsur null-aware & kurung siku `<` di doc comment | Memicu info `use_null_aware_elements` dan parse doc | Analyzer kotor |

**B2 dan B12 adalah yang paling berbahaya**, dan keduanya tidak akan
pernah ditangkap `flutter analyze`. B2 karena benar secara sintaks tapi
salah secara fakta dunia nyata; B12 karena compiler tidak peduli bahwa
`e.toString()` berisi informasi yang tidak boleh dilihat pengguna.

Kesimpulan yang saya ambil dari kelompok B: **"analyze bersih" ≠ "benar"**.
Untuk fitur AI, yang harus diuji adalah *perilaku terhadap layanan nyata*,
dan itu tidak bisa dilakukan oleh static analysis.

### 3.3 Kasus paling berharga: "perbaikan" saya juga halusinasi

Ini bukan temuan AI, melainkan temuan **terhadap diri saya sendiri**, dan
tepat menjadi inti minggu ini.

Rantai kejadiannya:

| Langkah | Nama model | Sumber pengetahuan | Status |
|---|---|---|---|
| 1. Output AI | model tua usulan AI | training data AI | basi |
| 2. "Perbaikan" saya | `gemini-2.0-flash` | **training data saya** | **juga basi** |
| 3. Verifikasi ke dokumen resmi | `gemini-3.6-flash` | halaman hidup, 6 Des 2026 | benar |

Bukti dari dokumen resmi Google (diakses 6 Desember 2026):

- [`ai.google.dev/gemini-api/docs/deprecations`](https://ai.google.dev/gemini-api/docs/deprecations)
  → tabel *Gemini 2.0 models → Deprecated models*: `gemini-2.0-flash`,
  rilis 5 Feb 2025, **tanggal shutdown 1 Juni 2026**, pengganti yang
  direkomendasikan **`gemini-3.6-flash`**.
- [`ai.google.dev/gemini-api/docs/models`](https://ai.google.dev/gemini-api/docs/models)
  → bagian *Previous models*: "**Gemini 2.0 Flash (Shut down)**".
  Bagian *Gemini 3*: `gemini-3.6-flash` berbadge **Stable**, dan Google
  memakainya sebagai contoh model stabil ("Most production apps should
  use a specific stable model. For example: `gemini-3.6-flash`.").

Hari ini 6 Desember 2026 — shutdown-nya sudah lewat **lima bulan**.
Artinya versi `gemini-2.0-flash` yang saya tulis sebagai "perbaikan" akan
langsung gagal di perangkat mana pun, dan **tidak ada satu pun alat**
dalam pipeline saya yang memperingatkan: analyzer hijau, 94 test hijau,
`dart format` bersih.

**Kenapa ini penting untuk dicatat:** semua test AI Week 10 memakai
`MockClient` — response-nya saya karang sendiri. Mock yang baik akan
selalu menerima model apa pun yang dikirim, karena mock tidak mengenal
katalog model Google. Test yang lulus 100% pun tetap bisa salah total di
produksi.

**Tindakan pencegahan yang diambil** (bukan hanya niat, ada kodenya):

1. `kDefaultAiModel` = `gemini-3.6-flash`, dengan komentar yang menyebut
   **URL sumber + tanggal verifikasi** supaya bisa diperiksa ulang.
2. `kShutdownAiModels` — daftar hitam model yang sudah shutdown.
3. Tiga test regresi baru di `test/ai/ai_service_test.dart`:
   - model default tidak boleh ada di daftar hitam,
   - model default harus string yang diverifikasi (agar perubahan
     berikutnya **disengaja**, bukan diam-diam),
   - override model menghormati string pemanggil.
4. Aturan kerja yang saya catat untuk minggu berikutnya: **klaim tentang
   dunia nyata (versi API, harga, kuota, tanggal shutdown) tidak boleh
   diambil dari training data** — harus dari dokumen hidup, dan tanggal
   aksesnya ditulis di komentar.

Kejujuran tambahan: karena tidak ada API key nyata pada sesi ini,
`gemini-3.6-flash` **belum** diuji dengan permintaan sungguhan. Yang
terbukti adalah *string-nya valid menurut dokumen resmi per 6 Des 2026*,
bukan *endpoint-nya merespons*. Batas itu dicatat di §11.

---

## 4. Debug: Test Merah → Hijau

### 4.1 Bukti fallback dibutuhkan

Test yang gagal duluan (sebelum fallback dibuat):

```
ChatNotifier.sendMessage gagal → loading dihapus, pesan error tampil
  Bad state: Tried to use a notifier in an uninitialized state.
```

Penyebab: notifier di-instan langsung (`ChatNotifier()`) sehingga `ref`
belum terpasang. Perbaikan: pakai `ProviderContainer` — ini pelajaran
Riverpod, bukan bug AI.

### 4.2 Screenshot test hang

```
screenshot: pengaturan tema terang [E]
  pumpAndSettle timed out
```

Penyebab nyata: `hasApiKeyProvider` adalah `FutureProvider` yang
memanggil `FlutterSecureStorage`. Di environment test, platform channel
**tidak pernah membalas** → future menggantung selamanya →
`pumpAndSettle` timeout.

Perbaikan: override provider di `buildScreenshotApp`:

```dart
hasApiKeyProvider.overrideWith((ref) async => hasApiKey),
```

**Pelajaran**: plugin native tidak bisa dibiarkan tersentuh di widget
test. Ini juga alasan kuat kenapa `ApiKeyStore` perlu berupa abstraksi.

### 4.3 Status akhir

```bash
flutter analyze
# No issues found!

dart format --output=none --set-exit-if-changed .
# Formatted 47 files (0 changed)

flutter test
# 00:11 +94: All tests passed!
```

Rincian 94: **30 test lama** (18 unit + 12 screenshot) + **64 test baru**
(29 `ai_service_test` + 24 `chat_test` + 7 `chat_page_test` +
4 screenshot AI).

---

## 5. Error Handling

Semua kegagalan dipetakan ke **satu tipe**, `AiException`, yang pesannya
sudah ramah pengguna dan **tidak pernah** memuat API key, stack trace,
atau body mentah.

| Kondisi | Pesan ke pengguna | Test |
|---|---|---|
| API key belum diatur | "API key belum diatur. Buka Pengaturan → AI API Key." | ✅ |
| Prompt kosong | "Pesan tidak boleh kosong." | ✅ |
| HTTP 400 | pesan `error.message` dari API (sudah spesifik) | ✅ |
| HTTP 401 / 403 | "API key tidak valid atau tidak punya akses…" | ✅ |
| HTTP 404 | "Model AI tidak ditemukan…" | ✅ |
| HTTP 429 | "Kuota AI habis atau terlalu banyak permintaan…" | ✅ |
| HTTP 500/502/503/504 | "Layanan AI sedang gangguan. Coba lagi nanti." | ✅ |
| `SocketException` | "Tidak ada koneksi internet…" | ✅ |
| `TimeoutException` (30 dtk) | "Permintaan AI melebihi batas waktu…" | ✅ |
| `http.ClientException` | "Koneksi ke layanan AI gagal…" | ✅ |
| Body bukan JSON | "Respons AI tidak dapat dibaca…" | ✅ |
| `candidates` kosong | "AI tidak mengembalikan jawaban…" | ✅ |
| `finishReason: SAFETY` | "Jawaban diblokir oleh filter keamanan AI…" | ✅ |
| `promptFeedback.blockReason` | "Pertanyaan diblokir oleh filter keamanan AI…" | ✅ |
| Selain itu (tak terduga) | "Maaf, terjadi kesalahan tak terduga…" | ✅ |

> **Catatan proses:** saat tabel ini pertama ditulis, enam baris di atas
> masih bercentang ❌ tanpa test — HTTP 404, HTTP 5xx, `TimeoutException`,
> `http.ClientException`, `promptFeedback.blockReason`, dan
> `finishReason: PROHIBITED_CONTENT`. Alih-alih mengubah klaim menjadi
> "sebagian besar punya test", test-nya yang ditulis. Jadi 15 baris =
> 15 test, dan angka itu hasil audit terhadap dokumen ini sendiri, bukan
> asumsi awal.

Tiga hal yang sering terlewat dan sengaja ditangani:

1. **Timeout eksplisit 30 detik.** Tanpa `.timeout()`, request yang
   menggantung membuat bubble loading berputar selamanya.
2. **`finishReason: SAFETY` dicek SEBELUM `isValid`.** Kalau tidak,
   response yang diblokir terlihat seperti "respons kosong" dan pengguna
   mendapat pesan yang menyesatkan.
3. **Error tak terduga tidak diteruskan apa adanya.** `catch (_)` dengan
   pesan generik — detail internal (mis. `StateError: boom`) tidak sampai
   ke layar. Ada test yang secara aktif memastikan `'boom'` **tidak** muncul.

---

## 6. Fallback

Requirement Minggu 10 menyebut *error handling* **dan** *fallback*.
Error handling saja tidak cukup: pengguna harus punya jalan keluar.

Fallback yang diimplementasikan:

1. **Tombol "Coba lagi" pada bubble error.**
   `MessageBubble.onRetry` → `ChatNotifier.retryLastMessage()`.
   Yang membedakan dari mengirim ulang manual:
   - bubble error dibuang,
   - bubble user **tidak diduplikasi**,
   - prompt diambil dari pesan user terakhir.
   Ada test khusus untuk ini:
   ```
   retryLastMessage: ulang tanpa duplikasi bubble user
   retryLastMessage pulih saat AI sudah normal
   ```
   Test kedua memakai `_ToggleAiService` yang bisa berubah gagal/sukses
   di tengah test — membuktikan sesi **benar-benar pulih**, bukan hanya
   menampilkan error lagi.

2. **UI tidak pernah menawarkan fitur yang pasti gagal.**
   Input chat disembunyikan (`if (hasApiKey.value == true)`) selama API
   key belum ada, digantikan tombol "Buka Pengaturan". Ini fallback di
   lapis sebelum error terjadi.

3. **Placeholder loading dibersihkan saat gagal.**
   `_removeLoadingMessage()` mencegah bubble spinner yatim yang tak
   pernah selesai.

**Yang sengaja TIDAK dibuat**: fallback ke jawaban lokal/offline. Chat
dengan AI tanpa jaringan memang mustahil; jawaban "palsu" dari data
statis lebih buruk daripada mengakui gagal. Yang dijamin hanyalah:
**kegagalan selalu terucapkan dengan jelas dan bisa dipulihkan.**

---

## 7. Perlindungan Privasi

| # | Kontrol | Implementasi | Bukti (dijalankan sesi ini) |
|---|---|---|---|
| 1 | API key tidak pernah di kode sumber | key hanya dibaca dari secure storage lewat `ApiKeyStore` | `Select-String "AIza[0-9A-Za-z_-]{10,}\|apiKey\s*=\s*'\|api_key\s*=\s*'"` atas `lib/` + `test/` → **0 hit** |
| 2 | Key tidak pernah dikirim di body JSON | key di query param `?key=`, body hanya prompt + config | test `mengirim systemInstruction…`: `expect(capturedBody, isNot(contains('test-key')))` |
| 3 | Key tidak ditampilkan balik di UI | `obscureText: !_showPassword`; hint berganti `'API Key sudah tersimpan'` bila sudah tersimpan; `_apiKeyController.clear()` sesudah simpan; **tidak ada** pemanggilan read key di presentation | `settings_page.dart:192-197`, `grep "read("` di `settings/presentation` → tidak ada yang membaca nilai key |
| 4 | Hanya teks ketikan user yang dikirim | tidak ada pembacaan catatan/NIK/alamat otomatis | `AiService.ask` hanya menerima `String prompt`; tidak mengimpor repo notes/prefs |
| 5 | System prompt melarang model meminta data pribadi | baris terakhir `_kSystemPrompt` | §1.2 |
| 6 | Error tidak membocorkan detail internal | `catch (_)` → pesan generik | test "error tak terduga tidak membocorkan detail internal" (memastikan `'boom'` **tidak** muncul) |
| 7 | Key bisa dihapus kapan saja | tombol "Hapus" → `deleteApiKey()` | test `deleteApiKey menghapus key` |
| 8 | Key tidak ikut ter-log | tidak ada `print`/logger di lapisan AI | `Select-String "\bprint\(\|debugPrint\|logger\|log\("` atas `lib/ai/` → **0 hit** |

Catatan jujur yang perlu diingat: **kontrol #4 ada di sisi klien, jadi
tidak mutlak.** Pengguna tetap bisa *mengetik sendiri* NIK-nya ke kotak
chat, dan tidak ada filter yang bisa mencegahnya. Itu sebabnya kontrol
#5 (system prompt) ada sebagai lapis kedua — tapi itupun hanya himbauan
ke model, bukan jaminan. Untuk data yang benar-benar sensitif,
satu-satunya jaminan adalah **tidak mengirimnya**. Karena itu kalimat ini
**ditampilkan ke pengguna** di kartu API Key halaman Pengaturan
(`settings_page.dart`, warna `colorScheme.error`), bukan hanya disimpan
di dokumentasi.

---

## 8. Keputusan Arsitektur (dan satu rencana saya yang salah)

### 8.1 `lib/ai/` — modul inti bersama, bukan layer yang melanggar

`features/chat/presentation` mengimpor `lib/ai/`. Sekilas tampak
melanggar dependency rule. Keputusannya: **`lib/ai/` berkedudukan sama
dengan `lib/core/`** — infrastruktur bersama yang memang dipakai
lintas-fitur (chat sekarang, OCR/vision nanti).

Alasan tidak memaksanya masuk `features/chat/data/`:
- OCR tidak akan pernah jadi bagian fitur chat; menaruhnya di
  `features/chat/data/` justru menciptakan dependensi balik yang aneh.
- `lib/core/` sudah menampung hal lintas-fitur (`format.dart`,
  `routes.dart`, `failures.dart`).

Verifikasi grep **di seluruh `lib/`** (perintah & hasil lengkap terdokumentasi
di [`grep_verification.md`](grep_verification.md)):

```
pola infrastruktur mentah (Dio\(|openDatabase|getDatabasesPath|
  FlutterSecureStorage|SharedPreferences\.getInstance|jsonDecode|http\.(post|get))
  → 16 benturan: 6 di lib/ai/*, 10 di lib/features/*/data/*
  → 0 di */presentation/*, 0 di */domain/*

import 'package: di */domain/* → 2, KEDUANYA core/failures.dart milik project
  sendiri (bukan framework). Jadi: domain steril dari framework ✅,
  tetapi TIDAK nol-package — pernyataan ini perlu diucapkan persisnya.
```

Angka 16 menggantikan 12 yang saya tulis pada draf awal log ini: output
perintah pertama ter-truncate dan saya membacanya sebagai 12. Setelah
perintah dijalankan ulang tanpa batas baris, yang benar adalah 16.

### 8.2 Rencana saya yang **salah** dan dibuktikan salah

Rencana awal (sebelum eksekusi) menyatakan:

> "Fix `ChatMessage` → `const` constructor (timestamp required)"

**Ini salah.** Setelah dikerjakan, analyzer membuktikan:

```
error - The constructor being called isn't a const constructor.
        test\features\chat\chat_test.dart:18:13 - const_with_non_const
```

`DateTime` di Dart **tidak punya const constructor**. Artinya
`ChatMessage` yang menyimpan `DateTime` **tidak akan pernah** bisa
di-invokasi sebagai const, sekalipun konstruktornya ditandai `const` dan
`timestamp` dijadikan required.

Yang benar-benar diperbaiki (masih bermanfaat, tapi bukan yang saya
klaimkan):
- ✅ Konstruktor **boleh** ditandai `const` (sebelumnya *mustahil* karena
  `DateTime.now()` di initializer list → `invalid_constant`).
- ✅ Pemanggil kini **mengendalikan** waktu (bukan tersembunyi di model).
- ❌ **Tidak** ada const-invocation, dan tidak akan pernah ada.

Dokumentasi ini tidak mengubah klaim tersebut menjadi "berhasil".
Kalau suatu saat const-invocation benar-benar dibutuhkan, satu-satunya
jalan adalah menyimpan epoch millis sebagai `int` — trade-off
keterbacaan yang saat ini tidak sepadan.

---

## 9. AI Review (temuan diterima / ditolak)

> **Disclosure**, mengikuti pola Minggu 9: tidak semua baris di bawah
> adalah "temuan AI". #1–#5 adalah pendekatan yang **muncul dari kode
> hasil `generate`** (AI mengusulkan, saya menilai); #6–#8 adalah **hasil
> audit manusia** saya dan tidak datang dari AI. Mencampur keduanya tanpa
> label akan membuat klaim "AI review" terlihat lebih kuat daripada
> kenyataannya.

| # | Temuan AI | Level | Keputusan | Alasan |
|---|---|---|---|---|
| 1 | Sebaiknya pakai `mockito` + `build_runner` untuk memock `FlutterSecureStorage` | Saran | **❌ TOLAK** | `build_runner` gagal di lingkungan ini, dan mock tulisan tangan salah signature (4× `invalid_override`). Abstraksi `ApiKeyStore` + `MockClient` memberi test yang sama kuatnya tanpa dependensi baru. Menambah dependensi hanya karena "itu standar" adalah alasan buruk. |
| 2 | Simpan API key di `SharedPreferences` agar konsisten dengan `darkMode` | Saran | **❌ TOLAK** | `SharedPreferences` tidak terenkripsi. Key adalah kredensial → wajib Keystore/Keychain. Konsistensi dengan preferensi tema tidak boleh mengorbankan keamanan. |
| 3 | Sisipkan system prompt sebagai pesan user pertama di `contents` | Blocker | **❌ TOLAK** | Gemini punya field `systemInstruction` khusus. Menyisipkannya ke `contents` membuat riwayat bertambah panjang tiap putaran dan model bisa mengiranya sebagai percakapan nyata. Diubah ke `systemInstruction`. |
| 4 | `contains()`/validasi sudah cukup, tidak perlu cek `finishReason` | Saran | **❌ TOLAK** | Response yang diblokir safety punya `candidates` kosong/`finishReason: SAFETY`. Tanpa cek ini, pengguna dapat pesan "respons kosong" yang menyesatkan. Ditambahkan + diuji. |
| 5 | Tab chat sebaiknya di luar `ShellRoute` (route sendiri) | Saran | **❌ TOLAK** | Chat adalah tab sejajar Catatan & Pengaturan; di luar shell berarti `NavigationBar` hilang dan indeks tab kacau. Ditempatkan di dalam `ShellRoute`, `_currentIndex` diperbarui (0/1/2). |
| 6 | Bubble error sebaiknya menghapus diri saat retry | Blocker | **✅ TERIMA** | Kalau tidak, percakapan menumpuk error duplikat tiap kali gagal. Diimplementasikan di `retryLastMessage()`. |
| 7 | `conversationHistory` perlu dibatasi (maks 10 pesan) | Saran | **✅ TERIMA** | Riwayat tak terbatas = biaya token tak terukur + risiko konteks melampaui batas model. Dibatasi `_kMaxHistory = 10`, ada test. |
| 8 | Pisahkan `ChatInput` jadi `ConsumerStatefulWidget` dengan controller sendiri | Saran | **✅ TERIMA** | Versi awal `ConsumerStateless` tanpa controller: teks tidak pernah dibersihkan setelah kirim, dan tombol kirim tak bisa di-disable per-keadaan. |

**Sebaran**: 5 ditolak (4 di antaranya berlevel Blocker/Saran yang
*terdengar* masuk akal), 3 diterima. Yang paling berisiko diterima
tanpa pikir panjang adalah **#2** (konsistensi > keamanan) dan
**#3** (API lama yang masih banyak di tutorial internet).

---

## 10. Ringkasan Hasil Akhir

| Kriteria | Status | Bukti |
|---|---|---|
| Satu fitur AI terintegrasi (chat) | ✅ | Tab "Chat AI", `ChatPage` + `ChatNotifier` + `AiService` |
| Prompt design (system + user) | ✅ | §1.2, dikirim via `systemInstruction` |
| Error handling | ✅ | §5, 15 kondisi, semua punya test |
| Fallback | ✅ | §6, retry tanpa duplikasi + pulih saat normal |
| Perlindungan privasi | ✅ | §7, 8 kontrol + batasannya dinyatakan jujur |
| API key tidak hardcode | ✅ | `flutter_secure_storage`, test memastikan key tak masuk body |
| Halusinasi AI terbukti | ✅ | §3, 17 cacat (4 reproducible + 13 hasil pembacaan) + §3.3 (**perbaikan saya sendiri juga halusinasi**) + §8.2 |
| Riverpod Notifier/AsyncNotifier | ✅ | `Notifier`, `FutureProvider`; nol `StateNotifier` |
| `retry: (retryCount, error) => null` | ✅ | `hasApiKeyProvider` |
| `AsyncValue.when` 3 state | ✅ | `chat_page.dart`, `settings_page.dart` |
| `colorSchemeSeed: Colors.indigo` + M3 | ✅ | `main.dart` (tak diubah) |
| GoRouter | ✅ | `ShellRoute` + `AppRoutes.chat` |
| Clean Architecture dijaga | ✅ | §8.1 grep, 0 benturan di presentation/domain |
| `flutter analyze` bersih | ✅ | `No issues found!` |
| `dart format` kanonik | ✅ | `47 files (0 changed)` |
| `flutter test` hijau | ✅ | `+94: All tests passed!` |
| Test tanpa jaringan/native | ✅ | `MockClient` + `ApiKeyStore` in-memory |
| Terima/tolak beralasan | ✅ | §9 (3 diterima, 5 ditolak) |

---

## 11. Batasan — apa yang TIDAK dibuktikan sesi ini

Bagian ini ada karena daftar ✅ di §10 mudah sekali dibaca sebagai
"semuanya sudah benar". Belum semuanya.

| # | Klaim yang **tidak** bisa saya buat | Alasan | Cara menutupnya |
|---|---|---|---|
| 1 | Fitur chat **berfungsi melawan Gemini sungguhan** | Tidak ada API key nyata pada sesi ini. Semua test memakai `MockClient` yang response-nya saya karang sendiri | Masukkan API key asli di Pengaturan → kirim 1 pesan nyata → lihat jawaban asli datang (uji manual) |
| 2 | `gemini-3.6-flash` **merespons** di endpoint | Yang terverifikasi adalah *string-nya valid menurut dokumen resmi per 6 Des 2026*, bukan bahwa endpoint hidup untuk key saya | Satu permintaan nyata; periksa status 404/400 |
| 3 | Bentuk request **diterima API apa adanya** | MockClient tidak memvalidasi skema; salah nama field (`systemInstruction`, `maxOutputTokens`) lolos test tapi ditolak API 400 | Uji manual + baca error `400 INVALID_ARGUMENT` yang spesifik |
| 4 | UI **terlihat baik** di perangkat | Screenshot dihasilkan oleh widget test pada canvas headless, bukan tangkapan layar emulator/device. Model saya juga tidak punya visi, jadi saya **tidak melihat** gambar itu — hanya membuktikan ia ter-render (ukuran file wajar, test hijau) | `flutter run` di emulator/device, cek overflow & kontras |
| 5 | System prompt **benar-benar** menahan halusinasi model | §1.2 baru teruji sebagai *teks yang dikirim*, bukan sebagai *perilaku yang dihasilkan* | Uji beberapa pertanyaan di luar pengetahuan kampus; lihat apakah ia menjawab "Maaf, saya tidak tahu" |
| 6 | Answer streaming | Belum diimplementasikan — `ask()` menunggu respons penuh (timeout 30 dtk) | Live API / streaming `streamGenerateContent` |
| 7 | OCR (`recognizeText`) | Kodenya ada + serialisasi `inlineData` diuji, tapi **tidak ada UI** untuk memilih gambar dan tidak ada satu pun test yang memanggilnya dari layer atas | Tombol lampirkan gambar di `ChatInput` + widget test |

**Yang justru penting dari tabel ini:** bug model basi (§3.3) lolos dari
94 test yang semuanya hijau. Bila sesi ini diakhiri dengan "test hijau
berarti fitur AI selesai", bug itu tidak akan pernah ketemu — ia baru
ketemu saat dokumen hidup dibuka. Jadi baris #1–#3 di atas bukan
pekerjaan yang tertunda, melainkan **satu-satunya cara membuktikan fitur
AI benar-benar hidup**.
