import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../ai/providers/ai_providers.dart';
import '../../../../core/format.dart';
import '../../../posts/presentation/providers/posts_providers.dart';
import '../providers/settings_providers.dart';

/// Halaman Pengaturan.
///
/// Murni UI — seluruh state (darkMode, forceOffline, lastOpened,
/// postsCache) dibaca dari provider fitur masing-masing; tidak ada
/// SharedPreferences/Dio/SQLite di file ini.
///
/// Minggu 10: Tambah pengaturan API Key untuk fitur AI.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = ref.watch(darkModeProvider).value ?? false;
    final isOffline = ref.watch(forceOfflineProvider);
    final lastOpened = ref.watch(lastOpenedProvider).value;
    final postsCache = ref.watch(postsCacheProvider);
    final hasApiKey = ref.watch(hasApiKeyProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. Preferensi tema (SharedPreferences)
          Card(
            child: SwitchListTile.adaptive(
              title: const Text('Mode Gelap'),
              subtitle: const Text('Disimpan di SharedPreferences'),
              secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
              value: isDark,
              onChanged: (_) => ref.read(darkModeProvider.notifier).toggle(),
            ),
          ),
          const SizedBox(height: 12),

          // 2. Simulasi offline deterministik
          Card(
            child: SwitchListTile.adaptive(
              title: const Text('Simulasi Offline'),
              subtitle: const Text(
                'Cegah semua panggilan jaringan (forceOffline)',
              ),
              secondary: const Icon(Icons.cloud_off),
              value: isOffline,
              onChanged: (value) => ref
                  .read(forceOfflineProvider.notifier)
                  .setForceOffline(value),
            ),
          ),
          const SizedBox(height: 12),

          // 3. API Key AI (Baru - Minggu 10)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.vpn_key, color: theme.colorScheme.primary),
                      const SizedBox(width: 12),
                      Text(
                        'AI API Key',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'API Key untuk Google Gemini atau AI provider lainnya',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: 16),
                  hasApiKey.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Text(
                      'Error: $e',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                    data: (hasKey) => _ApiKeyInput(hasKey: hasKey),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 4. Informasi aplikasi
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Info',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _InfoRow(
                    label: 'Terakhir dibuka',
                    value: lastOpened == null
                        ? 'Pertama kali'
                        : formatNoteTime(
                            DateTime.tryParse(lastOpened) ?? DateTime.now(),
                          ),
                  ),
                  const Divider(height: 24),
                  _InfoRow(
                    label: 'Cache posts offline',
                    value: postsCache.when(
                      loading: () => 'Memuat cache...',
                      error: (_, _) => 'Gagal memuat',
                      data: (posts) => '${posts.length} posts tersimpan',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Widget untuk input API Key.
class _ApiKeyInput extends ConsumerStatefulWidget {
  final bool hasKey;

  const _ApiKeyInput({required this.hasKey});

  @override
  ConsumerState<_ApiKeyInput> createState() => _ApiKeyInputState();
}

class _ApiKeyInputState extends ConsumerState<_ApiKeyInput> {
  final _formKey = GlobalKey<FormState>();
  final _apiKeyController = TextEditingController();
  bool _showPassword = false;

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<bool> _saveApiKey() async {
    if (!_formKey.currentState!.validate()) return false;
    await ref
        .read(aiApiKeyProvider.notifier)
        .saveApiKey(_apiKeyController.text.trim());
    _apiKeyController.clear();
    setState(() => _showPassword = false);
    return true;
  }

  Future<void> _deleteApiKey() async {
    await ref.read(aiApiKeyProvider.notifier).deleteApiKey();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: _apiKeyController,
            obscureText: !_showPassword,
            decoration: InputDecoration(
              hintText: widget.hasKey
                  ? 'API Key sudah tersimpan'
                  : 'Masukkan API Key',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _showPassword ? Icons.visibility : Icons.visibility_off,
                ),
                onPressed: () => setState(() => _showPassword = !_showPassword),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'API Key tidak boleh kosong';
              }
              if (value.length < 20) {
                return 'API Key terlalu pendek';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final saved = await _saveApiKey();
                    if (!saved || !mounted) return;
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('API Key berhasil disimpan!'),
                      ),
                    );
                  },
                  child: const Text('Simpan API Key'),
                ),
              ),
              const SizedBox(width: 12),
              if (widget.hasKey)
                OutlinedButton(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await _deleteApiKey();
                    if (!mounted) return;
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('API Key berhasil dihapus!'),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.error,
                    side: BorderSide(color: colorScheme.error),
                  ),
                  child: const Text('Hapus'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          // Peringatan privasi. Kontrol di sisi klien (hanya mengirim
          // ketikan user) tidak mutlak: user tetap bisa mengetik NIK ke
          // kotak chat. Satu-satunya jaminan nyata adalah tidak
          // mengirimnya, jadi ini diucapkan ke user, bukan hanya dicatat
          // di dokumentasi.
          Text(
            'Privasi: isi chat dikirim apa adanya ke Google Gemini. Jangan '
            'mengetik data pribadi (NIK, alamat, nomor telepon, password, '
            'atau token) — aplikasi ini tidak menyaringnya.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.error,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'API key disimpan di secure storage perangkat dan hanya dikirim '
            'langsung ke Google Gemini — tidak ke server aplikasi ini.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.outline,
            ),
          ),
          Text(
            'Dapatkan API Key Google Gemini gratis di: https://ai.google.dev/',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Baris label + nilai (pola Row + Expanded, gaya profil minggu 1).
class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(child: Text(label)),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
