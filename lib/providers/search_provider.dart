import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/result/result.dart';
import '../data/models/movie.dart';
import '../data/tmdb/genre_mapping.dart';
import '../data/tmdb/search_filter_helper.dart';
import '../data/tmdb/tmdb_repository.dart';

class SearchProvider extends ChangeNotifier {
  SearchProvider({required TmdbRepository tmdbRepository})
      : _tmdb = tmdbRepository;

  final TmdbRepository _tmdb;
  Timer? _debounceTimer;
  int _searchRequestId = 0;

  String _query = '';
  String get query => _query;

  SearchGenreFilter _currentFilter = SearchGenreFilter.all;
  SearchGenreFilter get currentFilter => _currentFilter;

  List<Movie> _movies = [];
  List<Movie> get movies => List.unmodifiable(_movies);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  int _pagesFetched = 1;
  int get pagesFetched => _pagesFetched;

  String? _error;
  String? get error => _error;

  bool _hasSearched = false;
  bool get hasSearched => _hasSearched;

  void onQueryChanged(String newQuery) {
    _query = newQuery;
    _debounceTimer?.cancel();

    if (_query.trim().isEmpty) {
      _movies = [];
      _hasSearched = false;
      _isLoading = false;
      _error = null;
      notifyListeners();
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      executeSearch();
    });
  }

  void setFilter(SearchGenreFilter filter) {
    if (_currentFilter == filter) return;
    _currentFilter = filter;
    if (_query.trim().isNotEmpty) {
      executeSearch();
    } else {
      notifyListeners();
    }
  }

  void clearFilter() {
    setFilter(SearchGenreFilter.all);
  }

  Future<void> retry() async {
    if (_query.trim().isNotEmpty) {
      await executeSearch();
    }
  }

  Future<void> executeSearch() async {
    final trimmed = _query.trim();
    if (trimmed.isEmpty) return;

    final reqId = ++_searchRequestId;
    _isLoading = true;
    _error = null;
    _hasSearched = true;
    notifyListeners();

    try {
      final searchResult = await SearchFilterHelper.fetchAndFilter(
        targetGenreId: _currentFilter.genreId,
        minResults: 10,
        maxPages: 3,
        fetchPage: (page) async {
          final res = await _tmdb.searchMovies(query: trimmed, page: page);
          return res.fold(
            (list) => list,
            (err) => throw Exception(err),
          );
        },
      );

      if (reqId != _searchRequestId) return;
      _movies = searchResult.movies;
      _pagesFetched = searchResult.pagesFetched;
      _isLoading = false;
    } catch (e) {
      if (reqId != _searchRequestId) return;
      _error = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
    }

    notifyListeners();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
