# Manifest screenshot — Week 15

Aturan yang dipakai dokumen ini: **tidak ada klaim "sudah saya lihat dan
benar" tanpa bukti artefak.** Yang dicatat adalah berkas yang benar-benar
ada di `screenshots/`: nama, dimensi piksel, ukuran byte, dan SHA-256.

## Asal-usul tiap kelompok

| Kelompok | Dihasilkan oleh | Sifat |
|----------|-----------------|-------|
| `after-profile`, `before-profile` | `test/performance/profile_chart_test.dart` | Dirender di test (Flutter test renderer), bukan perangkat. |
| `chat_*`, `note_detail`, `notes_*`, `offline_queue`, `search_*`, `settings_*` | `test/screenshot_test.dart` | Dirender di test dengan ukuran viewport 786×1704. |
| `device-*` | `adb shell screencap -p` di emulator-5554 (Pixel_7, 1080×2400) | Tangkapan layar perangkat sungguhan. |

Kelompok `device-*` adalah bukti dinamis untuk `docs/evidence/device-after.txt`
dan `device-secure-storage-*.txt`. Kelompok test adalah bukti bahwa widget
benar-benar ter-render pada ukuran yang diklaim — bukan bukti perilaku di
perangkat.

## Berkas

| Berkas | Dimensi | Byte | SHA-256 |
|--------|---------|------|---------|
| after-profile.png | 2400x1400 | 56451 | 335079FF6028EA27155E35651F75DB5BD760DA6E41EF14E9EE88B23E05FC8DB6 |
| before-profile.png | 2400x1400 | 74309 | 83F8C44FAFB49B0F0F6DAD97ED1477497EAE53A2CBCAC440328BF36CD84945E0 |
| chat_conversation.png | 786x1704 | 64329 | 353DFF4C9635D2A6D1472DA925B8144D043E54A945DF0B74AB5F3909F4E53D38 |
| chat_empty.png | 786x1704 | 38930 | 6EA8E132728CBC1FF4740C34BF56FCB3D018918D7800134325263D4B377FC962 |
| chat_no_api_key.png | 786x1704 | 41208 | 617CA9AEE8E79808D48D6370A436B2258ACA33BD49D4D4E7A2BB4A05EAB0ACA2 |
| device-after-ai-error-sanitized.png | 1080x2400 | 74823 | 91F9DDA26A296271A90CC608FB2EEE6D887D4AB37FA4C7EB4694FD3A9EA07AEE |
| device-after-api-key-saved.png | 1080x2400 | 242436 | 0E158271E0788B06310660E2C6150779258B4E26946DE0757AD610B4F211A0C3 |
| device-after-home.png | 1080x2400 | 78541 | DDC3028E9F22190156C7A37C097877A12A74203A3A833534B41C125733C39F40 |
| device-after-note-dialog.png | 1080x2400 | 154123 | 81191F3CA265761C030CD0EA0E7C1D4D9E5B3BA531EDF4C1387A6E650B362108 |
| device-after-note-saved.png | 1080x2400 | 95825 | 865D4F6EB70E0FE0051FC9A16B0335DB8C2474D942E186E6C5E8C87D9DE3E6B1 |
| device-after-settings.png | 1080x2400 | 239482 | 87805EF6B74786E8551DF00AA166F1480BD07B5670C61979BD230F9C5D686AC5 |
| device-probe-encrypted.png | 1080x2400 | 80661 | DF5E310B33FE35AEDFDE82E2454C31350B63B7D3E83656A19768F2DC695DC23D |
| device-probe-legacy.png | 1080x2400 | 86931 | F5DE5CAFCE4B0305DB6DA7B65F501230A9516763D53ADF4D4A51649FE0BBD3A7 |
| device-probe-logging.png | 1080x2400 | 93606 | 32AB39F8C97A84663E48479C92E6821A002728B8924D354C54FB2F0D1EA17C89 |
| note_detail.png | 786x1704 | 30880 | 3011F16899587ECB16DCBDD725550FE2C543E34D92F0CC1A5B7E803C813C4354 |
| notes_empty.png | 786x1704 | 41331 | 60030C107F517F15BE50D0C6E60EE09A43046BFE2433B7C059E9CF1AE00543AC |
| notes_error.png | 786x1704 | 42723 | EAD110547EDB86EE7EE59F53546B32C42C4A02A39B25D2715BA522A029B5EAEE |
| notes_list_dirty.png | 786x1704 | 96901 | AF24AA58F3F830B736626B225DC7D1BCA22CD1AC5A60E7132702EF16765E76B0 |
| notes_list_synced.png | 786x1704 | 92524 | 67BE961EEDA4B81C8EC9FADAD0E25A9E576FC0AD2728F326ED5BD4E66C4AB9E1 |
| notes_loading.png | 786x1704 | 28748 | 55D27F0CB4FE620FAD5D3F76013CAFA8375443B392E6C46ED0378196442B0F50 |
| offline_queue.png | 786x1704 | 98847 | BA5607D1AC7F05F8BF822FCD3747E969F6B6C26972CE6CAA4EE7F0AA9D5FF1DC |
| search_all.png | 786x1704 | 96901 | AF24AA58F3F830B736626B225DC7D1BCA22CD1AC5A60E7132702EF16765E76B0 |
| search_empty.png | 786x1704 | 46248 | 8E3A978955C28E17AABA7F0C276F9A3C4735FFE272FD773F52A84398411E77C0 |
| search_results.png | 786x1704 | 49239 | 1BE0C103C4F8DB1333F5EFC043AA4D633344CFEA81A416429CE7ECAF260E9555 |
| settings_ai_key.png | 786x1704 | 134511 | 39B0D2395D67C29E1EC3678CDE749B62353A9C34B244E75E71F3B737435EDD16 |
| settings_dark.png | 786x1704 | 128659 | 52C5B709B51599C1164C452227A73C16B768F8D7852CA4F2861193889EB8F8B1 |
| settings_light.png | 786x1704 | 129121 | 2D66521BCBA891FD530750E0B2F905CC3038397EF3EBBA854169DD50BCAF435E |

Jumlah berkas: 27 (18 dari test, 9 dari perangkat).

## Catatan yang perlu dinyatakan apa adanya

1. `notes_list_dirty.png` dan `search_all.png` punya SHA-256 **identik**
   (AF24AA58…). Keduanya dirender dari state yang sama oleh test; ini
   bukan duplikasi tak sengaja, melainkan dua nama untuk tampilan yang
   memang identik. Kalau salah satu diubah, hash-nya akan berbeda dan
   tabel ini menunjukkannya.

2. Screenshot perangkat memakai API key **dummy**
   (`DUMMYKEY-RELEASE-0123456789`) dan catatan berisi teks uji
   ("Isi rahasia untuk verifikasi penyimpanan."). Tidak ada kredensial
   asli dan tidak ada data pribadi di gambar mana pun.

3. Tangkapan layar perangkat tidak diambil untuk membuktikan estetika.
   Fungsinya membuktikan tiga hal yang tidak bisa dibuktikan unit test:
   aplikasi rilis berjalan, pesan error AI yang tampil adalah pesan
   aplikasi (bukan pesan Google), dan field API key berubah menjadi
   "sudah tersimpan" setelah disimpan.

4. Cara memeriksa ulang hash:
   `Get-FileHash screenshots/*.png -Algorithm SHA256` (PowerShell) atau
   `sha256sum screenshots/*.png`.
