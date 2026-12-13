// Integration test penyimpanan rahasia (Minggu 15 — SEC-003).
//
// Yang dibuktikan di sini HANYA bisa dibuktikan di perangkat/emulator:
// plugin `flutter_secure_storage` memakai Android Keystore, dan unit test
// (yang berjalan di VM Dart) tidak pernah menyentuh kode native.
//
// Alur:
//   1. Tulis API key DUMMY (bukan kredensial asli) lewat
//      [SecureApiKeyStore] — implementasi produksi, bukan fake.
//   2. Baca kembali — harus sama (bukti jalur baca/tulis hidup).
//   3. Biarkan nilai tersimpan (tidak dihapus) supaya bisa diperiksa dari
//      luar dengan `adb shell run-as ... cat shared_prefs/*.xml`.
//
// Pemeriksaan "tidak ada plaintext di shared_prefs" dilakukan dari shell,
// bukan dari Dart: aplikasi tidak bisa membaca isi direktori shared_prefs
// miliknya sendiri sebagai berkas. Hasilnya dicatat di
// docs/evidence/device-after.txt, bersama kontrol positif (nilai
// SharedPreferences biasa, `flutter.last_opened_at`, memang terbaca
// sebagai teks biasa di berkas yang sama).
//
// Jalankan (emulator/perangkat harus aktif):
//   flutter test integration_test/security_storage_test.dart -d emulator-5554
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:week5_offline_notes/ai/storage/api_key_store.dart';

/// Nilai dummy. Sengaja mudah dicari dengan `grep` di berkas perangkat.
const String kDummyKey = 'DUMMYKEY-BUKAN-RAHASIA-0123456789';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('secure storage: tulis lalu baca kembali API key', (
    tester,
  ) async {
    final store = SecureApiKeyStore();

    await store.delete();
    expect(await store.read(), isNull, reason: 'awal harus kosong');

    await store.write(kDummyKey);
    expect(await store.read(), kDummyKey);

    // Tidak dihapus: berkas perangkat diperiksa dari shell setelah test.
    // Nilainya dummy, jadi tidak ada rahasia yang tertinggal.
  });
}
