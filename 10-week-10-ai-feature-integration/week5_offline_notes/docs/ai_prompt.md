# Prompt AI — Week 10: AI Feature Integration (Chat Google Gemini)

## Konteks

Saya mahasiswa D4 Teknik Informatika (244107020158 - TI-3D) mengerjakan
portofolio Pemrograman Mobile minggu ke-10. Topik: **mengintegrasikan satu
fitur AI ke dalam aplikasi yang sudah ada**. AI dipakai dua kali sekaligus:

1. Sebagai **alat bantu menulis kode** (lanjutan workflow Minggu 9).
2. Sebagai **produk di dalam aplikasi** (chat Gemini) — sehingga prompt-nya
   sendiri harus dirancang, diuji, dan didokumentasikan.

Analisis lengkap atas hasil prompt ada di [`ai-log.md`](ai-log.md).
File ini hanya menyimpan **teks prompt apa adanya**, supaya bisa
direproduksi.

---

## 1. Prompt untuk AI coding assistant (5 slot)

**Peran**
> Kamu senior Flutter developer. Ahli Clean Architecture feature-first,
> Riverpod 3, dan integrasi REST tanpa package tambahan.

**Konteks**
> Project `week5_offline_notes`: catatan offline-first (SQLite sqflite,
> antrean sync dirty-flag, cache posts Dio, preferensi tema
> shared_preferences). Sejak Minggu 7 strukturnya
> `presentation → domain ← data` dengan dependency rule yang dijaga grep.
> Sejak Minggu 9 ada fitur pencarian judul notes. Riverpod 3 dipakai
> penuh: `Notifier`/`AsyncNotifier`, semua async provider membawa
> `retry: (retryCount, error) => null`, UI memakai `AsyncValue.when`
> untuk 3 state.

**Tugas**
> Tambahkan **satu** fitur AI terintegrasi: chat dengan Google Gemini.
> 1. Lapisan AI terpisah di `lib/ai/`: service, DTO request/response,
>    provider Riverpod.
> 2. Fitur `features/chat/`: model pesan, notifier, bubble, halaman.
> 3. API key disimpan di secure storage — tidak boleh ada string key di
>    kode sumber.
> 4. Tangani kegagalan layanan + sediakan fallback untuk pengguna.
> 5. Tulis test yang berjalan tanpa jaringan dan tanpa plugin native.

**Batas**
> - Jangan ubah arsitektur 3 layer; `domain` tetap bebas framework.
> - Riverpod `Notifier`/`AsyncNotifier` saja (`StateNotifier` deprecated).
> - `colorSchemeSeed: Colors.indigo` + `useMaterial3`; GoRouter;
>   `const` constructor di widget.
> - `retry: (retryCount, error) => null` pada async provider.
> - Komentar & teks UI Bahasa Indonesia.
> - Jangan kirim data pribadi ke API.
> - Satu fitur saja, bukan banyak.

**Output yang diharapkan**
> Kode per file, test, dan dokumentasi keputusan. Sebutkan trade-off.

---

## 2. System prompt yang dikirim ke Gemini (produk, bukan alat)

Ini prompt yang **dijalankan aplikasi**, bukan yang saya ketik ke AI
assistant. Tinggal di `features/chat/providers/chat_providers.dart`
sebagai `_kSystemPrompt`, dikirim lewat field `systemInstruction`:

```text
Kamu adalah asisten kampus yang ramah dan membantu.
Jawab semua pertanyaan dalam Bahasa Indonesia.
Berikan jawaban yang singkat, maksimal 2-3 kalimat.
Jika tidak tahu jawabannya, katakan "Maaf, saya tidak tahu".
Jangan pernah meminta atau menampilkan data pribadi (NIK, alamat,
nomor telepon, password, atau token).
```

Rasional tiap baris + alasan memakai `systemInstruction` (bukan
menyisipkannya ke `contents`) dicatat di `ai-log.md` §1.2 dan §3.2 (B1).

Parameter generasi: `temperature: 0.7` — dieksplisitkan di call-site,
tidak mengandalkan default API.

---

## 3. Prompt review (AI Prompt Challenge, diadaptasi)

```
Review kode integrasi Gemini berikut sebagai senior dev.
Konteks: Flutter, Clean Architecture feature-first, Riverpod 3,
API key di secure storage. Fokus: keamanan & privasi, penanganan
error, arsitektur, test. Abaikan style.
Beri temuan + level (blocker/saran) + alasan teknis.
```

Hasil (siapa yang menemukan apa, dan mana yang saya tolak) ada di
[`ai-log.md`](ai-log.md) §9 — termasuk disclosure bahwa tidak semua
temuan berasal dari AI.
