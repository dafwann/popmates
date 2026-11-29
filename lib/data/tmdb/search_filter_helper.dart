import '../models/movie.dart';

/// Pure functions for filtering search results on the client side (SRS FR-07).
class SearchFilterHelper {
  SearchFilterHelper._();

  /// Filters a list of [movies] by [targetGenreId].
  /// If [targetGenreId] is null (All), returns the unmodified list.
  static List<Movie> filterByGenre(List<Movie> movies, int? targetGenreId) {
    if (targetGenreId == null) return List.unmodifiable(movies);
    return movies.where((m) => m.genreIds.contains(targetGenreId)).toList();
  }

  /// Automatically paginates through up to [maxPages] (default 3) until at least
  /// [minResults] (default 10) matching movies are accumulated.
  ///
  /// [fetchPage] should take page number and return the raw list of movies from that page.
  static Future<SearchResult> fetchAndFilter({
    required Future<List<Movie>> Function(int page) fetchPage,
    required int? targetGenreId,
    int minResults = 10,
    int maxPages = 3,
  }) async {
    final accumulated = <Movie>[];
    final seenIds = <int>{};
    int pagesFetched = 0;

    for (int page = 1; page <= maxPages; page++) {
      pagesFetched = page;
      final rawMovies = await fetchPage(page);
      if (rawMovies.isEmpty) break;

      final filtered = filterByGenre(rawMovies, targetGenreId);
      for (final m in filtered) {
        if (seenIds.add(m.id)) {
          accumulated.add(m);
        }
      }

      if (accumulated.length >= minResults) {
        break;
      }
    }

    return SearchResult(
      movies: accumulated,
      pagesFetched: pagesFetched,
    );
  }
}

class SearchResult {
  const SearchResult({
    required this.movies,
    required this.pagesFetched,
  });

  final List<Movie> movies;
  final int pagesFetched;
}
