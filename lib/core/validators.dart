/// Validation and username-suggestion helpers for Popmates.
/// Rules from SRS v2.1 FR-02 & FR-39:
///   username : 3-15 chars, [a-z0-9] only (auto-lowercased before validation)
library;

import 'dart:math';

/// Pure function to suggest an initial username from a Google account email.
/// SRS v2.1 FR-39:
/// - takes local part before '@'
/// - lowercases and strips non-[a-z0-9]
/// - appends 'pop' if shorter than 3 chars
/// - truncates to max 15 chars
String suggestUsername(String email) {
  var s = email
      .split('@')
      .first
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]'), '');
  if (s.length < 3) s = '${s}pop';
  return s.length > 15 ? s.substring(0, 15) : s;
}

/// Appends 2 or 3 random digits to [base] while keeping total length <= 15.
/// Uses digits only (no hyphen/underscore) so it satisfies ^[a-z0-9]{3,15}$.
String suggestUsernameWithSuffix(String base, {Random? random}) {
  final r = random ?? Random();
  final digitsCount = 2 + r.nextInt(2); // 2 or 3 digits
  final suffix = List.generate(digitsCount, (_) => r.nextInt(10)).join();
  var cleanBase = base.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  if (cleanBase.isEmpty) cleanBase = 'pop';
  final maxBaseLen = 15 - suffix.length;
  final trimmed =
      cleanBase.length > maxBaseLen ? cleanBase.substring(0, maxBaseLen) : cleanBase;
  final result = '$trimmed$suffix';
  return result.length < 3 ? '${result}p' : result;
}

class Validators {
  Validators._();

  static final _usernameRe = RegExp(r'^[a-z0-9]{3,15}$');

  // ── Username ───────────────────────────────────────────────────────────────

  /// Normalises input to lowercase and trims surrounding whitespace (SRS FR-02).
  static String normaliseUsername(String raw) => raw.toLowerCase().trim();

  /// Strips all whitespace and lowercases input for username fields.
  static String sanitizeUsernameInput(String raw) =>
      raw.toLowerCase().replaceAll(RegExp(r'\s+'), '');

  /// Returns null when valid, error message when invalid.
  /// Rejects empty/whitespace-only values and any leading, trailing, or internal spaces.
  static String? validateUsername(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return 'Username cannot be empty';
    }
    if (RegExp(r'\s').hasMatch(raw)) {
      return 'Username cannot contain spaces';
    }
    final v = raw.toLowerCase();
    if (!_usernameRe.hasMatch(v)) {
      return 'Username must be 3–15 characters (a–z, 0–9 only)';
    }
    return null;
  }
}
