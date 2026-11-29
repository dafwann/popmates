import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/result/result.dart';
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

  /// Fetches all ticket cards for the authenticated user, ordered by start_at asc.
  ///
  /// The `ticket_cards` view uses `security_invoker = true`, so RLS applies
  /// and only the calling user's rows are returned.
  Future<List<TicketCard>> fetchTicketCards() async {
    final rows = await client
        .from('ticket_cards')
        .select()
        .order('start_at', ascending: true);

    return (rows as List)
        .map((e) => TicketCard.fromJson(e as Map<String, dynamic>))
        .toList();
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
      return Err('Gagal membatalkan plan. Coba lagi.', cause: e);
    }
  }

  /// Marks the user's ticket as Finished via RPC `finish_plan`.
  ///
  /// Server rejects with 'not started yet' if `start_at > now()`.
  /// Returns [Err] with a friendly Indonesian message on failure.
  Future<Result<void>> finishPlan(String planId) async {
    try {
      await client.rpc('finish_plan', params: {'p_plan_id': planId});
      return const Ok(null);
    } on PostgrestException catch (e) {
      return Err(_mapFinishError(e.message), cause: e);
    } catch (e) {
      return Err('Gagal menyelesaikan plan. Coba lagi.', cause: e);
    }
  }

  /// Responds to a pending invitation via RPC `respond_invite`.
  ///
  /// [accept] = true to accept, false to decline.
  /// Server rejects with 'invitation expired' if `start_at <= now()`.
  /// Returns [Err] with a friendly Indonesian message on failure.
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
      return Err('Gagal merespons undangan. Coba lagi.', cause: e);
    }
  }

  // ─── Error mapping ────────────────────────────────────────────────────────

  String _mapRespondError(String serverMsg) {
    final msg = serverMsg.toLowerCase();
    if (msg.contains('invitation expired')) {
      // Figma 09k & 10c
      return 'Jam tayang sudah lewat, tidak bisa Accept';
    }
    if (msg.contains('no pending invitation')) {
      return 'Undangan sudah tidak berlaku atau sudah direspons.';
    }
    if (msg.contains('not found')) return 'Plan tidak ditemukan.';
    if (msg.contains('not authenticated')) return 'Sesi habis. Silakan login ulang.';
    return 'Gagal merespons undangan. Coba lagi.';
  }

  String _mapCancelError(String serverMsg) {
    final msg = serverMsg.toLowerCase();
    if (msg.contains('nothing to cancel')) {
      return 'Tidak ada tiket yang bisa dibatalkan.';
    }
    if (msg.contains('not found')) return 'Plan tidak ditemukan.';
    if (msg.contains('not authenticated')) return 'Sesi habis. Silakan login ulang.';
    return 'Gagal membatalkan plan. Coba lagi.';
  }

  String _mapFinishError(String serverMsg) {
    final msg = serverMsg.toLowerCase();
    if (msg.contains('not started yet')) {
      // Figma 07k: "Belum jam tayang (cek jam server)"
      return 'Belum jam tayang (cek jam server)';
    }
    if (msg.contains('ticket is not accepted')) {
      return 'Tiket tidak dalam status Accepted.';
    }
    if (msg.contains('not found')) return 'Plan tidak ditemukan.';
    if (msg.contains('not authenticated')) return 'Sesi habis. Silakan login ulang.';
    return 'Gagal menyelesaikan plan. Coba lagi.';
  }
}
