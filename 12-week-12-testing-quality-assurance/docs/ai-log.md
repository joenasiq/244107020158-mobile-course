# Log Penggunaan AI — Minggu 12

Catatan ini merekam **saran AI**, **keputusan manusia**, **kesalahan AI
yang diperbaiki**, dan **bukti verifikasi**. Tujuannya agar pembaca bisa
menilai mana yang benar-benar dikerjakan dan mana yang ditolak.

Kebijakan codelab Minggu 12: AI boleh menyusun skenario atau menjelaskan
pesan kegagalan, tetapi test harus benar-benar memeriksa perilaku — test
yang selalu lulus meski fitur rusak tidak dihitung. Log ini memenuhi
kebijakan tersebut.

## 1. Prompt yang dipakai

Ringkasan permintaan (bukan verbatim panjang):

1. "Pelajari codelab Week 12 Testing & Quality Assurance dari tautan,
   rangkum materinya, identifikasi seluruh tugas praktikum, dan susun
   rencana pengerjaan."
2. "Kerjakan."

Keputusan yang diambil manusia sebelum eksekusi:

| Pertanyaan | Pilihan manusia |
|---|---|
| Basis project | Salin `11-.../week5_offline_notes` (101 test hijau) |
| Cakupan perbaikan | Perbaiki 3 bug + bukti test merah→hijau |
| Integration test | Jalankan di emulator `Pixel_7` sekarang |
| Test warisan Week 11 | Ikut disalin beserta `docs/metrics/` |

## 2. Saran AI dan statusnya

| # | Saran AI | Status | Bukti |
|---|---|---|---|
| 1 | Ekstrak aturan judul ke fungsi murni `isValidNoteTitle` agar bisa diuji tanpa widget | **Diterima** | `lib/core/note_validation.dart`; 8 test unit |
| 2 | Pakai `ProviderContainer` + fake repository untuk menguji notifier tanpa UI | **Diterima** | 7 test di `notes_notifier_test.dart` |
| 3 | Tambah `Key` stabil pada FAB, field, tombol, dan search bar | **Diterima** | dipakai `notes_page_test.dart` dan `app_test.dart` |
| 4 | Uji jalur gagal (tulis gagal, baca gagal, gagal lalu pulih), bukan hanya sukses | **Diterima** | `_WriteFailRepository`, `_ReadOnlyRepository`, `_FlakyNoteRepository` |
| 5 | Buktikan merah dengan menjalankan test baru pada kode pra-perbaikan | **Diterima** | `docs/evidence/red-before-fix.txt`: 13 lulus / 10 gagal |
| 6 | Kosongkan database di awal integration test agar tidak bergantung sisa run | **Diterima** | `_resetDatabase()` memakai `deleteDatabase` |
| 7 | Ringkas `lcov.info` dengan skrip sendiri agar angka coverage bisa diverifikasi | **Diterima** | `tool/coverage_summary.dart` → `docs/coverage.md` + JSON |
| 8 | Pisahkan "temuan belum terselesaikan" dari "sudah diperbaiki" | **Diterima** | README bagian temuan terbuka (5 item) |
| 9 | Perbaiki bug pencarian basi dengan `ref.watch(notesProvider)` di kedua cabang | **Diterima** | 2 test notifier + 1 test widget merah→hijau |
| 10 | Klaim `screenshot_test.dart` sebagai bukti UI benar | **Ditolak** | Test itu hanya merender; tidak ada assertion perilaku. Yang dipakai adalah test yang memeriksa teks/aksi |
| 11 | Tambah golden test (perbandingan piksel) untuk halaman | **Ditolak** | Rapuh antar-font/versi Flutter dan tidak menjawab pertanyaan perilaku; bukti visual juga tidak dapat diverifikasi mesin di sini |
| 12 | Mock `sqflite` lewat method channel agar repository impl teruji | **Ditolak** | Fake repository pada kontrak domain lebih sederhana, konsisten dengan arsitektur, dan tidak mengunci detail plugin |
| 13 | Tambah test untuk setiap baris/gutter demi menaikkan coverage | **Ditolak** | Codelab: coverage adalah petunjuk, bukan target. Test tanpa assertion bernilai nol |
| 14 | Pakai `Future.delayed` tetap agar test "stabil" | **Ditolak** | Codelab melarang; dipakai `pumpAndSettle` dan fake dengan delay terkendali |
| 15 | Hapus `screenshot_test.dart` karena bukan bukti visual | **Ditolak** | Tetap berguna sebagai smoke test render 16 layar; perannya dijelaskan di README (bukan klaim visual) |

## 3. Kesalahan AI yang ditemukan dan diperbaiki

Bagian ini biasanya dihilangkan; di sini dicatat agar jujur.

| Kesalahan | Dampak | Perbaikan |
|---|---|---|
| Menulis pemanggilan `_buildApp(...)` dengan kurung tutup berlebih dan satu `pumpWidget` tanpa kurung | `flutter test` gagal kompilasi | Dibaca ulang baris 235–241, diperbaiki sebelum diklaim hijau |
| `_WriteFailRepository` diberi `items:` padahal konstruktornya belum meneruskan parameter `super.items` | Test gagal dimuat (`No named parameter 'items'`) | Tambah `_WriteFailRepository({super.items});` |
| Menebak path detail `/notes/:id` | Test navigasi gagal (`Detail 7` tidak ditemukan) | Membaca `lib/core/routes.dart`: path sebenarnya `/note/:id` |
| `_ReadOnlyRepository({super.items})` tidak pernah diberi argumen | `flutter analyze`: unused element parameter | Parameter dihapus |
| `import db.dart` di integration test tidak dipakai | `flutter analyze`: unused import | Import dihapus |
| Versi pertama test "judul spasi" hanya memakai `Key` | Di kode pra-perbaikan test gagal karena widget tidak ditemukan, bukan karena perilaku | Finder diubah ke tooltip + hint + teks tombol, sehingga merahnya membuktikan bug A |
| Awalnya ingin menjalankan test merah di folder Week 11 langsung | Berisiko mengotori deliverable minggu sebelumnya | Salinan sementara di `%TEMP%`, dihapus setelah log diambil |

## 4. Verifikasi yang bisa diulang pembaca

```powershell
cd 12-week-12-testing-quality-assurance/week5_offline_notes

# 1. Gate kode (tanpa emulator)
flutter analyze
dart format --output=none --set-exit-if-changed .
flutter test

# 2. Coverage
flutter test --coverage
dart run tool/coverage_summary.dart

# 3. Integration test (emulator aktif)
flutter test integration_test/app_test.dart -d emulator-5554
```

Log yang disimpan:

| File | Isi |
|---|---|
| `docs/evidence/red-before-fix.txt` | 10 test gagal pada salinan kode Week 11 (13 lulus) |
| `docs/evidence/gate-final.txt` | analyze bersih, format 0 changed, 124 test lulus |
| `docs/evidence/integration-test.txt` | output `flutter test integration_test/app_test.dart -d emulator-5554` |
| `docs/evidence/legacy-unchanged.txt` | hash SHA-256: hanya 3 file `lib/` berubah, 6 file baru |
| `docs/evidence/test-coverage-run.txt` | output `flutter test --coverage` |
| `docs/coverage.md` + `docs/metrics/coverage.json` | hasil olahan `lcov.info` oleh skrip |
