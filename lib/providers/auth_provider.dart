import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/result/result.dart';
import '../core/validators.dart';
import '../data/models/profile.dart';
import '../data/supabase/auth_repository.dart';

enum AuthStatus {
  initializing,
  unauthenticated,
  needsUsername,
  authenticated,
}

enum UsernameCheckState {
  idle,
  invalidFormat,
  checking,
  available,
  taken,
  error,
}

/// Manages authentication state, Google Sign-In, onboarding username selection,
/// and router-listenable session updates (SRS v2.1 FR-01..FR-05, FR-39, FR-40).
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required AuthRepository authRepository,
    bool autoInit = true,
    Random? random,
  })  : _repo = authRepository,
        _random = random {
    if (autoInit) {
      init();
    }
  }

  final AuthRepository _repo;
  final Random? _random;

  StreamSubscription<AuthState>? _authSub;
  Timer? _debounceTimer;
  int _checkRequestId = 0;
  bool _isCheckingSession = false;

  AuthStatus _status = AuthStatus.initializing;
  AuthStatus get status => _status;

  Profile? _profile;
  Profile? get profile => _profile;

  String? get currentUserId => _repo.currentUser?.id ?? _profile?.id;
  String? get currentUserEmail => _repo.currentUser?.email ?? _profile?.email;
  String? get currentUsername => _profile?.username;

  // Login screen state
  bool _isSigningIn = false;
  bool get isSigningIn => _isSigningIn;

  String? _loginError;
  String? get loginError => _loginError;

  // Pilih username screen state
  UsernameCheckState _usernameCheckState = UsernameCheckState.idle;
  UsernameCheckState get usernameCheckState => _usernameCheckState;

  String? _usernameStatusMessage;
  String? get usernameStatusMessage => _usernameStatusMessage;

  bool _isSavingUsername = false;
  bool get isSavingUsername => _isSavingUsername;

  String? _saveUsernameError;
  String? get saveUsernameError => _saveUsernameError;

  String? _suggestedAlternative;
  String? get suggestedAlternative => _suggestedAlternative;

  bool get canSaveUsername =>
      _usernameCheckState == UsernameCheckState.available &&
      !_isSavingUsername;

  /// Initializes session check and listens to `onAuthStateChange`.
  Future<void> init() async {
    _authSub?.cancel();
    _authSub = _repo.onAuthStateChange.listen((authState) {
      if (authState.event == AuthChangeEvent.signedOut) {
        _resetToUnauthenticated();
      } else if (authState.event == AuthChangeEvent.signedIn ||
          authState.event == AuthChangeEvent.tokenRefreshed ||
          authState.event == AuthChangeEvent.initialSession) {
        if (!_isSigningIn && !_isCheckingSession) {
          refreshSessionState();
        }
      }
    });

    await refreshSessionState();
  }

  /// Re-evaluates session + profile existence.
  Future<void> refreshSessionState() async {
    if (_isCheckingSession) return;
    _isCheckingSession = true;

    try {
      final user = _repo.currentUser;
      if (user == null) {
        _profile = null;
        _status = AuthStatus.unauthenticated;
        notifyListeners();
        return;
      }

      final profile = await _repo.fetchCurrentProfile();
      if (profile != null) {
        _profile = profile;
        _status = AuthStatus.authenticated;
      } else {
        _profile = null;
        _status = AuthStatus.needsUsername;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('AuthProvider.refreshSessionState error: $e');
      // If a session exists locally but profile fetch failed (e.g. transient network),
      // keep previous status if already authenticated, otherwise go unauthenticated.
      if (_status == AuthStatus.initializing) {
        _status = AuthStatus.unauthenticated;
        notifyListeners();
      }
    } finally {
      _isCheckingSession = false;
    }
  }

  /// Signs in via native Google Sign-In + Supabase signInWithIdToken.
  Future<bool> signInWithGoogle() async {
    if (_isSigningIn) return false;

    _isSigningIn = true;
    _loginError = null;
    notifyListeners();

    try {
      final result = await _repo.signInWithGoogle();
      return await result.fold(
        (user) async {
          try {
            final profile = await _repo.fetchCurrentProfile();
            if (profile != null) {
              _profile = profile;
              _status = AuthStatus.authenticated;
            } else {
              _profile = null;
              _status = AuthStatus.needsUsername;
            }
            _loginError = null;
            return true;
          } catch (e) {
            debugPrint('AuthProvider.signInWithGoogle fetch profile error: $e');
            _loginError =
                'Failed to load profile data. Please check your internet connection and try again.';
            return false;
          }
        },
        (errorMsg) {
          _loginError = errorMsg;
          return false;
        },
      );
    } finally {
      _isSigningIn = false;
      notifyListeners();
    }
  }

  /// Generates initial username suggestion from user's email and ensures availability.
  /// If taken, appends 2-3 random digits keeping max length <= 15 (FR-39).
  Future<String> prepareInitialUsernameSuggestion() async {
    final email = currentUserEmail ?? '';
    final base = suggestUsername(email);

    _usernameCheckState = UsernameCheckState.checking;
    _usernameStatusMessage = 'Checking availability...';
    _saveUsernameError = null;
    _suggestedAlternative = null;
    notifyListeners();

    final checkBase = await _repo.isUsernameAvailable(base);
    if (checkBase is Ok<bool> && checkBase.value) {
      _usernameCheckState = UsernameCheckState.available;
      _usernameStatusMessage = 'Username is available';
      notifyListeners();
      return base;
    }

    // Base suggestion is taken (or check returned false): try appending 2-3 digits.
    var candidate = suggestUsernameWithSuffix(base, random: _random);
    for (var attempt = 0; attempt < 3; attempt++) {
      final res = await _repo.isUsernameAvailable(candidate);
      if (res is Ok<bool> && res.value) {
        _usernameCheckState = UsernameCheckState.available;
        _usernameStatusMessage = 'Username is available';
        notifyListeners();
        return candidate;
      }
      if (res is Err<bool>) {
        _usernameCheckState = UsernameCheckState.error;
        _usernameStatusMessage = res.message;
        notifyListeners();
        return candidate;
      }
      candidate = suggestUsernameWithSuffix(base, random: _random);
    }

    _usernameCheckState = UsernameCheckState.taken;
    _usernameStatusMessage = 'Username is already taken';
    notifyListeners();
    return candidate;
  }

  /// Validates and debounces availability check (~400 ms) as user types.
  void onUsernameChanged(String raw, {Duration debounce = const Duration(milliseconds: 400)}) {
    _debounceTimer?.cancel();
    _saveUsernameError = null;
    _suggestedAlternative = null;

    final validationError = Validators.validateUsername(raw);
    final normalised = Validators.normaliseUsername(raw);

    if (validationError != null) {
      _checkRequestId++;
      _usernameCheckState = raw.trim().isEmpty
          ? UsernameCheckState.idle
          : UsernameCheckState.invalidFormat;
      _usernameStatusMessage = raw.trim().isEmpty ? null : validationError;
      notifyListeners();
      return;
    }

    _usernameCheckState = UsernameCheckState.checking;
    _usernameStatusMessage = 'Checking availability...';
    notifyListeners();

    final reqId = ++_checkRequestId;
    _debounceTimer = Timer(debounce, () async {
      await _checkAvailability(normalised, reqId);
    });
  }

  Future<void> _checkAvailability(String normalised, int reqId) async {
    final result = await _repo.isUsernameAvailable(normalised);
    if (reqId != _checkRequestId) return;

    result.fold(
      (available) {
        if (available) {
          _usernameCheckState = UsernameCheckState.available;
          _usernameStatusMessage = 'Username is available';
        } else {
          _usernameCheckState = UsernameCheckState.taken;
          _usernameStatusMessage = 'Username is already taken';
        }
      },
      (err) {
        _usernameCheckState = UsernameCheckState.error;
        _usernameStatusMessage = err;
      },
    );
    notifyListeners();
  }

  /// Saves the chosen username via RPC `create_profile(p_username)` (FR-03).
  Future<bool> submitUsername(String raw) async {
    final validationError = Validators.validateUsername(raw);
    final normalised = Validators.normaliseUsername(raw);
    if (validationError != null) {
      _usernameCheckState = UsernameCheckState.invalidFormat;
      _usernameStatusMessage = validationError;
      _saveUsernameError = validationError;
      notifyListeners();
      return false;
    }

    if (_isSavingUsername) return false;
    _isSavingUsername = true;
    _saveUsernameError = null;
    _suggestedAlternative = null;
    notifyListeners();

    try {
      final result = await _repo.createProfile(normalised);
      return await result.fold(
        (profile) async {
          _profile = profile;
          _status = AuthStatus.authenticated;
          _saveUsernameError = null;
          return true;
        },
        (error) async {
          if (error == 'username_taken') {
            _usernameCheckState = UsernameCheckState.taken;
            _usernameStatusMessage = 'Username is already taken';
            _saveUsernameError =
                'This username is already taken. Try the new suggestion below.';
            // Re-check / offer a new suggestion with 2-3 random digits
            final alt = suggestUsernameWithSuffix(normalised, random: _random);
            final altCheck = await _repo.isUsernameAvailable(alt);
            _suggestedAlternative =
                (altCheck is Ok<bool> && altCheck.value)
                    ? alt
                    : suggestUsernameWithSuffix(normalised, random: _random);
          } else if (error == 'invalid_username') {
            _usernameCheckState = UsernameCheckState.invalidFormat;
            _usernameStatusMessage =
                'Username must be 3–15 characters (a–z, 0–9 only)';
            _saveUsernameError =
                'Invalid username format. Use 3–15 lowercase letters or numbers.';
          } else {
            _saveUsernameError = error;
          }
          return false;
        },
      );
    } finally {
      _isSavingUsername = false;
      notifyListeners();
    }
  }

  /// Signs out from Supabase and Google Sign-In (FR-05).
  Future<void> signOut() async {
    await _repo.signOut();
    _resetToUnauthenticated();
  }

  void _resetToUnauthenticated() {
    _debounceTimer?.cancel();
    _profile = null;
    _status = AuthStatus.unauthenticated;
    _loginError = null;
    _saveUsernameError = null;
    _suggestedAlternative = null;
    _usernameCheckState = UsernameCheckState.idle;
    _usernameStatusMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _authSub?.cancel();
    super.dispose();
  }
}
