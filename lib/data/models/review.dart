/// Model for a review in Popmates (FR-30..FR-34).
class Review {
  const Review({
    required this.id,
    required this.authorId,
    this.planId,
    required this.movieId,
    required this.rating,
    this.body,
    required this.createdAt,
    this.authorUsername = 'mate',
  });

  final String id;
  final String authorId;
  final String? planId;
  final int movieId;

  /// Rating between 1 and 10
  final int rating;

  /// Optional body review up to 500 characters
  final String? body;

  /// Stored as timestamptz (UTC)
  final DateTime createdAt;

  /// Joined author's username from profiles table
  final String authorUsername;

  bool get isSolo => planId == null;
  bool get isPlanReview => planId != null;

  factory Review.fromJson(Map<String, dynamic> json) {
    final profile = json['profiles'] as Map<String, dynamic>?;
    final username = profile?['username'] as String? ??
        json['author_username'] as String? ??
        'mate';

    return Review(
      id: json['id'] as String,
      authorId: json['author_id'] as String,
      planId: json['plan_id'] as String?,
      movieId: json['movie_id'] as int,
      rating: json['rating'] as int,
      body: json['body'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toUtc()
          : DateTime.now().toUtc(),
      authorUsername: username,
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'author_id': authorId,
      'movie_id': movieId,
      'rating': rating,
      if (planId != null) 'plan_id': planId,
      if (body != null && body!.trim().isNotEmpty) 'body': body!.trim(),
    };
  }
}
