/// Model for a row returned by the `ticket_cards` Supabase view.
///
/// Column order matches 004_views.sql:
///   pm.plan_id, pm.user_id, pm.role, pm.status, pm.finished_at,
///   pm.responded_at, p.type, p.start_at, p.location, p.note, p.host_id,
///   m.id as movie_id, m.title, m.poster_path, m.release_date,
///   exists(...) as reviewed
class TicketCard {
  const TicketCard({
    required this.planId,
    required this.userId,
    required this.role,
    required this.status,
    this.finishedAt,
    this.respondedAt,
    required this.planType,
    required this.startAt,
    this.location,
    this.note,
    required this.hostId,
    required this.movieId,
    required this.movieTitle,
    this.posterPath,
    this.releaseDate,
    required this.reviewed,
  });

  final String planId;
  final String userId;

  /// 'host' or 'mate'
  final String role;

  /// 'pending' | 'accepted' | 'declined' | 'canceled' | 'finished'
  final String status;

  /// UTC timestamp when this member's status was set to 'finished'. Nullable.
  final DateTime? finishedAt;

  /// UTC timestamp when the user responded to the invite.
  final DateTime? respondedAt;

  /// 'personal' or 'group'
  final String planType;

  /// UTC start time (stored as timestamptz). Convert to local for display.
  final DateTime startAt;

  final String? location;
  final String? note;

  /// host's user UUID
  final String hostId;

  final int movieId;
  final String movieTitle;

  /// TMDB poster path, e.g. "/abc123.jpg". Nullable if movie has no poster.
  final String? posterPath;

  /// Release date as a string, e.g. "2024-03-01". Nullable.
  final String? releaseDate;

  /// Whether the calling user has already written a review for this plan.
  final bool reviewed;

  factory TicketCard.fromJson(Map<String, dynamic> json) {
    return TicketCard(
      planId: json['plan_id'] as String,
      userId: json['user_id'] as String,
      role: json['role'] as String,
      status: json['status'] as String,
      finishedAt: json['finished_at'] != null
          ? DateTime.parse(json['finished_at'] as String).toUtc()
          : null,
      respondedAt: json['responded_at'] != null
          ? DateTime.parse(json['responded_at'] as String).toUtc()
          : null,
      planType: json['type'] as String,
      startAt: DateTime.parse(json['start_at'] as String).toUtc(),
      location: json['location'] as String?,
      note: json['note'] as String?,
      hostId: json['host_id'] as String,
      movieId: json['movie_id'] as int,
      movieTitle: json['title'] as String,
      posterPath: json['poster_path'] as String?,
      releaseDate: json['release_date'] as String?,
      reviewed: json['reviewed'] as bool? ?? false,
    );
  }

  /// Release year extracted from [releaseDate], e.g. "2024".
  String? get releaseYear {
    if (releaseDate == null || releaseDate!.isEmpty) return null;
    return releaseDate!.split('-').first;
  }

  /// Full TMDB poster URL for this card.
  String? posterUrl({String size = 'w342'}) {
    if (posterPath == null) return null;
    return 'https://image.tmdb.org/t/p/$size$posterPath';
  }

  @override
  String toString() =>
      'TicketCard(planId: $planId, movie: $movieTitle, status: $status)';
}
