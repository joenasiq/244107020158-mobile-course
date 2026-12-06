// Keputusan saat pengguna menekan banner local notification.
//
// Lahir dari audit minggu 8 atas minggu 6. Versi ter-commit (HEAD) menaruh
// seluruh logika di closure plugin:
//
//   push_service.dart:53   pendingDeepLink = response.payload;   // SATU-SATUNYA aksi
//   push_service.dart:131  if (pendingDeepLink != null) ...       // SATU-SATUNYA pembaca,
//                                                                  di dalam handleTerminated()
//   main.dart:66           await handleTerminated(...)            // dipanggil SEKALI,
//                                                                  saat startup
//
// Artinya: klik banner saat aplikasi TERBUKA (state foreground) tidak pernah
// menavigasi apa pun pada sesi itu — payload terdampar di variabel global dan
// baru dimakan pada peluncuran BERIKUTNYA, sehingga user justru "diteleport"
// ke pengumuman basi saat membuka aplikasi biasa. Bug-nya silent, persis
// kategori yang dicari codelab: tabel 3 app state terlihat terisi, tapi satu
// jalur tidak bekerja.
//
// Perbaikan: keputusan ini dikeluarkan dari closure ke fungsi murni, jadi
// (a) bisa di-unit-test tanpa plugin/emulator, dan (b) hanya ada satu tempat
// yang memutuskan — tidak ada jalur yang lupa menavigasi.
//
// Tanpa import Flutter maupun Firebase (seperti route_parser.dart,
// Refactoring Challenge #2).

/// Hasil keputusan — dipakai test untuk menegaskan cabang yang diambil,
/// bukan hanya efek sampingnya.
enum BannerTapOutcome {
  /// Payload null/kosong: tidak ada yang bisa dinavigasi, jangan crash.
  ignored,

  /// Router sudah terpasang: navigasi terjadi SEKARANG juga (foreground).
  navigatedNow,

  /// Router belum siap (klik datang di celah cold start): dititipkan ke
  /// [pendingDeepLink] untuk dimakan handleTerminated() saat router siap.
  deferred,
}

/// Tentukan aksi untuk klik banner dengan [payload].
///
/// [navigate] null berarti handler navigasi belum dipasang — keadaan yang
/// nyata terjadi pada race cold start: plugin sudah bisa menerima klik
/// sebelum `main()` selesai menyiapkan GoRouter. Dalam keadaan itu tautan
/// dititipkan lewat [defer], BUKAN dibuang.
BannerTapOutcome resolveBannerTap({
  required String? payload,
  required void Function(String route)? navigate,
  required void Function(String route) defer,
}) {
  if (payload == null || payload.isEmpty) return BannerTapOutcome.ignored;

  final go = navigate;
  if (go == null) {
    defer(payload);
    return BannerTapOutcome.deferred;
  }
  go(payload);
  return BannerTapOutcome.navigatedNow;
}
