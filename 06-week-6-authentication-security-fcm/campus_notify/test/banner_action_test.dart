// Test audit minggu 8 atas minggu 6: klik banner foreground harus
// menavigasi SEKARANG JUGA, bukan menabung payload untuk sesi berikutnya.
//
// Bug ter-commit (HEAD, sebelum perbaikan):
//   push_service.dart:53   pendingDeepLink = response.payload;  ← satu-satunya aksi
//   push_service.dart:131  pembaca TUNGGAL, di dalam handleTerminated()
//   main.dart:66           handleTerminated() dipanggil SEKALI, saat startup
// → klik saat aplikasi terbuka tidak menavigasi apa pun pada sesi itu;
//   payload baru dimakan pada peluncuran BERIKUTNYA (user "diteleport"
//   ke pengumuman basi saat membuka aplikasi biasa).
//
// Test ini memanggil handleBannerPayload — fungsi yang SAMA dengan yang
// dipanggil closure plugin, jadi tidak ada jalur uji yang menyimpang dari
// kode produksi. Tidak butuh Firebase, emulator, maupun plugin native.
import 'package:campus_notify/messaging/banner_action.dart';
import 'package:campus_notify/messaging/push_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() => pendingDeepLink = null);
  tearDown(() => pendingDeepLink = null);

  group('resolveBannerTap (fungsi murni, tanpa state global)', () {
    test('router belum siap → payload dititipkan, TIDAK dibuang', () {
      final deferred = <String>[];

      expect(
        resolveBannerTap(
          payload: '/pengumuman/3',
          navigate: null,
          defer: deferred.add,
        ),
        BannerTapOutcome.deferred,
      );
      expect(deferred, ['/pengumuman/3']);
    });

    test(
      'payload dilewatkan APA ADANYA — normalisasi tugas routeFromMessage',
      () {
        // Kontrak: resolveBannerTap bukan parser rute. Payload yang masuk
        // sudah hasil routeFromMessage(), jadi memotong/menambah slash di
        // sini berarti menduplikasi aturan (Refactoring Challenge #2).
        final navigated = <String>[];
        resolveBannerTap(
          payload: '/pengumuman/3',
          navigate: navigated.add,
          defer: (_) => fail('tidak boleh menabung'),
        );

        expect(navigated.single, '/pengumuman/3');
      },
    );

    test('payload null dan kosong → diabaikan tanpa exception', () {
      for (final bad in <String?>[null, '']) {
        expect(
          resolveBannerTap(
            payload: bad,
            navigate: (_) => fail('tidak boleh menavigasi'),
            defer: (_) => fail('tidak boleh menabung'),
          ),
          BannerTapOutcome.ignored,
        );
      }
    });
  });

  group('handleBannerPayload (jalur produksi yang sebenarnya)', () {
    // ── URUTAN PENTING ────────────────────────────────────────────────
    // `_bannerNavigate` adalah state modul yang bertahan antar-test dalam
    // satu file. Test pertama grup ini HARUS berdiri sebelum test yang
    // memanggil setBannerTapHandler, karena ia menguji keadaan "handler
    // belum terpasang". Bila suatu hari diurut ulang, ia gagal KERAS dengan
    // pesan di bawah — bukan lolos diam-diam.
    test('SEBELUM handler dipasang, klik hanya menabung (bentuk bug lama)', () {
      final outcome = handleBannerPayload('/pengumuman/3');

      expect(
        outcome,
        BannerTapOutcome.deferred,
        reason:
            'test ini wajib berjalan sebelum setBannerTapHandler '
            'manapun di file ini; kalau gagal di sini, pindahkan ke urutan '
            'pertama grup ini.',
      );
      expect(pendingDeepLink, '/pengumuman/3');
    });

    test('handler terpasang menghabiskan titipan klik sebelum router siap', () {
      // Keadaan sesudah klik di race window: payload sudah tertabung
      // (dibuat langsung di global publik, tanpa bergantung pada urutan).
      pendingDeepLink = '/pengumuman/9';

      final navigated = <String>[];
      setBannerTapHandler(navigated.add);

      expect(navigated, ['/pengumuman/9'], reason: 'titipan harus dimakan');
      expect(pendingDeepLink, isNull, reason: 'jangan dobel navigasi');
    });

    test('SESUDAH handler dipasang, klik menavigasi LANGSUNG', () {
      final navigated = <String>[];
      setBannerTapHandler(navigated.add);

      final outcome = handleBannerPayload('/pengumuman/7');

      expect(outcome, BannerTapOutcome.navigatedNow);
      expect(navigated, ['/pengumuman/7']);
      expect(pendingDeepLink, isNull, reason: 'foreground tidak menabung');
    });

    test('payload kosong tidak pernah masuk ke tabungan global', () {
      handleBannerPayload('');
      handleBannerPayload(null);

      expect(pendingDeepLink, isNull);
    });

    test('memasang handler tanpa titipan tidak menavigasi apa pun', () {
      final navigated = <String>[];
      setBannerTapHandler(navigated.add);

      expect(navigated, isEmpty);
    });
  });
}
