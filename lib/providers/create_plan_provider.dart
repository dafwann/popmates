import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/date_utils.dart';
import '../core/result/result.dart';
import '../data/models/movie.dart';
import '../data/models/profile.dart';
import '../data/supabase/plan_repository.dart';

/// Provider for managing Create Plan form state and business logic (FR-17..FR-20).
class CreatePlanProvider extends ChangeNotifier {
  CreatePlanProvider({
    required PlanRepository planRepository,
    String? currentUserId,
    String? currentUsername,
  })  : _planRepository = planRepository,
        _currentUserId = currentUserId,
        _currentUsername = currentUsername;

  final PlanRepository _planRepository;
  String? _currentUserId;
  String? _currentUsername;

  // Form State
  Movie? _movie;
  String _planType = 'group'; // 'group' (default) | 'personal'
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String _location = 'Cineplex Central';
  String _note = '';

  // Tag Mates State
  final List<Profile> _taggedMates = [];
  String _mateQuery = '';
  Profile? _searchResult;
  bool _isSearchingMate = false;
  String? _mateError;
  Timer? _debounceTimer;

  // Save State
  bool _isSaving = false;
  String? _saveError;

  // Getters
  Movie? get movie => _movie;
  String get planType => _planType;
  bool get isGroup => _planType == 'group';
  bool get isPersonal => _planType == 'personal';
  DateTime? get selectedDate => _selectedDate;
  TimeOfDay? get selectedTime => _selectedTime;
  String get location => _location;
  String get note => _note;

  List<Profile> get taggedMates => List.unmodifiable(_taggedMates);
  String get mateQuery => _mateQuery;
  Profile? get searchResult => _searchResult;
  bool get isSearchingMate => _isSearchingMate;
  String? get mateError => _mateError;

  bool get isSaving => _isSaving;
  String? get saveError => _saveError;

  String? get currentUsername {
    if (_currentUsername != null && _currentUsername!.isNotEmpty) {
      return _currentUsername;
    }
    try {
      final user = Supabase.instance.client.auth.currentUser;
      return user?.userMetadata?['username'] as String?;
    } catch (_) {
      return null;
    }
  }

  String? get currentUserId {
    if (_currentUserId != null && _currentUserId!.isNotEmpty) {
      return _currentUserId;
    }
    try {
      final user = Supabase.instance.client.auth.currentUser;
      return user?.id;
    } catch (_) {
      return null;
    }
  }

  void setCurrentUser({String? id, String? username}) {
    _currentUserId = id;
    _currentUsername = username;
  }

  /// Initialize state, optionally with pre-selected movie (from Bucket, FR-14 / 08b).
  void init({Movie? initialMovie}) {
    if (initialMovie != null) {
      _movie = initialMovie;
    }
    _saveError = null;
    _mateError = null;
    _searchResult = null;
  }

  void setMovie(Movie? movie) {
    _movie = movie;
    notifyListeners();
  }

  void setPlanType(String type) {
    final normalized = type.toLowerCase();
    if (_planType != normalized) {
      _planType = normalized;
      _mateError = null;
      _searchResult = null;
      _mateQuery = '';
      notifyListeners();
    }
  }

  void setDate(DateTime date) {
    _selectedDate = date;
    notifyListeners();
  }

  void setTime(TimeOfDay time) {
    _selectedTime = time;
    notifyListeners();
  }

  void setLocation(String loc) {
    _location = loc;
    notifyListeners();
  }

  void setNote(String note) {
    _note = note;
    notifyListeners();
  }

