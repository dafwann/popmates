import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config.dart';
import '../../core/result/result.dart';
import '../../core/validators.dart';
import '../models/profile.dart';

/// Repository for Google Sign-In authentication and profile onboarding (SRS v2.1).
class AuthRepository {
  AuthRepository({
    SupabaseClient? client,
    GoogleSignIn? googleSignIn,
    String? webClientId,
  })  : _client = client,
        _googleSignIn = googleSignIn,
        _webClientId = webClientId;

  final SupabaseClient? _client;
  final GoogleSignIn? _googleSignIn;
  final String? _webClientId;

  SupabaseClient get client => _client ?? Supabase.instance.client;

  String get _effectiveWebClientId =>
      (_webClientId ?? AppConfig.googleWebClientId).trim();

  GoogleSignIn _buildGoogleSignIn() {
    return _googleSignIn ??
        GoogleSignIn(
          serverClientId: _effectiveWebClientId,
          scopes: const ['email'],
        );
  }

  Stream<AuthState> get onAuthStateChange {
    try {
      return client.auth.onAuthStateChange;
    } catch (_) {
      return const Stream.empty();
    }
  }

  User? get currentUser {
    try {
      return client.auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  Session? get currentSession {
    try {
      return client.auth.currentSession;
    } catch (_) {
      return null;
    }
  }

  /// Native Google Sign-In -> Supabase signInWithIdToken (FR-01, FR-40).
  Future<Result<User>> signInWithGoogle() async {
    if (_googleSignIn == null && _effectiveWebClientId.isEmpty) {
      return const Err(
        'Google Sign-In configuration is incomplete (GOOGLE_WEB_CLIENT_ID is empty).',
      );
    }

    try {
      final googleSignIn = _buildGoogleSignIn();
      final account = await googleSignIn.signIn();
      if (account == null) {
        return const Err(
          'Account picker was canceled. Choose a Google account to continue.',
        );
      }

      final auth = await account.authentication;
      final idToken = auth.idToken;
      if (idToken == null || idToken.isEmpty) {
        return const Err(
          'Failed to obtain ID token from Google. Check your Web Client ID configuration.',
        );
      }

      final response = await client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: auth.accessToken,
      );

      final user = response.user;
      if (user == null) {
        return const Err(
          'Account rejected or failed to sign in to Popmates. Please try again.',
        );
      }

      return Ok(user);
    } on PlatformException catch (e) {
      debugPrint('AuthRepository.signInWithGoogle PlatformException: ${e.code} ${e.message}');
      final code = e.code.toLowerCase();
      if (code.contains('cancel')) {
        return const Err(
          'Account picker was canceled. Choose a Google account to continue.',
        );
      }
      if (code.contains('network')) {
        return const Err(
          'Failed to connect to the network. Check your internet connection and try again.',
        );
      }
      return const Err(
        'Failed to sign in with Google. Check the Google account on your device or app configuration.',
      );
    } on AuthException catch (e) {
      debugPrint('AuthRepository.signInWithGoogle AuthException: ${e.message}');
      final msg = e.message.toLowerCase();
      if (msg.contains('network') || msg.contains('socket') || msg.contains('timeout')) {
        return const Err(
          'Failed to connect to the network. Check your internet connection and try again.',
        );
      }
      return const Err(
        'Google account was rejected by the authentication server. Please try another account.',
      );
    } on SocketException {
      return const Err(
        'No internet connection. Check your network and try again.',
      );
    } catch (e) {
      debugPrint('AuthRepository.signInWithGoogle error: $e');
      final lower = e.toString().toLowerCase();
      if (lower.contains('network') || lower.contains('socket') || lower.contains('host')) {
        return const Err(
          'Failed to connect to the network. Check your internet connection and try again.',
        );
      }
      return const Err(
        'Google sign-in failed. Please try again.',
      );
    }
  }

  /// Reads the current user's row in `profiles` (returns null if not yet created).
  Future<Profile?> fetchCurrentProfile() async {
    final user = currentUser;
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

  /// Checks if a username is available via RPC `is_username_available` (FR-02).
  Future<Result<bool>> isUsernameAvailable(String username) async {
    final normalised = Validators.normaliseUsername(username);
    try {
      final res = await client.rpc(
        'is_username_available',
        params: {'p_username': normalised},
      );
      return Ok(res == true);
    } catch (e) {
      debugPrint('AuthRepository.isUsernameAvailable error: $e');
      return const Err('Failed to check username availability.');
    }
  }

  /// Creates the profile via RPC `create_profile` (FR-03).
  Future<Result<Profile>> createProfile(String username) async {
    final normalised = Validators.normaliseUsername(username);
    final user = currentUser;
    if (user == null) {
      return const Err('Session not found. Please sign in again.');
    }

    try {
      await client.rpc(
        'create_profile',
        params: {'p_username': normalised},
      );

      final profile = await fetchCurrentProfile();
      return Ok(
        profile ??
            Profile(
              id: user.id,
              username: normalised,
              email: user.email,
              createdAt: DateTime.now().toUtc(),
            ),
      );
    } on PostgrestException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('username taken')) {
        return const Err('username_taken');
      }
      if (msg.contains('invalid username')) {
        return const Err('invalid_username');
      }
      debugPrint('AuthRepository.createProfile PostgrestException: ${e.message}');
      return const Err('Failed to save profile. Please try again.');
    } catch (e) {
      debugPrint('AuthRepository.createProfile error: $e');
      final lower = e.toString().toLowerCase();
      if (lower.contains('username taken')) {
        return const Err('username_taken');
      }
      if (lower.contains('invalid username')) {
        return const Err('invalid_username');
      }
      return const Err('Failed to save profile. Check your connection and try again.');
    }
  }

  /// Signs out from Supabase and Google Sign-In (FR-05).
  Future<void> signOut() async {
    try {
      await client.auth.signOut();
    } catch (e) {
      debugPrint('AuthRepository.signOut supabase error: $e');
      rethrow;
    } finally {
      try {
        if (_googleSignIn != null) {
          await _googleSignIn.signOut();
        } else if (_effectiveWebClientId.isNotEmpty) {
          await GoogleSignIn(serverClientId: _effectiveWebClientId).signOut();
        } else {
          await GoogleSignIn().signOut();
        }
      } catch (e) {
        debugPrint('AuthRepository.signOut google error: $e');
      }
    }
  }
}
