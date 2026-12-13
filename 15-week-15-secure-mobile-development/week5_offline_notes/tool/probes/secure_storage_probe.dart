// Harness verifikasi penyimpanan rahasia — konfigurasi PRODUKSI (minggu 15).
//
// Kenapa harness terpisah, bukan integration test biasa:
// `flutter test integration_test/...` memasang aplikasi, menjalankan test,
// lalu MENGHAPUS aplikasi. Berkas `shared_prefs` di perangkat jadi tidak
// bisa diperiksa dari shell setelah test selesai. Harness ini menulis nilai
// dummy lalu tetap terpasang, sehingga isi penyimpanan bisa dibaca dengan
//
//   adb shell run-as com.example.week5_offline_notes \
//       cat /data/data/com.example.week5_offline_notes/shared_prefs/*.xml
//
// Harness ini TIDAK dirilis: aplikasi rilis tetap `lib/main.dart`, dan
// berkas ini tidak diimpor olehnya. Dibangun hanya dengan
//
//   flutter build apk --debug -t tool/probes/secure_storage_probe.dart
//
// Desain pembuktian:
//   - Nilai dummy yang SAMA ditulis ke dua tempat:
//       (a) SharedPreferences biasa  -> kontrol POSITIF (harus terbaca
//           sebagai teks biasa; membuktikan `grep` dan `cat` memang
//           melihat isi berkas, bukan gagal karena izin/format);
//       (b) secure storage produksi   -> subjek uji (harus TIDAK terbaca
//           sebagai teks biasa).
//   - Dengan begitu "tidak ditemukan di secure storage" bukan hasil
//     negatif palsu: nilai yang sama terbukti ditemukan di (a).
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:week5_offline_notes/ai/storage/api_key_store.dart';

/// Nilai dummy (bukan kredensial). Sengaja mudah dicari dengan `grep`.
const String kProbeValue = 'DUMMYKEY-BUKAN-RAHASIA-0123456789';

/// Kunci kontrol positif di SharedPreferences biasa.
const String kPlainControlKey = 'probe.plaintext_control';

void main() {
  runApp(const _ProbeApp());
}

class _ProbeApp extends StatelessWidget {
  const _ProbeApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const _ProbePage(),
    );
  }
}

class _ProbePage extends StatefulWidget {
  const _ProbePage();

  @override
  State<_ProbePage> createState() => _ProbePageState();
}

class _ProbePageState extends State<_ProbePage> {
  String _status = 'Menulis...';
  bool _ok = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    // (a) Kontrol positif: SharedPreferences biasa, tanpa enkripsi.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kPlainControlKey, kProbeValue);

    // (b) Subjek: secure storage produksi (EncryptedSharedPreferences).
    final store = SecureApiKeyStore();
    await store.write(kProbeValue);
    final readBack = await store.read();

    if (!mounted) return;
    setState(() {
      _ok = readBack == kProbeValue;
      _status = _ok
          ? 'Secure storage: tulis + baca kembali OK (nilai dummy)'
          : 'GAGAL: nilai tidak kembali sama';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Probe secure storage (produksi)')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _ok ? Icons.lock : Icons.lock_open,
                size: 64,
                color: _ok
                    ? theme.colorScheme.primary
                    : theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(_status, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                'Harness minggu 15 — bukan aplikasi rilis.\n'
                'Nilai yang ditulis adalah dummy, bukan kredensial.',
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
