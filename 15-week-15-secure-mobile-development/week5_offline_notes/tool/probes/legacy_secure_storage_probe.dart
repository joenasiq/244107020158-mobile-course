// Kontrol NEGATIF — harness yang meniru konfigurasi SEBELUM perbaikan.
//
// Tujuan berkas ini: membuktikan bahwa perbedaan yang terlihat pada
// `shared_prefs` benar-benar disebabkan oleh opsi
// `encryptedSharedPreferences: true`, bukan oleh perbedaan lain (versi
// plugin, perangkat, atau cara harness menulis).
//
// Karena itu harness ini:
//   - memakai plugin dan versi yang sama (flutter_secure_storage 9.2.4),
//   - menulis nilai dummy yang sama dengan
//     `tool/probes/secure_storage_probe.dart`,
//   - menulis kontrol positif yang sama ke SharedPreferences biasa,
//   - dan SATU-SATUNYA perbedaan adalah `const FlutterSecureStorage()`
//     tanpa `AndroidOptions`, persis seperti kode minggu 14
//     (`lib/ai/storage/api_key_store.dart` sebelum minggu 15).
//
// Hasilnya dibandingkan berdampingan di docs/evidence/:
//   device-secure-storage-before.txt  (berkas ini)
//   device-secure-storage-after.txt   (harness produksi)
//
// PERINGATAN: berkas ini sengaja memakai konfigurasi yang tidak aman.
// Ia hanya untuk pembuktian, tidak diimpor aplikasi, dan tidak ikut build
// rilis (`lib/main.dart` tidak merujuknya).
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Nilai dummy yang sama dengan harness produksi.
const String kProbeValue = 'DUMMYKEY-BUKAN-RAHASIA-0123456789';

/// Kunci kontrol positif yang sama dengan harness produksi.
const String kPlainControlKey = 'probe.plaintext_control';

/// Kunci penyimpanan yang sama dengan kode produksi.
const String kStorageKey = 'ai_api_key';

void main() {
  runApp(const _LegacyProbeApp());
}

class _LegacyProbeApp extends StatelessWidget {
  const _LegacyProbeApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const _LegacyProbePage(),
    );
  }
}

class _LegacyProbePage extends StatefulWidget {
  const _LegacyProbePage();

  @override
  State<_LegacyProbePage> createState() => _LegacyProbePageState();
}

class _LegacyProbePageState extends State<_LegacyProbePage> {
  String _status = 'Menulis...';

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kPlainControlKey, kProbeValue);

    // SAMA PERSIS dengan kode minggu 14: tanpa AndroidOptions.
    // ignore: avoid_redundant_argument_values
    const storage = FlutterSecureStorage();
    await storage.write(key: kStorageKey, value: kProbeValue);
    final readBack = await storage.read(key: kStorageKey);

    if (!mounted) return;
    setState(() {
      _status = readBack == kProbeValue
          ? 'Legacy storage: tulis + baca kembali OK (nilai dummy)'
          : 'GAGAL: nilai tidak kembali sama';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Probe secure storage (legacy)')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_open, size: 64, color: theme.colorScheme.error),
              const SizedBox(height: 16),
              Text(_status, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                'Kontrol negatif: opsi default plugin (tanpa '
                'EncryptedSharedPreferences).\nNilai dummy, bukan kredensial.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
