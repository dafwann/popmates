import 'package:flutter/foundation.dart';
import '../core/result/result.dart';
import '../data/models/movie.dart';
import '../data/tmdb/genre_mapping.dart';
import '../data/tmdb/tmdb_repository.dart';

class DiscoverProvider extends ChangeNotifier {
  DiscoverProvider({required TmdbRepository tmdbRepository})
      : _tmdb = tmdbRepository;

  final TmdbRepository _tmdb;

  // ── Trending section ────────────────────────────────────────────────────────
  List<Movie> _trendingMovies = [];
  List<Movie> get trendingMovies => _trendingMovies;

  bool _isLoadingTrending = false;
  bool get isLoadingTrending => _isLoadingTrending;

  String? _trendingError;
  String? get trendingError => _trendingError;

  // ── Pick a vibe section ─────────────────────────────────────────────────────
  final Set<VibeChip> _activeVibes = {};
  Set<VibeChip> get activeVibes => Set.unmodifiable(_activeVibes);

  List<Movie> _vibeMovies = [];
  List<Movie> get vibeMovies => _vibeMovies;

  bool _isLoadingVibes = false;
  bool get isLoadingVibes => _isLoadingVibes;

  String? _vibeError;
  String? get vibeError => _vibeError;

  /// Current display movies in Now Popping:
  /// returns vibeMovies if any vibe is active, otherwise trendingMovies.
  List<Movie> get currentMovies =>
      _activeVibes.isEmpty ? _trendingMovies : _vibeMovies;

  bool get isLoadingCurrent =>
      _activeVibes.isEmpty ? _isLoadingTrending : _isLoadingVibes;

  String? get currentError =>
      _activeVibes.isEmpty ? _trendingError : _vibeError;

  String get currentSectionTitle =>
      VibeGenreHelper.getSectionTitle(_activeVibes);

  // ── Can't decide section ────────────────────────────────────────────────────
  Movie? _cantDecideMovie;
  Movie? get cantDecideMovie => _cantDecideMovie;

  bool _isLoadingCantDecide = false;
  bool get isLoadingCantDecide => _isLoadingCantDecide;

  String? _cantDecideError;
  String? get cantDecideError => _cantDecideError;

  // ── See all pagination ──────────────────────────────────────────────────────
  final List<Movie> _seeAllMovies = [];
  List<Movie> get seeAllMovies => List.unmodifiable(_seeAllMovies);

  int _seeAllPage = 1;
  bool _hasMoreSeeAll = true;
  bool get hasMoreSeeAll => _hasMoreSeeAll;

  bool _isLoadingSeeAll = false;
  bool get isLoadingSeeAll => _isLoadingSeeAll;

  bool _isLoadingMoreSeeAll = false;
  bool get isLoadingMoreSeeAll => _isLoadingMoreSeeAll;

  String? _seeAllError;
  String? get seeAllError => _seeAllError;

  // ── Actions ─────────────────────────────────────────────────────────────────

  /// Loads the initial trending list
  Future<void> loadTrending() async {
    _isLoadingTrending = true;
    _trendingError = null;
    notifyListeners();

    final result = await _tmdb.getTrendingMovies(page: 1);
    result.fold(
      (movies) {
        _trendingMovies = movies;
        _isLoadingTrending = false;
      },
      (err) {
        _trendingError = err;
        _isLoadingTrending = false;
      },
    );
    notifyListeners();
  }

  /// Toggles a vibe chip. If none are active, returns to trending.
  Future<void> toggleVibe(VibeChip vibe) async {
    if (_activeVibes.contains(vibe)) {
      _activeVibes.remove(vibe);
    } else {
      _activeVibes.add(vibe);
    }

    if (_activeVibes.isEmpty) {
      _vibeMovies = [];
      _vibeError = null;
      notifyListeners();
      return;
    }

    _isLoadingVibes = true;
    _vibeError = null;
    notifyListeners();

    final param = VibeGenreHelper.buildWithGenresParam(_activeVibes);
    final result = await _tmdb.discoverByGenres(withGenres: param, page: 1);

    result.fold(
      (movies) {
        _vibeMovies = movies;
        _isLoadingVibes = false;
      },
      (err) {
        _vibeError = err;
        _isLoadingVibes = false;
      },
    );
    notifyListeners();
  }

  /// Selects 1 random movie (with active vibes if any, or general discover)
  Future<void> loadCantDecide() async {
    _isLoadingCantDecide = true;
    _cantDecideError = null;
    notifyListeners();

    final genresParam = _activeVibes.isNotEmpty
        ? VibeGenreHelper.buildWithGenresParam(_activeVibes)
        : null;

    final result = await _tmdb.getRandomMovie(withGenres: genresParam);
    result.fold(
      (movie) {
        _cantDecideMovie = movie;
        _isLoadingCantDecide = false;
      },
      (err) {
        _cantDecideError = err;
        _isLoadingCantDecide = false;
      },
    );
    notifyListeners();
  }

  /// Initializes See All page
  Future<void> initSeeAll() async {
    _seeAllMovies.clear();
    _seeAllPage = 1;
    _hasMoreSeeAll = true;
    _isLoadingSeeAll = true;
    _seeAllError = null;
    notifyListeners();

    final result = _activeVibes.isNotEmpty
        ? await _tmdb.discoverByGenres(
            withGenres: VibeGenreHelper.buildWithGenresParam(_activeVibes),
            page: 1,
          )
        : await _tmdb.getTrendingMovies(page: 1);

    result.fold(
      (movies) {
        _seeAllMovies.addAll(movies);
        _hasMoreSeeAll = movies.isNotEmpty;
        _isLoadingSeeAll = false;
      },
      (err) {
        _seeAllError = err;
        _isLoadingSeeAll = false;
      },
    );
    notifyListeners();
  }

  /// Infinite scroll pagination for See All
  Future<void> loadMoreSeeAll() async {
    if (_isLoadingMoreSeeAll || !_hasMoreSeeAll) return;

    _isLoadingMoreSeeAll = true;
    notifyListeners();

    final nextPage = _seeAllPage + 1;
    final result = _activeVibes.isNotEmpty
        ? await _tmdb.discoverByGenres(
            withGenres: VibeGenreHelper.buildWithGenresParam(_activeVibes),
            page: nextPage,
          )
        : await _tmdb.getTrendingMovies(page: nextPage);

    result.fold(
      (movies) {
        if (movies.isEmpty) {
          _hasMoreSeeAll = false;
        } else {
          _seeAllMovies.addAll(movies);
          _seeAllPage = nextPage;
        }
        _isLoadingMoreSeeAll = false;
      },
      (err) {
        _isLoadingMoreSeeAll = false;
      },
    );
    notifyListeners();
  }
}
