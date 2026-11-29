import 'package:flutter/foundation.dart';
import '../core/result/result.dart';
import '../data/models/movie.dart';
import '../data/tmdb/tmdb_repository.dart';

class MovieDetailsProvider extends ChangeNotifier {
  MovieDetailsProvider({required TmdbRepository tmdbRepository})
      : _tmdb = tmdbRepository;

  final TmdbRepository _tmdb;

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
  /// In this phase, updates local state and provides hook for Supabase BucketRepository in Fase 4.
  Future<bool> planToWatch({Future<bool> Function(Movie movie)? onSave}) async {
    if (_details == null || _isSavingPlanToWatch) return false;

    _isSavingPlanToWatch = true;
    _saveError = null;
    notifyListeners();

    try {
      if (onSave != null) {
        final ok = await onSave(_details!.toMovie());
        if (!ok) throw Exception('Gagal menyimpan ke Bucket');
      } else {
        // Simulate local network delay if no repository connected yet
        await Future.delayed(const Duration(milliseconds: 600));
      }

      _isInBucket = true;
      _isSavingPlanToWatch = false;
      notifyListeners();
      return true;
    } catch (e) {
      _saveError = 'Gagal menyimpan ke Bucket. Silakan coba lagi.';
      _isSavingPlanToWatch = false;
      notifyListeners();
      return false;
    }
  }

  void setReviewStatus({required bool reviewed}) {
    _hasReviewed = reviewed;
    notifyListeners();
  }

  void setBucketStatus({required bool inBucket}) {
    _isInBucket = inBucket;
    notifyListeners();
  }
}
