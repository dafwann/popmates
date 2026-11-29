import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config.dart';
import '../models/profile.dart';

/// Repository for reading current user's profile and signing out (FR-05, FR-35).
class ProfileRepository {
  ProfileRepository({
    SupabaseClient? client,
    GoogleSignIn? googleSignIn,
  })  : _client = client,
        _googleSignIn = googleSignIn;

  final SupabaseClient? _client;
  final GoogleSignIn? _googleSignIn;

  SupabaseClient get client => _client ?? Supabase.instance.client;

  /// Fetches current user profile from `profiles` and email from auth session.
  Future<Profile?> fetchCurrentProfile() async {
    final user = client.auth.currentUser;
    if (user == null) return null;

    final row = await client
        .from('profiles')
        .select('id, username, created_at')
        .eq('id', user.id)
        .maybeSingle();

    if (row == null) return null;

    return Profile(
      id: row['id'] as String,
      username: row['username'] as String,
      email: user.email,
      createdAt: row['created_at'] != null
          ? DateTime.tryParse(row['created_at'] as String)
          : null,
    );
  }

  /// Signs the user out of Supabase and Google Sign-In.
  Future<void> signOut() async {
    try {
      await client.auth.signOut();
    } catch (e) {
      debugPrint('ProfileRepository.signOut error: $e');
      rethrow;
    } finally {
      try {
        if (_googleSignIn != null) {
          await _googleSignIn.signOut();
        } else if (AppConfig.hasGoogleWebClientId) {
          await GoogleSignIn(serverClientId: AppConfig.googleWebClientId)
              .signOut();
        } else {
          await GoogleSignIn().signOut();
        }
      } catch (e) {
        debugPrint('ProfileRepository.signOut google error: $e');
      }
    }
  }
}
