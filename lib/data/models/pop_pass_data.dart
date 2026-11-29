import '../../core/ticket_rules.dart';

/// Represents a participant of a group plan shown in Pop Pass.
class PlanMate {
  const PlanMate({
    required this.userId,
    required this.username,
    required this.role,
    required this.status,
    this.isMe = false,
  });

  final String userId;
  final String username;

  /// 'host' or 'mate'
  final String role;

  /// 'pending' | 'accepted' | 'declined' | 'canceled' | 'finished'
  final String status;

  /// Whether this mate is the currently logged in user.
  final bool isMe;

  bool get isHost => role == 'host';

  factory PlanMate.fromJson(Map<String, dynamic> json, {String? currentUserId}) {
    final uid = json['user_id'] as String;
    final profile = json['profile'] as Map<String, dynamic>?;
    final username = profile?['username'] as String? ?? json['username'] as String? ?? 'mate';

    return PlanMate(
      userId: uid,
      username: username,
      role: json['role'] as String? ?? 'mate',
      status: json['status'] as String? ?? 'pending',
      isMe: currentUserId != null && uid == currentUserId,
    );
  }
}

/// Comprehensive model for displaying Screen 10 Pop Pass (Frames 10a-10i).
class PopPassData {
  const PopPassData({
    required this.planId,
    required this.movieId,
    required this.movieTitle,
    this.posterPath,
    this.releaseDate,
    required this.startAt,
    this.location,
    this.note,
    required this.planType,
    required this.hostId,
    required this.hostUsername,
    required this.myStatus,
    required this.myRole,
    this.mates = const [],
  });

  final String planId;
  final int movieId;
  final String movieTitle;
  final String? posterPath;
  final String? releaseDate;

  /// UTC start time of the plan. Convert toLocal() for display.
  final DateTime startAt;

  final String? location;
  final String? note;

  /// 'personal' or 'group'
  final String planType;

  final String hostId;
  final String hostUsername;

  /// Status of the current user: 'pending' | 'accepted' | 'declined' | 'canceled' | 'finished'
  final String myStatus;

  /// 'host' or 'mate'
  final String myRole;

  /// List of participants (only populated for 'group' plans).
  final List<PlanMate> mates;

  /// Ticket code format: "POP-" + 4 hex characters of planId in uppercase + "-" + hostUsername in uppercase.
  /// Example: POP-0421-ALEX (FR-29, UC18)
  String get ticketCode => generateTicketCode(planId, hostUsername);

  String? posterUrl({String size = 'w500'}) {
    if (posterPath == null) return null;
    return 'https://image.tmdb.org/t/p/$size$posterPath';
  }

  bool get isPersonal => planType == 'personal';
  bool get isGroup => planType == 'group';
  bool get isPending => myStatus == 'pending';
  bool get isAccepted => myStatus == 'accepted';
  bool get isFinal =>
      myStatus == 'finished' || myStatus == 'declined' || myStatus == 'canceled';
}
