// Telemetry aplikasi (Minggu 14 — Deployment & Monitoring).
//
// Kenapa ada abstraksi, bukan langsung memanggil Firebase di widget:
//
// 1. **Bisa diuji tanpa perangkat.** `flutter test` tidak punya Firebase
//    native. Dengan antarmuka [Telemetry], test bisa menyuntikkan sink
//    palsu dan memeriksa event yang benar-benar dikirim — termasuk
//    membuktikan bahwa judul/isi catatan TIDAK ikut terkirim.
// 2. **Aplikasi tetap jalan tanpa konfigurasi Firebase.** Bila
//    `google-services.json` tidak ada (mis. di mesin pengembang atau di
//    CI), `main.dart` memasang [NoopTelemetry]. Catatan offline tidak
//    bergantung pada telemetry, jadi tidak masuk akal kalau aplikasi
//    gagal start hanya karena analitik tidak siap.
// 3. **Batas data sensitif ditegakkan di satu tempat.** Parameter yang
//    boleh dikirim didefinisikan sebagai konstanta di bawah, sehingga
//    penambahan field baru harus melewati berkas ini.
//
// Yang TIDAK boleh dikirim ke Analytics/Crashlytics (codelab minggu 14):
// isi formulir, judul/isi catatan, email, token, ID pengguna, URL privat.
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Nama event Analytics yang dipakai aplikasi.
///
/// Sengaja hanya SATU (sesuai tugas codelab) dan sengaja dipilih dari
/// aksi yang sudah pasti terjadi di alur utama: menyimpan catatan.
const String kEventNoteSaved = 'note_saved';

/// Nama parameter yang boleh dikirim bersama [kEventNoteSaved].
///
/// Nilainya hanya nama layar — bukan judul, bukan isi, bukan jumlah
/// karakter catatan. Nama layar tidak mengidentifikasi pengguna.
const String kParamScreenName = 'screen_name';

/// Nilai [kParamScreenName] untuk halaman daftar catatan.
const String kScreenNotes = 'notes';

/// Kontrak telemetry.
///
/// Semua implementasi WAJIB menelan kegagalannya sendiri: telemetry tidak
/// boleh menjatuhkan aplikasi atau menggagalkan penyimpanan catatan.
abstract interface class Telemetry {
  /// Catat satu event. [parameters] hanya boleh berisi nilai non-sensitif.
  Future<void> logEvent(String name, [Map<String, Object>? parameters]);

  /// Catat error. [fatal] menandai error yang menghentikan alur pengguna.
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
    String? reason,
  });
}

/// Implementasi yang tidak melakukan apa pun.
///
/// Dipakai saat Firebase tidak tersedia dan sebagai default provider,
/// sehingga test tidak pernah menyentuh platform channel Firebase.
class NoopTelemetry implements Telemetry {
  const NoopTelemetry();

  @override
  Future<void> logEvent(String name, [Map<String, Object>? parameters]) async {
    // Sengaja kosong: tidak ada jaringan, tidak ada data yang keluar.
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
    String? reason,
  }) async {
    // Sengaja kosong.
  }
}

/// Implementasi Firebase (Crashlytics + Analytics).
///
/// Setiap panggilan dibungkus `try/catch`: bila SDK belum siap atau
/// platform tidak mendukung, kegagalan diabaikan. Telemetry adalah fitur
/// tambahan, bukan syarat aplikasi bisa dipakai.
class FirebaseTelemetry implements Telemetry {
  const FirebaseTelemetry();

  @override
  Future<void> logEvent(String name, [Map<String, Object>? parameters]) async {
    try {
      await FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: parameters,
      );
    } catch (_) {
      // Tidak ada yang bisa dilakukan dengan aman di sini: melaporkan
      // kegagalan telemetry ke telemetry akan berputar tanpa ujung.
    }
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
    String? reason,
  }) async {
    try {
      await FirebaseCrashlytics.instance.recordError(
        error,
        stack,
        fatal: fatal,
        reason: reason,
      );
    } catch (_) {
      // Sama seperti di atas: kegagalan pelaporan tidak boleh fatal.
    }
  }
}

/// Provider telemetry.
///
/// Default [NoopTelemetry] supaya test dan lingkungan tanpa Firebase aman.
/// `main.dart` mengganti nilai ini dengan [FirebaseTelemetry] hanya setelah
/// `Firebase.initializeApp()` berhasil.
final telemetryProvider = Provider<Telemetry>((ref) => const NoopTelemetry());
