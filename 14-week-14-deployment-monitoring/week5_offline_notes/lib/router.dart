import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/routes.dart';
import 'features/chat/pages/chat_page.dart';
import 'features/notes/presentation/pages/note_detail_page.dart';
import 'features/notes/presentation/pages/notes_page.dart';
import 'features/settings/presentation/pages/settings_page.dart';

/// Daftar rute aplikasi.
///
/// Dipisah dari instance GoRouter agar mudah dipakai ulang,
/// misalnya pada test yang membuka layar tertentu langsung.
/// Semua path memakai konstanta [AppRoutes] (core) — satu sumber
/// kebenaran untuk navigasi.
final List<RouteBase> appRoutes = [
  // Rute tab utama (Catatan, Chat AI, Pengaturan) dibungkus NavigationBar.
  ShellRoute(
    builder: (context, state, child) =>
        MainNavigationScaffold(location: state.uri.path, child: child),
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const NotesPage(),
      ),
      GoRoute(
        path: AppRoutes.chat,
        builder: (context, state) => const ChatPage(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsPage(),
      ),
    ],
  ),
  // Detail catatan: di luar tab, punya AppBar kembali sendiri.
  GoRoute(
    path: AppRoutes.noteDetail,
    builder: (context, state) {
      final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
      return NoteDetailPage(noteId: id);
    },
  ),
];

/// Membuat instance GoRouter dengan lokasi awal yang bisa dikustomisasi.
GoRouter createAppRouter({String initialLocation = AppRoutes.home}) {
  return GoRouter(initialLocation: initialLocation, routes: appRoutes);
}

/// Scaffold utama pembungkus rute tab yang menampilkan NavigationBar.
class MainNavigationScaffold extends StatelessWidget {
  final String location;
  final Widget child;

  const MainNavigationScaffold({
    super.key,
    required this.location,
    required this.child,
  });

  int get _currentIndex {
    if (location == AppRoutes.settings) return 2;
    if (location == AppRoutes.chat) return 1;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          if (index == 0) {
            context.go(AppRoutes.home);
          } else if (index == 1) {
            context.go(AppRoutes.chat);
          } else {
            context.go(AppRoutes.settings);
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.note_outlined),
            selectedIcon: Icon(Icons.note),
            label: 'Catatan',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Chat AI',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
