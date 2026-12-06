import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'messaging/push_service.dart';
import 'messaging/token_mask.dart';
import 'providers/auth_provider.dart';
import 'providers/push_providers.dart';
import 'router.dart';

/// Background handler WAJIB didaftarkan di top-level (sebelum runApp).
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Inisialisasi Firebase (wajib sebelum pakai FCM).
  await Firebase.initializeApp();

  // 2. Daftarkan background handler (top-level, bukan method kelas).
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // 3. Inisialisasi local notification (kanal + plugin).
  await initLocalNotifications();

  // 4. Buat container Riverpod.
  final container = ProviderContainer();

  // 5. Tunggu state auth pertama kali selesai (baca token dari storage lokal).
  await container.read(authStateProvider.future);

  // 6. Buat router + navigator key untuk deep link dari notifikasi.
  final navigatorKey = GlobalKey<NavigatorState>();
  final router = createAppRouter(container, navigatorKey: navigatorKey);

  // 7. Render UI SEGERA agar layar tidak membeku / lemot saat startup
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: CampusNotifyApp(router: router),
    ),
  );

  // 8. Inisialisasi FCM & network calls di background setelah UI tampil
  _initPushNotifications(container, router);
}

/// Inisialisasi background untuk FCM agar tidak memblokir render UI awal.
///
/// [container] dipakai untuk menulis token FCM ke [fcmTokenProvider] dari
/// luar widget tree (halaman Debug di HomePage membacanya lewat ref.watch).
Future<void> _initPushNotifications(
  ProviderContainer container,
  GoRouter router,
) async {
  try {
    // Minta izin notifikasi (Android 13+ / iOS).
    await requestNotificationPermission();

    // FCM token lifecycle: ambil, kirim ke backend, pantau refresh.
    // Callback ini dipanggil SEKALI saat registrasi awal dan SETIAP KALI
    // token berotasi (stream onRegistered) — tanpa itu backend menyimpan
    // token basi dan push hilang tanpa suara.
    await initFcmToken(
      onToken: (token) async {
        // (a) Terbitkan ke halaman Debug (terpotong oleh maskFcmToken).
        container.read(fcmTokenProvider.notifier).set(token);
        // (b) Log hanya versi terpotong — token penuh dilarang muncul.
        debugPrint('FCM token: ${maskFcmToken(token)}');
        // (c) Kirim ke backend. Backend kampus belum ada, jadi titik ini
        //     didokumentasikan: POST /devices  body {"fcm_token": ...,
        //     "platform": "android"} via api_client (lihat README §Backend).
      },
    );

    // Langganan topik broadcast kampus.
    await subscribeToTopic('pengumuman-kampus');

    // SATU fungsi navigasi untuk ketiga jalur klik — tidak ada jalur yang
    // punya salinan logika sendiri (Refactoring Challenge #1 spirit).
    void go(String route) => router.go(route);

    // Foreground (onMessage → banner lokal) + background (onMessageOpenedApp).
    listenForeground(go);

    // INTI PERBAIKAN audit minggu 8: router baru tersedia SEKARANG, sedangkan
    // plugin local notification diinisialisasi sebelum runApp. Tanpa baris
    // ini, klik banner saat aplikasi terbuka hanya menabung payload yang
    // baru dimakan pada peluncuran BERIKUTNYA — bug silent, deep link
    // foreground tidak bekerja (lihat lib/messaging/banner_action.dart).
    setBannerTapHandler(go);

    // Cek apakah dibuka dari klik notifikasi saat terminated.
    await handleTerminated(go);
  } catch (e) {
    debugPrint('Inisialisasi push notification ditunda/gagal: $e');
  }
}

/// Aplikasi utama Campus Notify.
class CampusNotifyApp extends ConsumerWidget {
  final GoRouter router;

  const CampusNotifyApp({super.key, required this.router});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Pantau perubahan auth untuk memicu redirect GoRouter.
    ref.watch(authStateProvider);

    return MaterialApp.router(
      title: 'Campus Notify',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      routerConfig: router,
    );
  }
}