  /// Checks if the combined selected date and time is in the past (08o).
  bool get isPastDateTime {
    if (_selectedDate == null || _selectedTime == null) return false;
    final scheduled = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );
    return scheduled.isBefore(DateTime.now());
  }

  /// Validates all required form constraints (FR-17, FR-19):
  /// - MOVIE != null
  /// - DATE != null
  /// - TIME != null
  /// - NOT in the past
  /// - If Group: taggedMates.isNotEmpty (min. 1 mate)
  bool get isFormValid {
    if (_movie == null) return false;
    if (_selectedDate == null || _selectedTime == null) return false;
    if (isPastDateTime) return false;
    if (isGroup && _taggedMates.isEmpty) return false;
    return true;
  }

  // ─── Tag Mates Logic (FR-19 / frames 08h..08n) ──────────────────────────────

  /// Handles typing in the username field with debounce (FR-19).
  void onMateQueryChanged(String query) {
    _mateQuery = query;
    _searchResult = null;
    _mateError = null;

    _debounceTimer?.cancel();

    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      _isSearchingMate = false;
      notifyListeners();
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      executeMateSearch(trimmed);
    });
  }

  /// Executes exact username search and applies validation rules (08j, 08l, 08m, 08n).
  Future<void> executeMateSearch(String rawQuery) async {
    _mateQuery = rawQuery;
    final lower = rawQuery.trim().toLowerCase();
    if (lower.isEmpty) {
      _searchResult = null;
      _mateError = null;
      _isSearchingMate = false;
      notifyListeners();
      return;
    }

    // Rule 1: Cannot add own username (08m)
    final myUsername = currentUsername?.toLowerCase();
    if (myUsername != null && myUsername.isNotEmpty && lower == myUsername) {
      _searchResult = null;
      _mateError = 'Kamu tidak bisa menambahkan dirimu sendiri';
      _isSearchingMate = false;
      notifyListeners();
      return;
    }

    // Rule 2: Cannot add duplicate mate (08n)
    if (_taggedMates.any((m) => m.username.toLowerCase() == lower)) {
      _searchResult = null;
      _mateError = '@$lower sudah ditambahkan';
      _isSearchingMate = false;
      notifyListeners();
      return;
    }

    _isSearchingMate = true;
    _mateError = null;
    _searchResult = null;
    notifyListeners();

    try {
      final profile = await _planRepository.findProfile(lower);

      // Check again if query changed during async call
      if (_mateQuery.trim().toLowerCase() != lower) return;

      if (profile != null) {
        // Double check against self ID if returned
        final myId = currentUserId;
        if (myId != null && profile.id == myId) {
          _mateError = 'Kamu tidak bisa menambahkan dirimu sendiri';
          _searchResult = null;
        } else if (_taggedMates.any((m) => m.id == profile.id)) {
          _mateError = '@${profile.username} sudah ditambahkan';
          _searchResult = null;
        } else {
          // Exact match found (08j)
          _searchResult = profile;
          _mateError = null;
        }
      } else {
        // Username not found (08l)
        _mateError = 'Username "$lower" tidak ditemukan';
        _searchResult = null;
      }
    } catch (_) {
      _mateError = 'Gagal mencari username. Coba lagi.';
      _searchResult = null;
    } finally {
      _isSearchingMate = false;
      notifyListeners();
    }
  }

  /// Tapping the search result chip adds it as a tagged mate (08j -> 08k).
  void addSearchResultMate() {
    if (_searchResult == null) return;
    final mate = _searchResult!;

    if (!_taggedMates.any((m) => m.id == mate.id)) {
      _taggedMates.add(mate);
    }

    _searchResult = null;
    _mateQuery = '';
    _mateError = null;
    notifyListeners();
  }

  /// Removes a mate chip (08k).
  void removeMate(String mateId) {
    _taggedMates.removeWhere((m) => m.id == mateId);
    notifyListeners();
  }

  /// Clears mate search input and state.
  void clearMateSearch() {
    _debounceTimer?.cancel();
    _mateQuery = '';
    _searchResult = null;
    _mateError = null;
    _isSearchingMate = false;
    notifyListeners();
  }

  // ─── Save Plan (FR-20 / 08p, 08q, 07l) ──────────────────────────────────────

  /// Saves the plan via RPC `create_plan`. Returns true on success.
  Future<bool> savePlan() async {
    if (!isFormValid || _movie == null || _selectedDate == null || _selectedTime == null) {
      return false;
    }

    _isSaving = true;
    _saveError = null;
    notifyListeners();

    final scheduledUtc = AppDateUtils.combineLocalHourMinuteToUtc(
      _selectedDate!,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    final mateUuids = isGroup ? _taggedMates.map((m) => m.id).toList() : <String>[];

    final result = await _planRepository.createPlan(
      movie: _movie!,
      type: _planType,
      startAt: scheduledUtc,
      location: _location,
      note: _note,
      mates: mateUuids,
    );

    _isSaving = false;

    return result.fold(
      (planId) {
        _saveError = null;
        notifyListeners();
        return true;
      },
      (errorMessage) {
        _saveError = errorMessage;
        notifyListeners();
        return false;
      },
    );
  }

  /// Clears user-specific state and form on logout.
  void reset() {
    _debounceTimer?.cancel();
    _currentUserId = null;
    _currentUsername = null;
    _movie = null;
    _planType = 'group';
    _selectedDate = null;
    _selectedTime = null;
    _location = 'Cineplex Central';
    _note = '';
    _taggedMates.clear();
    _mateQuery = '';
    _searchResult = null;
    _isSearchingMate = false;
    _mateError = null;
    _isSaving = false;
    _saveError = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
