// Konstanta rute aplikasi (satu sumber kebenaran).
//
// Dipakai bersama oleh GoRouter (router.dart) dan seluruh navigasi
// di presentation — tidak ada string rute hardcoded tersebar di widget.
abstract final class AppRoutes {
  static const home = '/';
  static const settings = '/settings';
  static const noteDetail = '/note/:id';
  static const chat = '/chat';

  /// Bangun path detail catatan spesifik dari [id].
  static String noteById(int id) => '/note/$id';
}
