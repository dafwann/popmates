import 'movie.dart';

class Plan {
  const Plan({
    required this.id,
    required this.hostId,
    required this.type,
    required this.movieId,
    required this.startAt,
    this.location,
    this.note,
    this.createdAt,
    this.movie,
  });

  final String id;
  final String hostId;
  final String type; // 'personal' | 'group'
  final int movieId;
  final DateTime startAt;
  final String? location;
  final String? note;
  final DateTime? createdAt;
  final Movie? movie;

  bool get isGroup => type.toLowerCase() == 'group';
  bool get isPersonal => type.toLowerCase() == 'personal';

  factory Plan.fromJson(Map<String, dynamic> json) {
    return Plan(
      id: json['id'] as String,
      hostId: json['host_id'] as String,
      type: json['type'] as String,
      movieId: json['movie_id'] as int,
      startAt: DateTime.parse(json['start_at'] as String),
      location: json['location'] as String?,
      note: json['note'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      movie: json['movies'] != null
          ? Movie.fromJson(json['movies'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'host_id': hostId,
      'type': type,
      'movie_id': movieId,
      'start_at': startAt.toUtc().toIso8601String(),
      'location': location,
      'note': note,
      if (createdAt != null) 'created_at': createdAt!.toUtc().toIso8601String(),
    };
  }
}
