import 'package:flutter/foundation.dart';
import '../core/result/result.dart';
import '../core/ticket_rules.dart';
import '../data/models/ticket_card.dart';
import '../data/supabase/ticket_repository.dart';

/// State management for Pop Schedule (and shared foundation for Ticket Box).
///
/// Provides:
///   - Full list of raw tickets (from `ticket_cards` view).
///   - Loading, error state.
///   - cancelPlan / finishPlan actions (via RPC only).
///
/// Consumers filter the list locally using [filterForSchedule] from ticket_rules.dart.
class TicketProvider extends ChangeNotifier {
  TicketProvider({required TicketRepository ticketRepository})
      : _repo = ticketRepository;

  final TicketRepository _repo;

  // ─── State ────────────────────────────────────────────────────────────────

  List<TicketCard> _tickets = [];
  bool _isLoading = false;
  String? _error;

  /// All raw ticket cards (not filtered). Consumers apply their own filter.
  List<TicketCard> get tickets => List.unmodifiable(_tickets);

  bool get isLoading => _isLoading;
  String? get error => _error;

  // ─── Derived: schedule-visible tickets ───────────────────────────────────

  /// Tickets visible in Pop Schedule: accepted + finished-unreviewed,
  /// sorted by start_at ascending.
  List<TicketCard> get scheduleTickets {
    return filterForSchedule<TicketCard>(
      _tickets,
      (t) => t.status,
      (t) => t.reviewed,
    );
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
      _error = 'Gagal memuat. Periksa koneksi internet lalu coba lagi.';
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
}
