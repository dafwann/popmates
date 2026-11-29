import 'movie.dart';

/// Represents an item in user's Popcorn Bucket (Want to watch list).
class BucketItem {
  const BucketItem({
    required this.userId,
    required this.movieId,
    required this.addedAt,
    this.movie,
  });

  final String userId;
  final int movieId;
  final DateTime addedAt;
  final Movie? movie;

  factory BucketItem.fromJson(Map<String, dynamic> json) {
    Movie? movieObj;
    if (json['movies'] != null && json['movies'] is Map<String, dynamic>) {
      movieObj = Movie.fromJson(json['movies'] as Map<String, dynamic>);
    } else if (json['movie'] != null && json['movie'] is Map<String, dynamic>) {
      movieObj = Movie.fromJson(json['movie'] as Map<String, dynamic>);
    }

    return BucketItem(
      userId: json['user_id'] as String,
      movieId: json['movie_id'] as int,
      addedAt: DateTime.parse(json['added_at'] as String).toLocal(),
      movie: movieObj,
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'movie_id': movieId,
        'added_at': addedAt.toUtc().toIso8601String(),
        if (movie != null) 'movies': movie!.toJson(),
      };
}
