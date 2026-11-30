import 'package:flutter/foundation.dart';
import '../core/config.dart';
import '../core/result/result.dart';
import '../data/models/bucket_item.dart';
import '../data/models/movie.dart';
import '../data/supabase/bucket_repository.dart';
import '../data/tmdb/tmdb_repository.dart';

/// Provider for managing Popcorn Bucket items (Want to watch list).
class BucketProvider extends ChangeNotifier {
  BucketProvider({
    BucketRepository? bucketRepository,
    TmdbRepository? tmdbRepository,
  })  : _bucketRepository = bucketRepository,
        _tmdbRepository = tmdbRepository;

  final BucketRepository? _bucketRepository;
  final TmdbRepository? _tmdbRepository;
  BucketRepository get repository => _bucketRepository ?? BucketRepository();
  TmdbRepository? get _tmdb =>
      _tmdbRepository ?? (AppConfig.tmdbToken.isNotEmpty ? TmdbRepository() : null);

  final Map<int, double> _ratingCache = {};

  List<BucketItem> _items = [];
  List<BucketItem> get items => _items;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  /// Loads the bucket items for the logged-in user.
  Future<void> loadBucket() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await repository.getBucketItems();
      _items = fetched.map((item) {
        final m = item.movie;
        if (m != null && m.voteAverage <= 0 && _ratingCache.containsKey(m.id)) {
          return BucketItem(
            userId: item.userId,
            movieId: item.movieId,
            addedAt: item.addedAt,
            movie: Movie(
              id: m.id,
              title: m.title,
              posterPath: m.posterPath,
              releaseDate: m.releaseDate,
              voteAverage: _ratingCache[m.id]!,
              genreIds: m.genreIds,
            ),
          );
        }
        return item;
      }).toList();
      _isLoading = false;
      notifyListeners();

      await _enrichMissingRatings();
    } catch (e) {
      _errorMessage = 'Please check your internet connection and try again.';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _enrichMissingRatings() async {
    final tmdb = _tmdb;
    if (tmdb == null) return;

    final missingIds = _items
        .where((i) => i.movie != null && i.movie!.voteAverage <= 0)
        .map((i) => i.movie!.id)
        .toSet();
    if (missingIds.isEmpty) return;

    await Future.wait(
      missingIds.map((id) async {
        try {
          final res = await tmdb.getMovieDetails(id);
          res.fold(
            (details) {
              if (details.voteAverage > 0) {
                _ratingCache[id] = details.voteAverage;
              }
            },
            (_) {},
          );
        } catch (_) {}
      }),
    );

    if (_ratingCache.isEmpty) return;
    var updated = false;
    _items = _items.map((item) {
      final m = item.movie;
      if (m != null && m.voteAverage <= 0 && _ratingCache.containsKey(m.id)) {
        updated = true;
        return BucketItem(
          userId: item.userId,
          movieId: item.movieId,
          addedAt: item.addedAt,
          movie: Movie(
            id: m.id,
            title: m.title,
            posterPath: m.posterPath,
            releaseDate: m.releaseDate,
            voteAverage: _ratingCache[m.id]!,
            genreIds: m.genreIds,
          ),
        );
      }
      return item;
    }).toList();

    if (updated) {
      notifyListeners();
    }
  }

  /// Adds a movie to the bucket.
  Future<bool> addToBucket(Movie movie) async {
    try {
      await repository.addToBucket(movie);
      await loadBucket();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Removes a movie from the bucket.
  Future<bool> removeFromBucket(int movieId) async {
    try {
      await repository.removeFromBucket(movieId);
      _items.removeWhere((item) => item.movieId == movieId);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Checks if a movie is currently in the loaded bucket list.
  bool containsMovie(int movieId) {
    return _items.any((item) => item.movieId == movieId);
  }

  /// Clears user-specific state on logout.
  void reset() {
    _items = [];
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }
}
