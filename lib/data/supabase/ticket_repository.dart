import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/result/result.dart';
import '../models/pop_pass_data.dart';
import '../models/ticket_card.dart';

/// Repository for ticket_cards view queries and plan action RPCs.
///
/// Rules (SRS NFR):
///   - Reads: SELECT from `ticket_cards` view (uses security_invoker RLS).
///   - Writes: ONLY via RPC — no direct UPDATE/INSERT on plans/plan_members.
///   - cancel_plan / finish_plan use the authenticated user's context.
class TicketRepository {
  TicketRepository({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;

  SupabaseClient get client => _client ?? Supabase.instance.client;

  // ─── Fetch ────────────────────────────────────────────────────────────────

  /// Fetches all ticket cards for the authenticated user, enriched with
  /// host username and plan creation timestamp, ordered newest-created first.
  Future<List<TicketCard>> fetchTicketCards() async {
    final user = client.auth.currentUser;
    if (user == null) return [];

    final rows = await client
        .from('ticket_cards')
        .select()
        .eq('user_id', user.id)
        .order('start_at', ascending: false);

    var cards = (rows as List)
        .map((e) => TicketCard.fromJson(e as Map<String, dynamic>))
        .toList();

    if (cards.isEmpty) return cards;

    // Enrich with plans.created_at and host username from profiles
    try {
      final planIds = cards.map((c) => c.planId).toSet().toList();
      final planRows = await client
          .from('plans')
          .select('id, created_at, profiles!plans_host_id_fkey(username)')
          .inFilter('id', planIds);

      final createdMap = <String, DateTime>{};
      final hostMap = <String, String>{};
      for (final r in planRows as List<dynamic>) {
        final pid = r['id'] as String?;
        if (pid == null) continue;
        if (r['created_at'] != null) {
          createdMap[pid] = DateTime.parse(r['created_at'] as String).toUtc();
        }
        final prof = r['profiles'] as Map<String, dynamic>?;
        final uname = prof?['username'] as String?;
        if (uname != null && uname.isNotEmpty) {
          hostMap[pid] = uname;
        }
      }

      cards = cards.map((c) {
        return c.copyWith(
          planCreatedAt: createdMap[c.planId],
          hostUsername: hostMap[c.planId],
        );
      }).toList();
    } catch (e) {
      debugPrint('TicketRepository.fetchTicketCards enrich error: $e');
    }

    cards.sort((a, b) {
      final aKey = a.planCreatedAt ?? a.startAt;
      final bKey = b.planCreatedAt ?? b.startAt;
      return bKey.compareTo(aKey);
    });

    return cards;
  }

  /// Fetches comprehensive plan data and member list for Pop Pass (Screen 10).
  ///
  /// Reads from `plans` join `movies`, and `plan_members` join `profiles`.
  /// Uses RLS (users can read plans and members of plans they participate in).
  Future<PopPassData?> fetchPopPassDetails(String planId) async {
    try {
      final currentUserId = client.auth.currentUser?.id;

      // 1. Fetch from plans joined with movies
      final planRow = await client
          .from('plans')
          .select('id, type, start_at, location, note, host_id, movies(id, title, poster_path, release_date)')
          .eq('id', planId)
          .maybeSingle();

      if (planRow == null) {
        // Fallback to ticket_cards view
        var query = client
            .from('ticket_cards')
            .select()
            .eq('plan_id', planId);
        if (currentUserId != null) {
          query = query.eq('user_id', currentUserId);
        }
        final tcRow = await query.maybeSingle();

        if (tcRow == null) return null;
        final card = TicketCard.fromJson(tcRow);
        return PopPassData(
          planId: card.planId,
          movieId: card.movieId,
          movieTitle: card.movieTitle,
          posterPath: card.posterPath,
          releaseDate: card.releaseDate,
          startAt: card.startAt,
          location: card.location,
          note: card.note,
          planType: card.planType,
          hostId: card.hostId,
          hostUsername: card.role == 'host' ? 'you' : 'host',
          myStatus: card.status,
          myRole: card.role,
        );
      }

      final movie = planRow['movies'] as Map<String, dynamic>?;
      final hostId = planRow['host_id'] as String;

      // 2. Fetch members joined with profiles
      final memberRows = await client
          .from('plan_members')
          .select('user_id, role, status, profiles(username)')
          .eq('plan_id', planId);

      final membersList = (memberRows as List? ?? []);

      String hostUsername = 'host';
      String myStatus = 'pending';
      String myRole = 'mate';

      final mates = <PlanMate>[];

      for (final m in membersList) {
        final mUserId = m['user_id'] as String;
        final mRole = m['role'] as String? ?? 'mate';
        final mStatus = m['status'] as String? ?? 'pending';
        final profilesMap = m['profiles'] as Map<String, dynamic>?;
        final username = profilesMap?['username'] as String? ?? 'mate';

        if (mUserId == hostId) {
          hostUsername = username;
        }

        final isMe = currentUserId != null && mUserId == currentUserId;
        if (isMe) {
          myStatus = mStatus;
          myRole = mRole;
        }

        mates.add(PlanMate(
          userId: mUserId,
          username: username,
          role: mRole,
          status: mStatus,
          isMe: isMe,
        ));
      }

      return PopPassData(
        planId: planRow['id'] as String,
        movieId: movie?['id'] as int? ?? 0,
        movieTitle: movie?['title'] as String? ?? 'Movie',
        posterPath: movie?['poster_path'] as String?,
        releaseDate: movie?['release_date'] as String?,
        startAt: DateTime.parse(planRow['start_at'] as String).toUtc(),
        location: planRow['location'] as String?,
        note: planRow['note'] as String?,
        planType: planRow['type'] as String? ?? 'group',
        hostId: hostId,
        hostUsername: hostUsername,
        myStatus: myStatus,
        myRole: myRole,
        mates: mates,
      );
    } catch (e) {
      debugPrint('TicketRepository.fetchPopPassDetails error: $e');
      return null;
    }
  }

  // ─── Mutations (RPC only) ─────────────────────────────────────────────────

  /// Cancels a plan via RPC `cancel_plan`.
  ///
  /// - If user is host: cancels all Pending + Accepted members.
  /// - If user is mate: cancels only their own Accepted ticket.
  /// Returns [Err] with a friendly Indonesian message on failure.
  Future<Result<void>> cancelPlan(String planId) async {
    try {
      await client.rpc('cancel_plan', params: {'p_plan_id': planId});
      return const Ok(null);
    } on PostgrestException catch (e) {
      return Err(_mapCancelError(e.message), cause: e);
    } catch (e) {
      return Err('Failed to cancel plan. Please try again.', cause: e);
    }
  }

  /// Marks the user's ticket as Finished via RPC `finish_plan`.
  ///
  /// Server rejects with 'not started yet' if `start_at > now()`.
  /// Returns [Err] with a friendly message on failure.
  Future<Result<void>> finishPlan(String planId) async {
    try {
      await client.rpc('finish_plan', params: {'p_plan_id': planId});
      return const Ok(null);
    } on PostgrestException catch (e) {
      return Err(_mapFinishError(e.message), cause: e);
    } catch (e) {
      return Err('Failed to finish plan. Please try again.', cause: e);
    }
  }

  /// Responds to a pending invitation via RPC `respond_invite`.
  ///
  /// [accept] = true to accept, false to decline.
  /// Server rejects with 'invitation expired' if `start_at <= now()`.
  /// Returns [Err] with a friendly message on failure.
  Future<Result<void>> respondInvite(String planId, bool accept) async {
    try {
      await client.rpc('respond_invite', params: {
        'p_plan_id': planId,
        'p_accept': accept,
      });
      return const Ok(null);
    } on PostgrestException catch (e) {
      return Err(_mapRespondError(e.message), cause: e);
    } catch (e) {
      return Err('Failed to respond to invitation. Please try again.', cause: e);
    }
  }

  // ─── Error mapping ────────────────────────────────────────────────────────

  String _mapRespondError(String serverMsg) {
    final msg = serverMsg.toLowerCase();
    if (msg.contains('invitation expired')) {
      return 'Showtime has passed, cannot accept';
    }
    if (msg.contains('no pending invitation')) {
      return 'Invitation is no longer valid or already responded.';
    }
    if (msg.contains('not found')) return 'Plan not found.';
    if (msg.contains('not authenticated')) return 'Session expired. Please sign in again.';
    return 'Failed to respond to invitation. Please try again.';
  }

  String _mapCancelError(String serverMsg) {
    final msg = serverMsg.toLowerCase();
    if (msg.contains('nothing to cancel')) {
      return 'No ticket available to cancel.';
    }
    if (msg.contains('not found')) return 'Plan not found.';
    if (msg.contains('not authenticated')) return 'Session expired. Please sign in again.';
    return 'Failed to cancel plan. Please try again.';
  }

  String _mapFinishError(String serverMsg) {
    final msg = serverMsg.toLowerCase();
    if (msg.contains('not started yet')) {
      return 'Not showtime yet (checked against server time)';
    }
    if (msg.contains('ticket is not accepted')) {
      return 'Ticket is not in Accepted status.';
    }
    if (msg.contains('not found')) return 'Plan not found.';
    if (msg.contains('not authenticated')) return 'Session expired. Please sign in again.';
    return 'Failed to finish plan. Please try again.';
  }
}
