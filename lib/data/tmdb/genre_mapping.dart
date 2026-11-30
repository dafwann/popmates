/// Constants and mappings for TMDB genres and Pick a Vibe chips.
///
/// SRS Table 8:
/// - Laugh  : Comedy (35)
/// - Thrill : Thriller (53), Horror (27) -> 53|27
/// - Feel   : Drama (18), Romance (10749) -> 18|10749
/// - Wonder : Fantasy (14), Science Fiction (878), Adventure (12) -> 14|878|12
/// - Chill  : Family (10751), Animation (16) -> 10751|16
///
/// Filter Search:
/// - All       : no genre filter
/// - Sci-Fi    : 878
/// - Animation : 16
/// - Comedy    : 35
library;

enum VibeChip {
  laugh('Laugh', [35]),
  thrill('Thrill', [53, 27]),
  feel('Feel', [18, 10749]),
  wonder('Wonder', [14, 878, 12]),
  chill('Chill', [10751, 16]),
  mindBending('Mind-Bending', [878, 9648]),
  romantic('Romantic', [10749, 18]),
  nostalgic('Nostalgic', [36, 10402, 10751]),
  adrenaline('Adrenaline', [28, 12, 53]),
  cozy('Cozy', [16, 35, 10751]);

  const VibeChip(this.label, this.genreIds);
  final String label;
  final List<int> genreIds;

  /// Returns pipe-delimited genre IDs for TMDB with_genres parameter (OR operator).
  String get withGenresParam => genreIds.join('|');
}

/// Helper for combining multiple active vibe chips into a single `with_genres` query parameter.
class VibeGenreHelper {
  VibeGenreHelper._();

  /// Converts a set of active vibes to a pipe-delimited string (e.g. "35|53|27").
  /// Returns empty string if no vibes selected.
  static String buildWithGenresParam(Iterable<VibeChip> vibes) {
    if (vibes.isEmpty) return '';
    final allIds = <int>{};
    for (final v in vibes) {
      allIds.addAll(v.genreIds);
    }
    return allIds.join('|');
  }

  /// Label for active vibes, e.g. "Popular in Wonder" or "Popular in Wonder, Laugh"
  static String getSectionTitle(Iterable<VibeChip> vibes) {
    if (vibes.isEmpty) return 'Now Popping';
    final labels = vibes.map((v) => v.label).join(', ');
    return 'Popular in $labels';
  }
}

/// Client-side search genre filter (official TMDB movie genre IDs).
enum SearchGenreFilter {
  all('All', null),
  action('Action', 28),
  adventure('Adventure', 12),
  animation('Animation', 16),
  comedy('Comedy', 35),
  crime('Crime', 80),
  documentary('Documentary', 99),
  drama('Drama', 18),
  family('Family', 10751),
  fantasy('Fantasy', 14),
  horror('Horror', 27),
  mystery('Mystery', 9648),
  romance('Romance', 10749),
  sciFi('Sci-Fi', 878),
  thriller('Thriller', 53);

  const SearchGenreFilter(this.label, this.genreId);
  final String label;
  final int? genreId;
}
