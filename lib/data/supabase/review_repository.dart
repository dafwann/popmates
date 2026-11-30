import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/result/result.dart';
import '../models/movie.dart';
import '../models/pop_pass_data.dart';
import '../models/review.dart';
import '../models/ticket_card.dart';
import 'movie_store_repository.dart';

/// Repository for handling film reviews, journal history, and stats (FR-13, FR-16, FR-30..FR-34).
class ReviewRepository {
  ReviewRepository({
    SupabaseClient? client,
    MovieStoreRepository? movieStoreRepository,
  })  : _client = client,
        _movieStore = movieStoreRepository ?? MovieStoreRepository(client: client);

  final SupabaseClient? _client;
  final MovieStoreRepository _movieStore;

  SupabaseClient get client => _client ?? Supabase.instance.client;

  // ─── Create Review (FR-30, FR-31, FR-32, FR-34) ───────────────────────────

  /// Upserts the movie record first, then inserts into `reviews`.
  ///
  /// Enforces:
  /// - rating between 1 and 10
  /// - body optional up to 500 characters
  /// - unique constraints:
  ///   - (plan_id, author_id) for plan reviews
  ///   - (author_id, movie_id) for solo/watched-before reviews
  Future<Result<Review>> createReview({
    required int movieId,
    required int rating,
    String? body,
    String? planId,
    required Movie movie,
  }) async {
    final user = client.auth.currentUser;
    if (user == null) {
      return const Err('Your session has expired. Please sign in again.');
    }

    try {
      // 1. Upsert movie first into movies cache
      await _movieStore.upsertMovie(movie);

      // 2. Insert into reviews
      final insertData = <String, dynamic>{
        'author_id': user.id,
        'movie_id': movieId,
        'rating': rating,
        if (planId != null && planId.isNotEmpty) 'plan_id': planId,
        if (body != null && body.trim().isNotEmpty) 'body': body.trim(),
      };

      final row = await client
          .from('reviews')
          .insert(insertData)
          .select('*, profiles(username)')
          .single();

      final review = Review.fromJson(row);
      return Ok(review);
    } on PostgrestException catch (e) {
      debugPrint('ReviewRepository.createReview error: ${e.message}');
      return Err(_mapReviewError(e.message));
    } catch (e) {
      debugPrint('ReviewRepository.createReview unexpected error: $e');
      return Err('Failed to post review. Check your connection and try again.', cause: e);
    }
  }

  // ─── Fetch Reviews for Mates Review (Screen 12) ───────────────────────────

