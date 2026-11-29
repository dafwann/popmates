import 'package:flutter_test/flutter_test.dart';
import 'package:popmates/data/tmdb/genre_mapping.dart';

void main() {
  group('VibeChip genre mapping (SRS Table 8)', () {
    test('Laugh maps to Comedy (35)', () {
      expect(VibeChip.laugh.genreIds, [35]);
      expect(VibeChip.laugh.withGenresParam, '35');
    });

    test('Thrill maps to Thriller (53) | Horror (27)', () {
      expect(VibeChip.thrill.genreIds, [53, 27]);
      expect(VibeChip.thrill.withGenresParam, '53|27');
    });

    test('Feel maps to Drama (18) | Romance (10749)', () {
      expect(VibeChip.feel.genreIds, [18, 10749]);
      expect(VibeChip.feel.withGenresParam, '18|10749');
    });

    test('Wonder maps to Fantasy (14) | Sci-Fi (878) | Adventure (12)', () {
      expect(VibeChip.wonder.genreIds, [14, 878, 12]);
      expect(VibeChip.wonder.withGenresParam, '14|878|12');
    });

    test('Chill maps to Family (10751) | Animation (16)', () {
      expect(VibeChip.chill.genreIds, [10751, 16]);
      expect(VibeChip.chill.withGenresParam, '10751|16');
    });
  });

  group('VibeGenreHelper', () {
    test('empty vibes produce empty param and default section title', () {
      expect(VibeGenreHelper.buildWithGenresParam([]), '');
      expect(VibeGenreHelper.getSectionTitle([]), 'Now Popping');
    });

    test('single active vibe produces correct param and section title', () {
      expect(
        VibeGenreHelper.buildWithGenresParam([VibeChip.wonder]),
        '14|878|12',
      );
      expect(
        VibeGenreHelper.getSectionTitle([VibeChip.wonder]),
        'Popular in Wonder',
      );
    });

    test('multiple active vibes combine unique genre IDs', () {
      final param = VibeGenreHelper.buildWithGenresParam([
        VibeChip.laugh,
        VibeChip.chill,
      ]);
      expect(param, '35|10751|16');
      expect(
        VibeGenreHelper.getSectionTitle([VibeChip.laugh, VibeChip.chill]),
        'Popular in Laugh, Chill',
      );
    });
  });

  group('SearchGenreFilter', () {
    test('All has null genreId', () {
      expect(SearchGenreFilter.all.genreId, isNull);
    });
    test('Sci-Fi has genreId 878', () {
      expect(SearchGenreFilter.sciFi.genreId, 878);
    });
    test('Animation has genreId 16', () {
      expect(SearchGenreFilter.animation.genreId, 16);
    });
    test('Comedy has genreId 35', () {
      expect(SearchGenreFilter.comedy.genreId, 35);
    });
  });
}
