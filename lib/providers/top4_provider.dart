import 'package:flutter/foundation.dart';
import '../data/models/movie.dart';
import '../data/supabase/top4_repository.dart';

/// Provider for managing user's Top 4 favorite movies.
class Top4Provider extends ChangeNotifier {
  Top4Provider({Top4Repository? top4Repository})
      : _top4Repository = top4Repository;

  final Top4Repository? _top4Repository;
  Top4Repository get repository => _top4Repository ?? Top4Repository();

  /// 4 permanent slots (index 0..3 corresponds to slot 1..4)
  List<Movie?> _slots = List<Movie?>.filled(4, null);
  List<Movie?> get slots => _slots;

  /// Slots being edited during Edit Mode
  List<Movie?> _editSlots = List<Movie?>.filled(4, null);
  List<Movie?> get editSlots => _editSlots;

  /// Visible slots depending on whether in edit mode
  List<Movie?> get currentSlots => _isEditMode ? _editSlots : _slots;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  bool _isEditMode = false;
  bool get isEditMode => _isEditMode;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool get isEmpty => _slots.every((m) => m == null);
  bool get isEditEmpty => _editSlots.every((m) => m == null);

  /// Loads Top 4 items from Supabase.
  Future<void> loadTop4() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final items = await repository.getTop4();
      final newSlots = List<Movie?>.filled(4, null);
      for (final item in items) {
        if (item.slot >= 1 && item.slot <= 4) {
          newSlots[item.slot - 1] = item.movie ??
              Movie(
                id: item.movieId,
                title: 'Unknown Film',
                voteAverage: 0.0,
              );
        }
      }
      _slots = newSlots;
      _isLoading = false;
    } catch (e) {
      _errorMessage = 'Please check your internet connection and try again.';
      _isLoading = false;
    }
    notifyListeners();
  }

  /// Sets slots directly (convenient for testing or initial state).
  void setInitialSlots(List<Movie?> initial) {
    assert(initial.length == 4, 'Must provide exactly 4 slots');
    _slots = List.from(initial);
    _editSlots = List.from(initial);
    notifyListeners();
  }

  /// Enters Edit Mode (copies `_slots` into `_editSlots`).
  void enterEditMode() {
    _editSlots = List.from(_slots);
    _isEditMode = true;
    _errorMessage = null;
    notifyListeners();
  }

  /// Cancels Edit Mode (discards changes).
  void cancelEditMode() {
    _editSlots = List.from(_slots);
    _isEditMode = false;
    notifyListeners();
  }

  /// Checks if a movie is already present in any of the Top 4 slots.
  bool isMovieInTop4(int movieId, {int? ignoreSlotIndex}) {
    final targetList = _isEditMode ? _editSlots : _slots;
    for (int i = 0; i < targetList.length; i++) {
      if (ignoreSlotIndex != null && i == ignoreSlotIndex) continue;
      if (targetList[i]?.id == movieId) return true;
    }
    return false;
  }

  /// Assigns a movie to a slot during edit mode.
  /// Returns `false` if the movie is already present in another slot.
  bool setSlot(int slotIndex, Movie movie) {
    if (slotIndex < 0 || slotIndex >= 4) return false;

    // Check duplicate
    if (isMovieInTop4(movie.id, ignoreSlotIndex: slotIndex)) {
      return false;
    }

    _editSlots[slotIndex] = movie;
    notifyListeners();
    return true;
  }

  /// Clears a slot in edit mode.
  void clearSlot(int slotIndex) {
    if (slotIndex < 0 || slotIndex >= 4) return;
    _editSlots[slotIndex] = null;
    notifyListeners();
  }

  /// Reorders slots during drag & drop.
  void reorderSlots(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= 4 || newIndex < 0 || newIndex > 4) return;

    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final item = _editSlots.removeAt(oldIndex);
    _editSlots.insert(newIndex, item);
    notifyListeners();
  }

  /// Saves the edit slots to Supabase.
  Future<bool> saveChanges() async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await repository.saveTop4(_editSlots);
      _slots = List.from(_editSlots);
      _isEditMode = false;
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to save. Please try again.';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  /// Clears user-specific state on logout.
  void reset() {
    _slots = List<Movie?>.filled(4, null);
    _editSlots = List<Movie?>.filled(4, null);
    _isLoading = false;
    _isSaving = false;
    _isEditMode = false;
    _errorMessage = null;
    notifyListeners();
  }
}
