import 'package:flutter_test/flutter_test.dart';
import 'package:popmates/data/models/movie.dart';
import 'package:popmates/data/tmdb/search_filter_helper.dart';

void main() {
  final sampleMovies = [
    const Movie(id: 1, title: 'Dune', voteAverage: 8.5, genreIds: [878, 12]),
    const Movie(id: 2, title: 'Toy Story', voteAverage: 8.0, genreIds: [16, 35]),
    const Movie(id: 3, title: 'Hangover', voteAverage: 7.7, genreIds: [35]),
    const Movie(id: 4, title: 'Interstellar', voteAverage: 8.7, genreIds: [878]),
    const Movie(id: 5, title: 'Inside Out', voteAverage: 8.1, genreIds: [16]),
  ];

  group('SearchFilterHelper.filterByGenre', () {
    test('returns all movies when genre is null (All)', () {
      final res = SearchFilterHelper.filterByGenre(sampleMovies, null);
      expect(res.length, 5);
    });

    test('filters Sci-Fi (878) correctly', () {
      final res = SearchFilterHelper.filterByGenre(sampleMovies, 878);
      expect(res.map((m) => m.id), [1, 4]);
    });

    test('filters Animation (16) correctly', () {
      final res = SearchFilterHelper.filterByGenre(sampleMovies, 16);
      expect(res.map((m) => m.id), [2, 5]);
    });

    test('filters Comedy (35) correctly', () {
      final res = SearchFilterHelper.filterByGenre(sampleMovies, 35);
      expect(res.map((m) => m.id), [2, 3]);
    });

    test('returns empty list when no movie matches', () {
      final res = SearchFilterHelper.filterByGenre(sampleMovies, 999);
      expect(res, isEmpty);
    });
  });

  group('SearchFilterHelper.fetchAndFilter (SRS FR-07)', () {
    test('stops on page 1 if >= 10 results accumulated', () async {
      final page1 = List.generate(
        15,
        (i) => Movie(id: i + 1, title: 'Movie $i', voteAverage: 7.0, genreIds: const [878]),
      );

      final result = await SearchFilterHelper.fetchAndFilter(
        targetGenreId: 878,
        minResults: 10,
        maxPages: 3,
        fetchPage: (page) async {
          if (page == 1) return page1;
          throw Exception('Should not fetch beyond page 1');
        },
      );

      expect(result.pagesFetched, 1);
      expect(result.movies.length, 15);
    });

    test('fetches page 2 when page 1 has < 10 filtered results', () async {
      // Page 1 has only 6 Sci-Fi movies
      final page1 = [
        ...List.generate(6, (i) => Movie(id: i + 1, title: 'SciFi $i', voteAverage: 7.0, genreIds: const [878])),
        ...List.generate(14, (i) => Movie(id: i + 50, title: 'Other $i', voteAverage: 6.0, genreIds: const [18])),
      ];
      // Page 2 has 5 more Sci-Fi movies -> total 11 >= 10
      final page2 = List.generate(
        5,
        (i) => Movie(id: i + 10, title: 'SciFi P2 $i', voteAverage: 7.5, genreIds: const [878]),
      );

      int callCount = 0;
      final result = await SearchFilterHelper.fetchAndFilter(
        targetGenreId: 878,
        minResults: 10,
        maxPages: 3,
        fetchPage: (page) async {
          callCount++;
          if (page == 1) return page1;
          if (page == 2) return page2;
          return [];
        },
      );

      expect(callCount, 2);
      expect(result.pagesFetched, 2);
      expect(result.movies.length, 11);
    });

    test('stops at max 3 pages even if filtered results < 10', () async {
      // Each page has only 2 matching movies
      final result = await SearchFilterHelper.fetchAndFilter(
        targetGenreId: 878,
        minResults: 10,
        maxPages: 3,
        fetchPage: (page) async {
          return [
            Movie(id: page * 10 + 1, title: 'M1', voteAverage: 7.0, genreIds: const [878]),
            Movie(id: page * 10 + 2, title: 'M2', voteAverage: 7.0, genreIds: const [878]),
          ];
        },
      );

      expect(result.pagesFetched, 3);
      expect(result.movies.length, 6); // 2 per page * 3 pages
    });

    test('deduplicates movies across pages', () async {
      final page1 = [const Movie(id: 1, title: 'M1', voteAverage: 7.0, genreIds: [878])];
      final page2 = [
        const Movie(id: 1, title: 'M1 (duplicate)', voteAverage: 7.0, genreIds: [878]),
        const Movie(id: 2, title: 'M2', voteAverage: 7.0, genreIds: [878]),
      ];

      final result = await SearchFilterHelper.fetchAndFilter(
        targetGenreId: 878,
        minResults: 10,
        maxPages: 2,
        fetchPage: (page) async => page == 1 ? page1 : page2,
      );

      expect(result.movies.length, 2);
      expect(result.movies.map((m) => m.id), [1, 2]);
    });
  });
}
