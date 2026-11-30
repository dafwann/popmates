import 'package:flutter/foundation.dart';
import '../core/result/result.dart';
import '../data/models/movie.dart';
import '../data/supabase/bucket_repository.dart';
import '../data/supabase/review_repository.dart';
import '../data/tmdb/tmdb_repository.dart';

class MovieDetailsProvider extends ChangeNotifier {
  MovieDetailsProvider({
    required TmdbRepository tmdbRepository,
    BucketRepository? bucketRepository,
    ReviewRepository? reviewRepository,
  })  : _tmdb = tmdbRepository,
        _bucketRepository = bucketRepository,
        _reviewRepository = reviewRepository;

  final TmdbRepository _tmdb;
  final BucketRepository? _bucketRepository;
  final ReviewRepository? _reviewRepository;

  MovieDetails? _details;
  MovieDetails? get details => _details;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  bool _isSavingPlanToWatch = false;
  bool get isSavingPlanToWatch => _isSavingPlanToWatch;

  bool _isInBucket = false;
  bool get isInBucket => _isInBucket;

  String? _saveError;
  String? get saveError => _saveError;

  bool _hasReviewed = false;
  bool get hasReviewed => _hasReviewed;

  Future<void> loadDetails(int movieId) async {
    _isLoading = true;
    _error = null;
    _saveError = null;
    notifyListeners();

    // Check bucket status if repository is present
    if (_bucketRepository != null) {
      try {
        _isInBucket = await _bucketRepository.isInBucket(movieId);
      } catch (_) {
        // Keep previous or false on error
      }
    }

    // Check solo review status if repository is present
    if (_reviewRepository != null) {
      try {
        _hasReviewed = await _reviewRepository.hasUserReviewedSolo(movieId);
      } catch (_) {
        // Keep previous or false on error
      }
    }

    final result = await _tmdb.getMovieDetails(movieId);
    result.fold(
      (details) {
        _details = details;
        _isLoading = false;
      },
      (err) {
        _error = err;
        _isLoading = false;
      },
    );
    notifyListeners();
  }

  /// Adds film to Want to Watch bucket (SRS FR-12).
  Future<bool> planToWatch({Future<bool> Function(Movie movie)? onSave}) async {
    if (_details == null || _isSavingPlanToWatch) return false;

    _isSavingPlanToWatch = true;
    _saveError = null;
    notifyListeners();

    try {
      if (onSave != null) {
        final ok = await onSave(_details!.toMovie());
        if (!ok) throw Exception('Failed to save to Bucket');
      } else if (_bucketRepository != null) {
        await _bucketRepository.addToBucket(_details!.toMovie());
      } else {
        // Fallback delay if no repository connected
        await Future.delayed(const Duration(milliseconds: 400));
      }

      _isInBucket = true;
      _isSavingPlanToWatch = false;
      notifyListeners();
      return true;
    } catch (e) {
      _saveError = 'Failed to save. Please try again.';
      _isSavingPlanToWatch = false;
      notifyListeners();
      return false;
    }
  }

  void setReviewStatus({required bool reviewed}) {
    _hasReviewed = reviewed;
    notifyListeners();
  }

  Future<void> refreshReviewStatus() async {
    if (_details != null && _reviewRepository != null) {
      try {
        _hasReviewed = await _reviewRepository.hasUserReviewedSolo(_details!.id);
        notifyListeners();
      } catch (_) {}
    }
  }

  void setBucketStatus({required bool inBucket}) {
    _isInBucket = inBucket;
    notifyListeners();
  }

  /// Clears user-specific bucket/review flags on logout.
  void reset() {
    _isInBucket = false;
    _hasReviewed = false;
    _saveError = null;
    notifyListeners();
  }
}
