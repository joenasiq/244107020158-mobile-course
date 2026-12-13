// Provider fitur settings (layer presentation).
//
// Notifier `DarkModeNotifier` dipindah dari file halaman
// (settings_page.dart) agar page murni UI dan state punya tempat
// tinggal yang bisa di-override test (Refactoring Challenge #1 minggu 7:
// terapkan pola yang sama ke fitur kedua).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/prefs_repository_impl.dart';
import '../../domain/repositories/prefs_repository.dart';

/// Data layer: implementasi repository disuntik ke kontrak domain.
final prefsRepositoryProvider = Provider<PrefsRepository>((ref) {
  return PrefsRepositoryImpl();
});

/// Notifier preferensi tema gelap/terang (disimpan di SharedPreferences).
///
/// Setiap perubahan langsung dipersist sehingga bertahan setelah
/// aplikasi ditutup.
class DarkModeNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.watch(prefsRepositoryProvider).getDarkMode();

  Future<void> toggle() async {
    final next = !(state.value ?? false);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(prefsRepositoryProvider).setDarkMode(next);
      return next;
    });
  }
}

final darkModeProvider = AsyncNotifierProvider<DarkModeNotifier, bool>(
  DarkModeNotifier.new,
  // Matikan auto-retry bawaan: kegagalan baca preferensi langsung
  // ditampilkan sebagai error, tidak diulang diam-diam di background.
  retry: (retryCount, error) => null,
);

/// Waktu aplikasi terakhir dibuka (ditampilkan di halaman Pengaturan).
final lastOpenedProvider = FutureProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).getLastOpened(),
  retry: (retryCount, error) => null,
);
