// Halaman chat dengan AI assistant.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../ai/providers/ai_providers.dart';
import '../../../core/routes.dart';
import '../providers/chat_providers.dart';
import '../widgets/message_bubble.dart';

/// Halaman chat dengan AI assistant.
///
/// Menampilkan tiga state utama:
/// - API key belum diatur → ajakan membuka Pengaturan
/// - Percakapan kosong → empty state
/// - Percakapan berisi → daftar bubble + input
class ChatPage extends ConsumerWidget {
  const ChatPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final messages = ref.watch(chatProvider);
    final hasApiKey = ref.watch(hasApiKeyProvider);
    final isLoading = ref.watch(chatLoadingProvider);
    final isEmpty = ref.watch(chatEmptyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asisten AI'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Hapus percakapan',
            onPressed: messages.isEmpty
                ? null
                : () => ref.read(chatProvider.notifier).clearMessages(),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: hasApiKey.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _CenteredMessage(
                icon: Icons.error_outline,
                iconColor: colorScheme.error,
                title: 'Gagal memeriksa API key',
                subtitle: error.toString(),
                action: FilledButton(
                  onPressed: () => ref.invalidate(hasApiKeyProvider),
                  child: const Text('Coba lagi'),
                ),
              ),
              data: (hasKey) {
                if (!hasKey) {
                  return _CenteredMessage(
                    icon: Icons.vpn_key_off,
                    iconColor: colorScheme.outline,
                    title: 'API key belum diatur',
                    subtitle:
                        'Atur API key Google Gemini di Pengaturan untuk '
                        'mulai menggunakan fitur AI.',
                    action: FilledButton(
                      onPressed: () => context.go(AppRoutes.settings),
                      child: const Text('Buka Pengaturan'),
                    ),
                  );
                }

                if (isEmpty) {
                  return _CenteredMessage(
                    icon: Icons.chat_bubble_outline,
                    iconColor: colorScheme.outline,
                    title: 'Mulai percakapan',
                    subtitle:
                        'Ketik pesan untuk memulai chat dengan Asisten AI.',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  reverse: true,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[messages.length - 1 - index];
                    return MessageBubble(
                      message: message,
                      showTimestamp: !message.isLoading,
                      // Fallback: bubble error bisa diulang tanpa
                      // menulis ulang pesan pengguna.
                      onRetry: message.hasError && !isLoading
                          ? () => ref
                                .read(chatProvider.notifier)
                                .retryLastMessage()
                          : null,
                    );
                  },
                );
              },
            ),
          ),
          if (hasApiKey.value == true)
            ChatInput(
              enabled: !isLoading,
              onSubmitted: (text) =>
                  ref.read(chatProvider.notifier).sendMessage(text),
            ),
        ],
      ),
    );
  }
}

/// Pesan terpusat untuk empty/error/ajakan mengatur API key.
class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: iconColor),
            const SizedBox(height: 12),
            Text(
              title,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.outline,
              ),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
