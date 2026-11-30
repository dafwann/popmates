import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/result/result.dart';
import '../models/movie.dart';
import '../models/profile.dart';
import 'movie_store_repository.dart';

/// Repository for handling plans and mate search using Supabase RPCs (FR-17..FR-20).
class PlanRepository {
  PlanRepository({
    SupabaseClient? client,
    MovieStoreRepository? movieStoreRepository,
  })  : _client = client,
        _movieStoreRepository = movieStoreRepository ?? MovieStoreRepository(client: client);

  final SupabaseClient? _client;
  final MovieStoreRepository _movieStoreRepository;

  SupabaseClient get client => _client ?? Supabase.instance.client;

  /// Finds profile by exact username match via RPC `find_profile` (FR-19).
  /// Returns [Profile] if exact match exists and is not the current user; otherwise null.
  Future<Profile?> findProfile(String username) async {
    try {
      final res = await client.rpc(
        'find_profile',
        params: {'p_username': username.trim().toLowerCase()},
      );

      if (res is List && res.isNotEmpty) {
        final row = res.first as Map<String, dynamic>;
        return Profile.fromJson(row);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Creates a plan (Personal or Group) in a single database transaction via RPC `create_plan` (FR-20).
  /// Ensures the movie is upserted into `movies` table first (NFR-09).
  Future<Result<String>> createPlan({
    required Movie movie,
    required String type,
    required DateTime startAt,
    String? location,
    String? note,
    List<String> mates = const [],
  }) async {
    try {
      // 1. Ensure movie is upserted in movies table
      await _movieStoreRepository.upsertMovie(movie);

      // 2. Call RPC create_plan
      final planId = await client.rpc(
        'create_plan',
        params: {
          'p_movie_id': movie.id,
          'p_type': type.trim().toLowerCase(),
          'p_start_at': startAt.toUtc().toIso8601String(),
          'p_location': location?.trim().isEmpty == true ? null : location?.trim(),
          'p_note': note?.trim().isEmpty == true ? null : note?.trim(),
          'p_mates': mates,
        },
      );

      return Ok(planId.toString());
    } on PostgrestException catch (e) {
      return Err(e.message, cause: e);
    } catch (e) {
      return Err('Failed to save plan. Please try again.', cause: e);
    }
  }
}
