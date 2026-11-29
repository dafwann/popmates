import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';

/// Repository for handling user profile and authentication session operations (FR-35).
class ProfileRepository {
  ProfileRepository({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;

  SupabaseClient get client => _client ?? Supabase.instance.client;

  /// Fetches current user profile including username and email.
  Future<Profile?> fetchCurrentProfile() async {
    final user = client.auth.currentUser;
    if (user == null) return null;

    try {
      final row = await client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      final username = row?['username'] as String? ??
          user.email?.split('@').first ??
          'user';

      return Profile(
        id: user.id,
        username: username,
        email: user.email,
        createdAt: row?['created_at'] != null
            ? DateTime.parse(row!['created_at'] as String).toUtc()
            : DateTime.now().toUtc(),
      );
    } catch (e) {
      debugPrint('ProfileRepository.fetchCurrentProfile error: $e');
      return Profile(
        id: user.id,
        username: user.email?.split('@').first ?? 'user',
        email: user.email,
        createdAt: DateTime.now().toUtc(),
      );
    }
  }

  /// Signs the user out of Supabase.
  Future<void> signOut() async {
    try {
      await client.auth.signOut();
    } catch (e) {
      debugPrint('ProfileRepository.signOut error: $e');
      rethrow;
    }
  }
}
