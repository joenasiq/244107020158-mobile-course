// Aturan validasi judul catatan — murni Dart, tanpa widget/framework.
//
// Minggu 12 (quality assurance): aturan ini sebelumnya hanya ditulis
// inline di dialog (`if (title.isNotEmpty)`) sehingga:
//   1. tidak bisa diuji sebagai unit test,
//   2. tidak dipakai ulang oleh notifier, sehingga pemanggil non-UI bisa
//      menyimpan judul kosong ke database.
//
// Dengan memindahkannya ke satu fungsi murni, aturan yang sama dipakai
// UI dan notifier, dan bisa diuji tanpa merender apa pun.

/// Apakah [value] layak dijadikan judul catatan.
///
/// Aturan: setelah spasi di awal/akhir dibuang, harus ada teks.
/// Spasi, tab, dan newline saja dianggap kosong.
bool isValidNoteTitle(String value) => value.trim().isNotEmpty;

/// Pesan kesalahan untuk [value], atau `null` bila valid.
///
/// Dipakai dialog agar user mendapat umpan balik, bukan dialog yang
/// menutup diam-diam tanpa menyimpan.
String? noteTitleError(String value) =>
    isValidNoteTitle(value) ? null : 'Judul tidak boleh kosong';
