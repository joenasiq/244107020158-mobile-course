// Message Bubble & Chat Input untuk fitur chat AI.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/chat_message.dart';
import '../providers/chat_providers.dart';

/// Bubble untuk satu pesan chat.
///
/// - Pesan user: bubble kanan (primaryContainer)
/// - Pesan AI: bubble kiri (surfaceContainerHigh)
/// - Pesan sistem/error: bubble tengah (surfaceContainerHighest/errorContainer)
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    this.showTimestamp = false,
    this.maxWidth = 300.0,
    this.onRetry,
  });

  /// Pesan yang ditampilkan.
  final ChatMessage message;

  /// Tampilkan jam pengiriman.
  final bool showTimestamp;

  /// Lebar maksimum bubble.
  final double maxWidth;

  /// Fallback: dipanggil bila pengguna mengetuk "Coba lagi" pada
  /// bubble error. `null` menyembunyikan tombol (mis. saat offline
  /// total atau tombol sedang dinonaktifkan).
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final isError = message.hasError;
    final alignment = message.isUser
        ? Alignment.centerRight
        : message.isAssistant
        ? Alignment.centerLeft
        : Alignment.center;

    final Color bubbleColor;
    final Color textColor;
    if (message.isUser) {
      bubbleColor = colorScheme.primaryContainer;
      textColor = colorScheme.onPrimaryContainer;
    } else if (message.isAssistant) {
      bubbleColor = colorScheme.surfaceContainerHigh;
      textColor = colorScheme.onSurface;
    } else if (isError) {
      bubbleColor = colorScheme.errorContainer;
      textColor = colorScheme.onErrorContainer;
    } else {
      bubbleColor = colorScheme.surfaceContainerHighest;
      textColor = colorScheme.onSurfaceVariant;
    }

    final timestamp = showTimestamp
        ? '${message.timestamp.hour.toString().padLeft(2, '0')}:'
              '${message.timestamp.minute.toString().padLeft(2, '0')}'
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Align(
        alignment: alignment,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: message.isUser
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 14,
                ),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16),
                    topRight: const Radius.circular(16),
                    bottomLeft: message.isUser
                        ? const Radius.circular(16)
                        : const Radius.circular(4),
                    bottomRight: message.isUser
                        ? const Radius.circular(4)
                        : const Radius.circular(16),
                  ),
                ),
                child: message.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 40,
                        child: Center(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      )
                    : SelectableText(
                        message.content,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: textColor,
                        ),
                      ),
              ),
              if (timestamp != null) ...[
                const SizedBox(height: 2),
                Text(
                  timestamp,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.outline,
                  ),
                ),
              ],
              // Fallback: tombol "Coba lagi" hanya pada bubble error.
              if (isError && onRetry != null) ...[
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Coba lagi'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Input pesan chat dengan tombol kirim yang bisa diketuk.
class ChatInput extends ConsumerStatefulWidget {
  const ChatInput({
    super.key,
    this.hintText = 'Ketik pesan...',
    this.onSubmitted,
    this.onChanged,
    this.enabled = true,
  });

  final String hintText;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  @override
  ConsumerState<ChatInput> createState() => _ChatInputState();
}

class _ChatInputState extends ConsumerState<ChatInput> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSubmitted?.call(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final loading = ref.watch(chatLoadingProvider);
    final canSend = widget.enabled && !loading;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                enabled: canSend,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                decoration: InputDecoration(
                  hintText: widget.hintText,
                  filled: true,
                  fillColor: colorScheme.surfaceContainerHighest,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (_) => _submit(),
                onChanged: widget.onChanged,
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Kirim pesan',
              onPressed: canSend ? _submit : null,
              icon: loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }
}
