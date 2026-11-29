// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Guard: show a clear error screen if secrets are missing
  if (!AppConfig.isConfigured) {
    runApp(_MissingConfigApp(missing: AppConfig.missingKeys));
    return;
  }

  // Inisialisasi Supabase bila URL tersedia (dilewati bila kosong saat SKIP_AUTH aktif)
  if (AppConfig.supabaseUrl.isNotEmpty && AppConfig.supabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );
  }

  runApp(const PopmatesApp());
}

// ─── Fallback screen shown when --dart-define values are absent ───────────────

class _MissingConfigApp extends StatelessWidget {
  const _MissingConfigApp({required this.missing});

  final List<String> missing;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFFFFF9F3),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 48,
                  color: Color(0xFFC9182B),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Konfigurasi tidak lengkap',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF292525),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Variabel berikut belum di-set via --dart-define:',
                  style: TextStyle(fontSize: 14, color: Color(0xFF817B78)),
                ),
                const SizedBox(height: 12),
                ...missing.map(
                  (k) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      '• $k',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFC9182B),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Jalankan dengan:\n'
                  'flutter run \\\n'
                  '  --dart-define=TMDB_TOKEN=<token> \\\n'
                  '  --dart-define=SUPABASE_URL=<url> \\\n'
                  '  --dart-define=SUPABASE_ANON_KEY=<key>',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    color: Color(0xFF292525),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