  /// Fetches all reviews submitted for a specific plan.
  Future<List<Review>> fetchReviewsForPlan(String planId) async {
    try {
      final rows = await client
          .from('reviews')
          .select('*, profiles(username)')
          .eq('plan_id', planId)
          .order('created_at', ascending: true);

      return (rows as List<dynamic>)
          .map((r) => Review.fromJson(r as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('ReviewRepository.fetchReviewsForPlan error: $e');
      return [];
    }
  }

  /// Fetches participants (mates) of a group plan who accepted/finished.
  Future<List<PlanMate>> fetchPlanMates(String planId) async {
    final currentUserId = client.auth.currentUser?.id;
    try {
      final rows = await client
          .from('plan_members')
          .select('*, profiles(username)')
          .eq('plan_id', planId)
          .inFilter('status', ['accepted', 'finished']);

      return (rows as List<dynamic>)
          .map((r) => PlanMate.fromJson(
                r as Map<String, dynamic>,
                currentUserId: currentUserId,
              ))
          .toList();
    } catch (e) {
      debugPrint('ReviewRepository.fetchPlanMates error: $e');
      return [];
    }
  }

  /// Fetches a solo review written by the current user for a specific movie.
  Future<Review?> fetchSoloReview(int movieId) async {
    final user = client.auth.currentUser;
    if (user == null) return null;

    try {
      final row = await client
          .from('reviews')
          .select('*, profiles(username)')
          .eq('movie_id', movieId)
          .eq('author_id', user.id)
          .filter('plan_id', 'is', null)
          .maybeSingle();

      if (row == null) return null;
      return Review.fromJson(row);
    } catch (e) {
      debugPrint('ReviewRepository.fetchSoloReview error: $e');
      return null;
    }
  }

  /// Checks if the current user has already written a solo review for this movie.
  Future<bool> hasUserReviewedSolo(int movieId) async {
    final review = await fetchSoloReview(movieId);
    return review != null;
  }

  // ─── Journal (Popcorn Bucket Tab 3) ───────────────────────────────────────

  /// Fetches user's finished plan tickets and solo ("Watched before") reviews
  /// ordered by completion/review timestamp descending.
  /// For tickets where `reviewed == true`, populates `userRating`.
  Future<List<TicketCard>> fetchJournalTickets() async {
    final user = client.auth.currentUser;
    if (user == null) return [];

    try {
      final rows = await client
          .from('ticket_cards')
          .select()
          .eq('user_id', user.id)
          .eq('status', 'finished')
          .order('finished_at', ascending: false);

      var cards = (rows as List<dynamic>)
          .map((r) => TicketCard.fromJson(r as Map<String, dynamic>))
          .toList();

      // Query user's ratings for reviewed finished plans
      final reviewedPlanIds = cards
          .where((c) => c.reviewed)
          .map((c) => c.planId)
          .toList();

      if (reviewedPlanIds.isNotEmpty) {
        final reviewRows = await client
            .from('reviews')
            .select('plan_id, rating')
            .eq('author_id', user.id)
            .inFilter('plan_id', reviewedPlanIds);

        final ratingMap = <String, int>{};
        for (final r in reviewRows as List<dynamic>) {
          final pid = r['plan_id'] as String?;
          final rating = r['rating'] as int?;
          if (pid != null && rating != null) {
            ratingMap[pid] = rating;
          }
        }

        cards = cards.map((c) {
          if (c.reviewed && ratingMap.containsKey(c.planId)) {
            return c.copyWith(userRating: ratingMap[c.planId]);
          }
          return c;
        }).toList();
      }

      // Enrich plan tickets with host username from plans -> profiles
      if (cards.isNotEmpty) {
        try {
          final planIds = cards.map((c) => c.planId).toSet().toList();
          final planRows = await client
              .from('plans')
              .select('id, created_at, profiles!plans_host_id_fkey(username)')
              .inFilter('id', planIds);

          final hostMap = <String, String>{};
          final createdMap = <String, DateTime>{};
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
              hostUsername: hostMap[c.planId],
              planCreatedAt: createdMap[c.planId],
            );
          }).toList();
        } catch (e) {
          debugPrint('ReviewRepository.fetchJournalTickets enrich error: $e');
        }
      }

      // Also include solo ("Watched before") reviews where plan_id IS NULL
      final soloRows = await client
          .from('reviews')
          .select('id, movie_id, rating, created_at, movies(id, title, poster_path, release_date)')
          .eq('author_id', user.id)
          .filter('plan_id', 'is', null)
          .order('created_at', ascending: false);

      final soloCards = (soloRows as List<dynamic>).map((raw) {
        final r = raw as Map<String, dynamic>;
        final movieMap = r['movies'] as Map<String, dynamic>?;
        final createdAt = r['created_at'] != null
            ? DateTime.parse(r['created_at'] as String).toUtc()
            : DateTime.now().toUtc();
        return TicketCard(
          planId: 'solo_${r['id']}',
          userId: user.id,
          role: 'host',
          status: 'finished',
          finishedAt: createdAt,
          planType: 'solo',
          startAt: createdAt,
          location: 'Watched before',
          hostId: user.id,
          movieId: (r['movie_id'] as num?)?.toInt() ?? (movieMap?['id'] as num?)?.toInt() ?? 0,
          movieTitle: (movieMap?['title'] as String?) ?? 'Movie',
          posterPath: movieMap?['poster_path'] as String?,
          releaseDate: movieMap?['release_date'] as String?,
          reviewed: true,
          userRating: (r['rating'] as num?)?.toInt(),
        );
      }).toList();

      final combined = [...cards, ...soloCards];
      combined.sort((a, b) {
        final aTime = a.finishedAt ?? a.startAt;
        final bTime = b.finishedAt ?? b.startAt;
        return bTime.compareTo(aTime);
      });
      return combined;
    } catch (e) {
      debugPrint('ReviewRepository.fetchJournalTickets error: $e');
      return [];
    }
  }

  // ─── Profile Stats (Screen 14) ────────────────────────────────────────────

  /// Fetches Watched (finished tickets count) and Reviews (plan reviews count).
  Future<({int watched, int reviews})> fetchUserStats() async {
    final user = client.auth.currentUser;
    if (user == null) return (watched: 0, reviews: 0);

    try {
      // 1. Watched count: finished tickets
      final watchedRows = await client
          .from('plan_members')
          .select('plan_id')
          .eq('user_id', user.id)
          .eq('status', 'finished');
      final watchedCount = (watchedRows as List<dynamic>).length;

      // 2. Reviews count: reviews with plan_id not null
      final reviewRows = await client
          .from('reviews')
          .select('id')
          .eq('author_id', user.id)
          .not('plan_id', 'is', null);
      final reviewCount = (reviewRows as List<dynamic>).length;

      return (watched: watchedCount, reviews: reviewCount);
    } catch (e) {
      debugPrint('ReviewRepository.fetchUserStats error: $e');
      return (watched: 0, reviews: 0);
    }
  }

  // ─── Error mapping ────────────────────────────────────────────────────────

  String _mapReviewError(String serverMsg) {
    final msg = serverMsg.toLowerCase();
    if (msg.contains('reviews_plan_author') ||
        msg.contains('duplicate key') && msg.contains('plan_id')) {
      return 'You have already written a review for this plan.';
    }
    if (msg.contains('reviews_solo') ||
        msg.contains('duplicate key') && msg.contains('movie_id')) {
      return 'You have already written a review for this movie.';
    }
    if (msg.contains('body') && msg.contains('500')) {
      return 'Review can be at most 500 characters.';
    }
    return 'Failed to post review. Please try again.';
  }
}
