// Provider token FCM — jembatan antara listener push_service dan UI Debug.
//
// Alur aslinya (main.dart):
//   FirebaseMessaging.instance.onRegistered.listen((token) {
//     container.read(fcmTokenProvider.notifier).set(token);   // UI Debug
//     debugPrint('FCM token: ${maskFcmToken(token)}');        // log terpotong
//   })
//
// Kenapa Notifier, bukan StateProvider? Riverpod 3 memindahkan
// StateProvider ke `package:flutter_riverpod/legacy.dart` (tidak lagi
// diekspor dari flutter_riverpod.dart), dan aturan portofolio ini sejak
// minggu 7: hanya Notifier / AsyncNotifier.
//
// Widget TIDAK boleh memanggil FirebaseMessaging langsung — selain membuat
// widget tidak bisa diuji tanpa plugin native, aturan "jangan pernah
// log/tampilkan token penuh" juga mudah terlewat kalau pemanggilan
// tersebar. Satu titik tulis, satu titik baca.
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Notifier token FCM perangkat.
///
/// `null` berarti registrasi belum selesai (atau Firebase belum
/// dikonfigurasi) — UI wajib membedakan keadaan itu dari "token kosong".
///
/// Parameter opsional [_initial] dipakai test untuk menyuntik token palsu
/// tanpa menyentuh Firebase: `FcmTokenNotifier('token-palsu')`.
class FcmTokenNotifier extends Notifier<String?> {
  FcmTokenNotifier([this._initial]);

  final String? _initial;

  @override
  String? build() => _initial;

  /// Panggilan tunggal dari listener `onRegistered`.
  void set(String token) => state = token;
}

/// Token FCM terakhir yang diterima perangkat.
final fcmTokenProvider = NotifierProvider<FcmTokenNotifier, String?>(
  FcmTokenNotifier.new,
);
