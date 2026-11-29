import 'package:flutter/foundation.dart';

/// Reads compile-time constants injected via --dart-define.
/// Run with:
///   flutter run \
///     --dart-define=TMDB_TOKEN=`token` \
///     --dart-define=SUPABASE_URL=`url` \
///     --dart-define=SUPABASE_ANON_KEY=`key`
///     --dart-define=SKIP_AUTH=true
class AppConfig {
  AppConfig._();

  static const tmdbToken = String.fromEnvironment('TMDB_TOKEN');
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static const _skipAuthEnv = String.fromEnvironment('SKIP_AUTH');

  /// Temporary debug bypass flag. Only active in debug mode (kDebugMode).
  /// MUST be removed once Fase 2 (Auth) is completed.
  static bool get isAuthBypassed =>
      kDebugMode && (_skipAuthEnv == 'true' || const bool.fromEnvironment('SKIP_AUTH'));

  /// Returns a list of env-var names that are missing.
  static List<String> get missingKeys {
    return [
      if (tmdbToken.isEmpty) 'TMDB_TOKEN',
      if (!isAuthBypassed && supabaseUrl.isEmpty) 'SUPABASE_URL',
      if (!isAuthBypassed && supabaseAnonKey.isEmpty) 'SUPABASE_ANON_KEY',
    ];
  }

  static bool get isConfigured => missingKeys.isEmpty;
}
