/// Validation helpers for Popmates.
/// Rules from SRS FR-01 and FR-03:
///   username : 3-15 chars, [a-z0-9] only (auto-lowercased before validation)
///   password : min 6 chars
///   email    : basic RFC-style check
library;

class Validators {
  Validators._();

  static final _usernameRe = RegExp(r'^[a-z0-9]{3,15}$');
  static final _emailRe = RegExp(
    r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
  );

  // ── Username ───────────────────────────────────────────────────────────────

  /// Normalises input to lowercase before validating (SRS FR-01).
  static String normaliseUsername(String raw) => raw.toLowerCase().trim();

  /// Returns null when valid, error message when invalid.
  static String? validateUsername(String? raw) {
    if (raw == null || raw.isEmpty) return 'Username tidak boleh kosong';
    final v = normaliseUsername(raw);
    if (!_usernameRe.hasMatch(v)) {
      return 'Username 3–15 karakter, hanya huruf kecil & angka';
    }
    return null;
  }

  // ── Password ───────────────────────────────────────────────────────────────

  /// Returns null when valid, error message when invalid.
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password tidak boleh kosong';
    if (value.length < 6) return 'Password minimal 6 karakter';
    return null;
  }

  // ── Email ──────────────────────────────────────────────────────────────────

  /// Returns null when valid, error message when invalid.
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email tidak boleh kosong';
    }
    if (!_emailRe.hasMatch(value.trim())) {
      return 'Format email tidak valid';
    }
    return null;
  }
}
