import 'movie.dart';

/// Represents a movie pinned to one of the user's Top 4 slots (1 to 4).
class Top4Item {
  const Top4Item({
    required this.userId,
    required this.slot,
    required this.movieId,
    this.movie,
  });

  final String userId;
  final int slot;
  final int movieId;
  final Movie? movie;

  factory Top4Item.fromJson(Map<String, dynamic> json) {
    Movie? movieObj;
    if (json['movies'] != null && json['movies'] is Map<String, dynamic>) {
      movieObj = Movie.fromJson(json['movies'] as Map<String, dynamic>);
    } else if (json['movie'] != null && json['movie'] is Map<String, dynamic>) {
      movieObj = Movie.fromJson(json['movie'] as Map<String, dynamic>);
    }

    return Top4Item(
      userId: json['user_id'] as String,
      slot: json['slot'] as int,
      movieId: json['movie_id'] as int,
      movie: movieObj,
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'slot': slot,
        'movie_id': movieId,
        if (movie != null) 'movies': movie!.toJson(),
      };
}
