import 'package:flutter_test/flutter_test.dart';
import 'package:popmates/data/models/movie.dart';

void main() {
  group('Movie.fromJson parsing', () {
    test('parses full TMDB movie object correctly', () {
      final json = {
        'id': 693134,
        'title': 'Dune: Part Two',
        'poster_path': '/1pdfLvkbY9ohJlCjQH2CZjjYVvJ.jpg',
        'release_date': '2024-02-27',
        'vote_average': 8.7,
        'genre_ids': [878, 12],
      };

      final movie = Movie.fromJson(json);
      expect(movie.id, 693134);
      expect(movie.title, 'Dune: Part Two');
      expect(movie.releaseYear, '2024');
      expect(movie.voteAverage, 8.7);
      expect(movie.genreIds, [878, 12]);
      expect(
        movie.posterUrl,
        'https://image.tmdb.org/t/p/w342/1pdfLvkbY9ohJlCjQH2CZjjYVvJ.jpg',
      );
    });

    test('handles missing or null poster_path', () {
      final json = {
        'id': 123,
        'title': 'No Poster Movie',
        'vote_average': 0.0,
      };

      final movie = Movie.fromJson(json);
      expect(movie.posterUrl, isNull);
      expect(movie.releaseYear, '');
      expect(movie.voteAverage, 0.0);
    });

    test('retains vote_average 0.0 as valid rating (SRS Table 5)', () {
      final json = {
        'id': 456,
        'title': 'Upcoming Unrated Movie',
        'vote_average': 0.0,
      };

      final movie = Movie.fromJson(json);
      expect(movie.voteAverage, 0.0);
    });
  });

  group('MovieDetails.fromJson parsing', () {
    test('parses details, director from crew, and top 5 actors from cast', () {
      final json = {
        'id': 693134,
        'title': 'Dune: Part Two',
        'poster_path': '/poster.jpg',
        'backdrop_path': '/backdrop.jpg',
        'release_date': '2024-02-27',
        'vote_average': 8.7,
        'runtime': 166, // 2h 46m
        'overview': 'Paul Atreides unites with Chani...',
        'genres': [
          {'id': 878, 'name': 'Science Fiction'},
          {'id': 12, 'name': 'Adventure'},
        ],
        'credits': {
          'crew': [
            {'job': 'Producer', 'name': 'Mary Parent'},
            {'job': 'Director', 'name': 'Denis Villeneuve'},
            {'job': 'Writer', 'name': 'Jon Spaihts'},
          ],
          'cast': [
            {'name': 'Timothée Chalamet'},
            {'name': 'Zendaya'},
            {'name': 'Rebecca Ferguson'},
            {'name': 'Javier Bardem'},
            {'name': 'Josh Brolin'},
            {'name': 'Austin Butler'}, // 6th actor, should be excluded
          ],
        },
      };

      final details = MovieDetails.fromJson(json);
      expect(details.id, 693134);
      expect(details.title, 'Dune: Part Two');
      expect(details.formattedDuration, '2h 46m');
      expect(details.releaseYear, '2024');
      expect(details.director, 'Denis Villeneuve');
      expect(details.genres, ['Science Fiction', 'Adventure']);
      expect(details.topActors.length, 5);
      expect(details.topActors.first, 'Timothée Chalamet');
      expect(details.topActors.last, 'Josh Brolin');
    });

    test('formats runtime correctly for short and exact hour films', () {
      final shortFilm = MovieDetails.fromJson({
        'id': 1,
        'title': 'Short',
        'runtime': 45,
        'overview': '',
      });
      expect(shortFilm.formattedDuration, '45m');

      final twoHourFilm = MovieDetails.fromJson({
        'id': 2,
        'title': 'Two Hours',
        'runtime': 120,
        'overview': '',
      });
      expect(twoHourFilm.formattedDuration, '2h');
    });
  });
}
