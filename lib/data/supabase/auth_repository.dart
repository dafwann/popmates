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
        'Konfigurasi Google Sign-In belum lengkap (GOOGLE_WEB_CLIENT_ID kosong).',
      );
    }

    try {
      final googleSignIn = _buildGoogleSignIn();
      final account = await googleSignIn.signIn();
      if (account == null) {
        return const Err(
          'Pemilih akun dibatalkan. Pilih akun Google untuk melanjutkan.',
        );
      }

      final auth = await account.authentication;
      final idToken = auth.idToken;
      if (idToken == null || idToken.isEmpty) {
        return const Err(
          'Gagal memperoleh ID token dari Google. Pastikan konfigurasi Web Client ID sudah benar.',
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
          'Akun ditolak atau gagal masuk ke Popmates. Silakan coba lagi.',
        );
      }

      return Ok(user);
    } on PlatformException catch (e) {
      debugPrint('AuthRepository.signInWithGoogle PlatformException: ${e.code} ${e.message}');
      final code = e.code.toLowerCase();
      if (code.contains('cancel')) {
        return const Err(
          'Pemilih akun dibatalkan. Pilih akun Google untuk melanjutkan.',
        );
      }
      if (code.contains('network')) {
        return const Err(
          'Gagal terhubung ke jaringan. Periksa koneksi internetmu lalu coba lagi.',
        );
      }
      return const Err(
        'Gagal masuk dengan Google. Periksa akun Google di perangkat atau konfigurasi aplikasi.',
      );
    } on AuthException catch (e) {
      debugPrint('AuthRepository.signInWithGoogle AuthException: ${e.message}');
      final msg = e.message.toLowerCase();
      if (msg.contains('network') || msg.contains('socket') || msg.contains('timeout')) {
        return const Err(
          'Gagal terhubung ke jaringan. Periksa koneksi internetmu lalu coba lagi.',
        );
      }
      return const Err(
        'Akun Google ditolak oleh server autentikasi. Silakan coba akun lain.',
      );
    } on SocketException {
      return const Err(
        'Tidak ada koneksi internet. Periksa jaringanmu lalu coba lagi.',
      );
    } catch (e) {
      debugPrint('AuthRepository.signInWithGoogle error: $e');
      final lower = e.toString().toLowerCase();
      if (lower.contains('network') || lower.contains('socket') || lower.contains('host')) {
        return const Err(
          'Gagal terhubung ke jaringan. Periksa koneksi internetmu lalu coba lagi.',
        );
      }
      return const Err(
        'Login dengan Google gagal. Silakan coba lagi.',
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
      return const Err('Gagal memeriksa ketersediaan username.');
    }
  }

  /// Creates the profile via RPC `create_profile` (FR-03).
  Future<Result<Profile>> createProfile(String username) async {
    final normalised = Validators.normaliseUsername(username);
    final user = currentUser;
    if (user == null) {
      return const Err('Sesi tidak ditemukan. Silakan login kembali.');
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
      return const Err('Gagal menyimpan profil. Silakan coba lagi.');
    } catch (e) {
      debugPrint('AuthRepository.createProfile error: $e');
      final lower = e.toString().toLowerCase();
      if (lower.contains('username taken')) {
        return const Err('username_taken');
      }
      if (lower.contains('invalid username')) {
        return const Err('invalid_username');
      }
      return const Err('Gagal menyimpan profil. Periksa koneksi dan coba lagi.');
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
