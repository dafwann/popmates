library;

/// Pure business-logic functions for ticket button visibility.
///
/// No Flutter imports — fully unit-testable.
/// Source of truth: SRS FR-21..FR-25, Figma 07a-07o.
///
/// Context distinction:
///   [isScheduleContext] = true  → Pop Schedule tab (FR-21..23)
///   [isScheduleContext] = false → Ticket Box tab   (FR-25..26, 6B)

class TicketActions {
  const TicketActions({
    this.cancelEnabled = false,
    this.finishEnabled = false,
    this.finishHintVisible = false,
    this.reviewVisible = false,
    this.acceptDeclineVisible = false,
  });

  /// Cancel button should be shown (always enabled when shown).
  /// Visible for 'accepted' status.
  final bool cancelEnabled;

  /// Finish button should be shown and is active.
  /// True when status == 'accepted' AND now >= startAt.
  final bool finishEnabled;

  /// "Tersedia mulai jam tayang" hint under the Finish button.
  /// True when status == 'accepted' AND now < startAt.
  final bool finishHintVisible;

  /// Review button is visible.
  /// True when status == 'finished' AND reviewed == false.
  final bool reviewVisible;

  /// Accept / Decline buttons visible (Ticket Box context only).
  /// True when status == 'pending' AND !isScheduleContext.
  final bool acceptDeclineVisible;

  /// Whether the Finish button should be rendered at all
  /// (enabled or disabled with hint).
  bool get finishVisible => finishEnabled || finishHintVisible;

  @override
  String toString() => 'TicketActions('
      'cancelEnabled: $cancelEnabled, '
      'finishEnabled: $finishEnabled, '
      'finishHintVisible: $finishHintVisible, '
      'reviewVisible: $reviewVisible, '
      'acceptDeclineVisible: $acceptDeclineVisible)';
}

/// Compute which buttons/actions are visible for a ticket.
///
/// Parameters:
///   [status]           - 'pending' | 'accepted' | 'declined' | 'canceled' | 'finished'
///   [startAt]          - UTC start time of the plan
///   [reviewed]         - whether the user already reviewed this plan
///   [now]              - current UTC time (injected for testability; use DateTime.now().toUtc() in prod)
///   [isScheduleContext]- true when rendering inside Pop Schedule, false for Ticket Box
TicketActions computeTicketActions({
  required String status,
  required DateTime startAt,
  required bool reviewed,
  required DateTime now,
  required bool isScheduleContext,
  bool isTicketBoxContext = false,
  String role = 'mate',
}) {
  if (isTicketBoxContext) {
    return TicketActions(
      cancelEnabled: false,
      finishEnabled: false,
      finishHintVisible: false,
      reviewVisible: false,
      acceptDeclineVisible: status == 'pending' && role != 'host',
    );
  }

  switch (status) {
    case 'accepted':
      final canFinish = !now.isBefore(startAt); // now >= startAt
      return TicketActions(
        cancelEnabled: true,
        finishEnabled: canFinish,
        finishHintVisible: !canFinish,
        reviewVisible: false,
        acceptDeclineVisible: false,
      );

    case 'finished':
      return TicketActions(
        cancelEnabled: false,
        finishEnabled: false,
        finishHintVisible: false,
        reviewVisible: !reviewed,
        acceptDeclineVisible: false,
      );

    case 'pending':
      return TicketActions(
        cancelEnabled: false,
        finishEnabled: false,
        finishHintVisible: false,
        reviewVisible: false,
        // Accept/Decline only in Ticket Box (6B) for invited mates. Never for Host or in Schedule.
        acceptDeclineVisible: !isScheduleContext && role != 'host',
      );

    case 'declined':
    case 'canceled':
    default:
      return const TicketActions();
  }
}

/// Filters tickets for Ticket Box display:
/// - Only includes tickets belonging to [currentUserId] (when non-null/non-empty).
/// - Excludes any 'pending' ticket where the user is the 'host' (host never receives
///   an Accept/Decline invitation for their own plan).
List<T> filterForTicketBox<T>(
  List<T> tickets, {
  required String? currentUserId,
  required String Function(T) getUserId,
  required String Function(T) getRole,
  required String Function(T) getStatus,
}) {
  return tickets.where((t) {
    if (currentUserId != null &&
        currentUserId.isNotEmpty &&
        getUserId(t) != currentUserId) {
      return false;
    }
    if (getRole(t) == 'host' && getStatus(t) == 'pending') {
      return false;
    }
    return true;
  }).toList();
}

/// Filter a list of tickets for display in Pop Schedule.
///
/// Schedule only shows:
///   - 'accepted' tickets  (upcoming or past that haven't been finished yet)
///   - 'finished' tickets where reviewed == false (needs review)
///
/// Pending, Declined, and Canceled do NOT appear in Pop Schedule (SRS FR-21).
List<T> filterForSchedule<T>(
  List<T> tickets,
  String Function(T) getStatus,
  bool Function(T) getReviewed,
) {
  return tickets.where((t) {
    final status = getStatus(t);
    if (status == 'accepted') return true;
    if (status == 'finished' && !getReviewed(t)) return true;
    return false;
  }).toList();
}

/// Generates the Pop Pass ticket code (SRS FR-29, UC18):
/// "POP-" + first 4 hex characters of planId in uppercase + "-" + host username in uppercase.
/// Example: POP-0421-ALEX
String generateTicketCode(String planId, String hostUsername) {
  final cleanId = planId.replaceAll('-', '');
  final hexPart = (cleanId.length >= 4 ? cleanId.substring(0, 4) : cleanId.padRight(4, '0')).toUpperCase();
  final hostPart = hostUsername.trim().toUpperCase();
  return 'POP-$hexPart-$hostPart';
}

