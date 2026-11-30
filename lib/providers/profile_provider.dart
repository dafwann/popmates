import 'package:flutter/foundation.dart';

import '../data/models/profile.dart';
import '../data/supabase/profile_repository.dart';
import '../data/supabase/review_repository.dart';

/// Provider for user profile details, watched & reviews statistics, and sign out (FR-35).
class ProfileProvider extends ChangeNotifier {
  ProfileProvider({
    required ProfileRepository profileRepository,
    required ReviewRepository reviewRepository,
  })  : _profileRepo = profileRepository,
        _reviewRepo = reviewRepository;

  final ProfileRepository _profileRepo;
  final ReviewRepository _reviewRepo;

  Profile? _profile;
  Profile? get profile => _profile;

  int _watchedCount = 0;
  int get watchedCount => _watchedCount;

  int _reviewsCount = 0;
  int get reviewsCount => _reviewsCount;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  bool _isLoggingOut = false;
  bool get isLoggingOut => _isLoggingOut;

  /// Loads profile and statistics.
  Future<void> refreshProfile() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _profileRepo.fetchCurrentProfile(),
        _reviewRepo.fetchUserStats(),
      ]);

      _profile = results[0] as Profile?;
      final stats = results[1] as ({int watched, int reviews});
      _watchedCount = stats.watched;
      _reviewsCount = stats.reviews;
      _error = null;
    } catch (e) {
      _error = 'Failed to load profile. Please try again.';
      debugPrint('ProfileProvider.refreshProfile error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Signs the user out.
  Future<bool> signOut() async {
    _isLoggingOut = true;
    notifyListeners();

    try {
      await _profileRepo.signOut();
      return true;
    } catch (e) {
      debugPrint('ProfileProvider.signOut error: $e');
      return false;
    } finally {
      _isLoggingOut = false;
      notifyListeners();
    }
  }

  /// Clears user-specific state on logout.
  void reset() {
    _profile = null;
    _watchedCount = 0;
    _reviewsCount = 0;
    _isLoading = false;
    _error = null;
    _isLoggingOut = false;
    notifyListeners();
  }
}
