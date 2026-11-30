import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/result/result.dart';
import '../core/ticket_rules.dart';
import '../data/models/pop_pass_data.dart';
import '../data/models/ticket_card.dart';
import '../data/supabase/ticket_repository.dart';

/// State management for Pop Schedule (and shared foundation for Ticket Box).
///
/// Provides:
///   - Full list of raw tickets (from `ticket_cards` view).
///   - Loading, error state.
///   - cancelPlan / finishPlan / respondInvite actions (via RPC only).
///   - Pending count calculation for nav badge.
///   - Realtime subscription on `plan_members` table with 30s polling fallback.
///
/// Consumers filter the list locally using [filterForSchedule] from ticket_rules.dart.
class TicketProvider extends ChangeNotifier {
  TicketProvider({required TicketRepository ticketRepository})
      : _repo = ticketRepository;

  final TicketRepository _repo;

  // ─── Realtime & polling ───────────────────────────────────────────────────
  RealtimeChannel? _subscription;
  Timer? _pollTimer;

  // ─── State ────────────────────────────────────────────────────────────────

  List<TicketCard> _tickets = [];
  bool _isLoading = false;
  String? _error;

  String? get _currentUserId {
    try {
      return _repo.client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  /// All raw ticket cards (not filtered). Consumers apply their own filter.
  List<TicketCard> get tickets => List.unmodifiable(_tickets);

  /// Tickets visible in Ticket Box: strictly owned by current user, and never
  /// includes a host's own plan as a pending invitation.
  List<TicketCard> get ticketBoxTickets {
    return filterForTicketBox<TicketCard>(
      _tickets,
      currentUserId: _currentUserId,
      getUserId: (t) => t.userId,
      getRole: (t) => t.role,
      getStatus: (t) => t.status,
    );
  }

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Count of incoming pending invitations for the current user (excludes host).
  int get pendingCount => ticketBoxTickets
      .where((t) => t.status == 'pending' && t.role != 'host')
      .length;

  // ─── Derived: schedule-visible tickets ───────────────────────────────────

  /// Tickets visible in Pop Schedule: accepted + finished-unreviewed for the
  /// current user, ordered newest-created first.
  List<TicketCard> get scheduleTickets {
    final uid = _currentUserId;
    final ownTickets = (uid != null && uid.isNotEmpty)
        ? _tickets.where((t) => t.userId == uid).toList()
        : _tickets;
    final filtered = filterForSchedule<TicketCard>(
      ownTickets,
      (t) => t.status,
      (t) => t.reviewed,
    );
    filtered.sort((a, b) {
      final aKey = a.planCreatedAt ?? a.startAt;
      final bKey = b.planCreatedAt ?? b.startAt;
      return bKey.compareTo(aKey);
    });
    return filtered;
  }

  // ─── Actions ─────────────────────────────────────────────────────────────

  /// Load (or reload) ticket cards from Supabase.
  Future<void> refresh() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _tickets = await _repo.fetchTicketCards();
      _error = null;
    } catch (e) {
      _error = 'Failed to load. Please check your internet connection and try again.';
      debugPrint('TicketProvider.refresh error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Cancel a plan. Calls `cancel_plan` RPC then refreshes.
  Future<Result<void>> cancelPlan(String planId) async {
    final result = await _repo.cancelPlan(planId);
    if (result.isOk) await refresh();
    return result;
  }

  /// Finish a plan. Calls `finish_plan` RPC then refreshes.
  Future<Result<void>> finishPlan(String planId) async {
    final result = await _repo.finishPlan(planId);
    if (result.isOk) await refresh();
    return result;
  }

  /// Responds to a pending invitation (Accept/Decline).
  /// Calls `respond_invite` RPC then refreshes.
  Future<Result<void>> respondInvite(String planId, bool accept) async {
    final result = await _repo.respondInvite(planId, accept);
    if (result.isOk) await refresh();
    return result;
  }

  /// Fetches rich details for Screen 10 Pop Pass (frames 10a-10i).
  Future<PopPassData?> getPopPassDetails(String planId) {
    return _repo.fetchPopPassDetails(planId);
  }

  // ─── Realtime Subscription (FR-36, NFR-04) ────────────────────────────────

  /// Starts listening to changes on `plan_members` for the current user.
  /// If stream errors or is disconnected, falls back to 30s lightweight polling.
  void startRealtimeSubscription() {
    try {
      final user = _repo.client.auth.currentUser;
      if (user == null) {
        return;
      }

      _subscription = _repo.client
          .channel('public:plan_members:${user.id}')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'plan_members',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: user.id,
            ),
            callback: (payload) {
              refresh();
            },
          )
          .subscribe((status, [error]) {
            if (status == RealtimeSubscribeStatus.subscribed) {
              _pollTimer?.cancel();
            } else if (status == RealtimeSubscribeStatus.channelError ||
                status == RealtimeSubscribeStatus.timedOut) {
              _startPolling();
            }
          });
    } catch (e) {
      debugPrint('Realtime subscription not available: $e');
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      refresh();
    });
  }

  /// Unsubscribes from realtime and cancels polling timer.
  void stopRealtimeSubscription() {
    try {
      _subscription?.unsubscribe();
    } catch (_) {}
    _subscription = null;
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  /// Clears user-specific state and stops realtime listeners on logout.
  void reset() {
    stopRealtimeSubscription();
    _tickets = [];
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    stopRealtimeSubscription();
    super.dispose();
  }
}
