import 'package:flutter/foundation.dart';
import '../data/models/bucket_item.dart';
import '../data/models/movie.dart';
import '../data/supabase/bucket_repository.dart';

/// Provider for managing Popcorn Bucket items (Want to watch list).
class BucketProvider extends ChangeNotifier {
  BucketProvider({BucketRepository? bucketRepository})
      : _bucketRepository = bucketRepository;

  final BucketRepository? _bucketRepository;
  BucketRepository get repository => _bucketRepository ?? BucketRepository();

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
      _items = await repository.getBucketItems();
      _isLoading = false;
    } catch (e) {
      _errorMessage = 'Periksa koneksi internet lalu coba lagi.';
      _isLoading = false;
    }
    notifyListeners();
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
