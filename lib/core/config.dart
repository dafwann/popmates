/// Reads compile-time constants injected via `--dart-define`.
/// Run with:
/// `flutter run --dart-define=TMDB_TOKEN=... --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=... --dart-define=GOOGLE_WEB_CLIENT_ID=...`
class AppConfig {
  AppConfig._();

  static const tmdbToken = String.fromEnvironment('TMDB_TOKEN');
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  /// Whether Google Web Client ID is provided.
  static bool get hasGoogleWebClientId => googleWebClientId.trim().isNotEmpty;

  /// Returns a list of env-var names that are missing for core app startup.
  static List<String> get missingKeys {
    return [
      if (tmdbToken.isEmpty) 'TMDB_TOKEN',
      if (supabaseUrl.isEmpty) 'SUPABASE_URL',
      if (supabaseAnonKey.isEmpty) 'SUPABASE_ANON_KEY',
    ];
  }

  static bool get isConfigured => missingKeys.isEmpty;
}
