// Gagal/bahaya domain (murni Dart, tanpa import framework).
//
// Refactoring Challenge #3: seluruh exception mentah dari data layer
// (SQLite, Dio) dikonversi menjadi Failure dengan pesan ramah SEBELUM
// mencapai UI. UI hanya menerima [message] — tidak pernah menyentuh
// exception mentah atau nama kelas internal.
//
// [toString] dioverride agar bila Failure lolos ke UI (mis. lewat
// AsyncError), yang tercetak adalah pesan ramahnya, bukan
// "Instance of 'LocalFailure'".
sealed class Failure {
  const Failure(this.message);

  /// Pesan ramah pengguna (bahasa Indonesia, siap ditampilkan).
  final String message;

  @override
  String toString() => message;
}

/// Kegagalan sumber data lokal (SQLite, SharedPreferences).
class LocalFailure extends Failure {
  const LocalFailure(super.message);
}

/// Kegagalan sumber data jaringan (Dio, API eksternal).
class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}
