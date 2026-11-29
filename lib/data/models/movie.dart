/// Models for TMDB movies and detailed information.
class Movie {
  const Movie({
    required this.id,
    required this.title,
    this.posterPath,
    this.releaseDate,
    required this.voteAverage,
    this.genreIds = const [],
  });

  final int id;
  final String title;
  final String? posterPath;
  final String? releaseDate;
  final double voteAverage;
  final List<int> genreIds;

  String? get posterUrl => posterPath != null && posterPath!.isNotEmpty
      ? 'https://image.tmdb.org/t/p/w342$posterPath'
      : null;

  String get releaseYear {
    if (releaseDate == null || releaseDate!.length < 4) return '';
    return releaseDate!.substring(0, 4);
  }

  factory Movie.fromJson(Map<String, dynamic> json) {
    return Movie(
      id: json['id'] as int,
      title: (json['title'] ?? json['name'] ?? '') as String,
      posterPath: json['poster_path'] as String?,
      releaseDate: json['release_date'] as String?,
      voteAverage: (json['vote_average'] as num?)?.toDouble() ?? 0.0,
      genreIds: (json['genre_ids'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'poster_path': posterPath,
        'release_date': releaseDate,
        'vote_average': voteAverage,
        'genre_ids': genreIds,
      };
}

class MovieDetails {
  const MovieDetails({
    required this.id,
    required this.title,
    this.posterPath,
    this.backdropPath,
    this.releaseDate,
    required this.voteAverage,
    this.runtime,
    required this.overview,
    this.genres = const [],
    this.director,
    this.topActors = const [],
  });

  final int id;
  final String title;
  final String? posterPath;
  final String? backdropPath;
  final String? releaseDate;
  final double voteAverage;
  final int? runtime;
  final String overview;
  final List<String> genres;
  final String? director;
  final List<String> topActors;

  String? get posterUrl => posterPath != null && posterPath!.isNotEmpty
      ? 'https://image.tmdb.org/t/p/w342$posterPath'
      : null;

  String? get backdropUrl => backdropPath != null && backdropPath!.isNotEmpty
      ? 'https://image.tmdb.org/t/p/w780$backdropPath'
      : null;

  String get releaseYear {
    if (releaseDate == null || releaseDate!.length < 4) return '';
    return releaseDate!.substring(0, 4);
  }

  /// Formatted duration, e.g. "2h 46m" or "45m"
  String get formattedDuration {
    if (runtime == null || runtime! <= 0) return '';
    final h = runtime! ~/ 60;
    final m = runtime! % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  factory MovieDetails.fromJson(Map<String, dynamic> json) {
    // Parse director from credits.crew
    String? director;
    final credits = json['credits'] as Map<String, dynamic>?;
    if (credits != null) {
      final crew = credits['crew'] as List<dynamic>?;
      if (crew != null) {
        for (final member in crew) {
          if (member is Map<String, dynamic> && member['job'] == 'Director') {
            director = member['name'] as String?;
            break;
          }
        }
      }
    }

    // Parse top 5 actors from credits.cast
    final topActors = <String>[];
    if (credits != null) {
      final cast = credits['cast'] as List<dynamic>?;
      if (cast != null) {
        for (final actor in cast.take(5)) {
          if (actor is Map<String, dynamic> && actor['name'] != null) {
            topActors.add(actor['name'] as String);
          }
        }
      }
    }

    // Parse genre names
    final genresList = (json['genres'] as List<dynamic>?)
            ?.map((g) => (g as Map<String, dynamic>)['name'] as String)
            .toList() ??
        const [];

    return MovieDetails(
      id: json['id'] as int,
      title: (json['title'] ?? '') as String,
      posterPath: json['poster_path'] as String?,
      backdropPath: json['backdrop_path'] as String?,
      releaseDate: json['release_date'] as String?,
      voteAverage: (json['vote_average'] as num?)?.toDouble() ?? 0.0,
      runtime: json['runtime'] as int?,
      overview: (json['overview'] ?? '') as String,
      genres: genresList,
      director: director,
      topActors: topActors,
    );
  }

  Movie toMovie() => Movie(
        id: id,
        title: title,
        posterPath: posterPath,
        releaseDate: releaseDate,
        voteAverage: voteAverage,
      );
}
