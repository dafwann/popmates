import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/result/result.dart';
import '../core/review_rules.dart';
import '../data/models/movie.dart';
import '../data/models/pop_pass_data.dart';
import '../data/models/review.dart';
import '../data/models/ticket_card.dart';
import '../data/supabase/review_repository.dart';

/// Provider for Review submission, Mates Review display, and Journal history.
class ReviewProvider extends ChangeNotifier {
  ReviewProvider({required ReviewRepository reviewRepository})
      : _repo = reviewRepository;

  final ReviewRepository _repo;

  // ─── Post Review State ────────────────────────────────────────────────────
  bool _isPosting = false;
  bool get isPosting => _isPosting;

  String? _postError;
  String? get postError => _postError;

  // ─── Mates Review State (Screen 12) ───────────────────────────────────────
  bool _isLoadingMates = false;
  bool get isLoadingMates => _isLoadingMates;

  String? _matesError;
  String? get matesError => _matesError;

  List<Review> _matesReviews = [];
  List<Review> get matesReviews => List.unmodifiable(_matesReviews);

  List<PlanMate> _planMates = [];
  List<PlanMate> get planMates => List.unmodifiable(_planMates);

  // ─── Journal State (Popcorn Bucket Tab 3) ─────────────────────────────────
  bool _isLoadingJournal = false;
  bool get isLoadingJournal => _isLoadingJournal;

  String? _journalError;
  String? get journalError => _journalError;

  List<TicketCard> _journalTickets = [];
  List<TicketCard> get journalTickets => List.unmodifiable(_journalTickets);

  // ─── Derived calculations ─────────────────────────────────────────────────

  /// Average score from all submitted reviews for the current plan.
  double get averageScore =>
      calculateMatesAverage(_matesReviews.map((r) => r.rating));

  /// Formatted average score (e.g. "8.3" or "0.0").
  String get formattedAverageScore => formatAverageScore(averageScore);

  /// Number of mates who have submitted a review.
  int get reviewedCount => _matesReviews.length;

  /// Total number of expected participants (if group plan).
  int get totalMatesCount =>
      _planMates.isNotEmpty ? _planMates.length : _matesReviews.length;

  /// Participants who have not reviewed yet.
  List<PlanMate> get unreviewedMates {
    final reviewedUserIds = _matesReviews.map((r) => r.authorId).toSet();
    return _planMates
        .where((m) => !reviewedUserIds.contains(m.userId))
        .toList();
  }

  // ─── Actions ─────────────────────────────────────────────────────────────

  /// Submits a new review.
  Future<Result<Review>> postReview({
    required int movieId,
    required int rating,
    String? body,
    String? planId,
    required Movie movie,
  }) async {
    _isPosting = true;
    _postError = null;
    notifyListeners();

    try {
      final result = await _repo.createReview(
        movieId: movieId,
        rating: rating,
        body: body,
        planId: planId,
        movie: movie,
      );

      var succeeded = false;
      result.fold(
        (review) {
          succeeded = true;
          _postError = null;
          // Prepend to current list if same plan
          if (planId != null && planId.isNotEmpty) {
            _matesReviews = [review, ..._matesReviews];
          } else {
            // Solo / Watched before review from Bucket/Movie Details:
            // immediately reflect in Journal list as well.
            final soloCard = TicketCard(
              planId: 'solo_${review.id}',
              userId: review.authorId,
              role: 'host',
              status: 'finished',
              finishedAt: review.createdAt,
              planType: 'solo',
              startAt: review.createdAt,
              location: 'Watched before',
              hostId: review.authorId,
              movieId: movie.id,
              movieTitle: movie.title,
              posterPath: movie.posterPath,
              releaseDate: movie.releaseDate,
              reviewed: true,
              userRating: review.rating,
            );
            _journalTickets = [
              soloCard,
              ..._journalTickets.where(
                (t) => !(t.planType == 'solo' && t.movieId == movie.id),
              ),
            ];
          }
        },
        (err) {
          _postError = err;
        },
      );

      if (succeeded) {
        // Refresh journal from backend so plan & solo reviews stay in sync
        unawaited(refreshJournal());
      }

      return result;
    } finally {
      _isPosting = false;
      notifyListeners();
    }
  }

  /// Loads reviews and participants for a plan (or solo review for a movie).
  Future<void> loadMatesReviews({
    String? planId,
    int? movieId,
    bool isGroup = true,
  }) async {
    _isLoadingMates = true;
    _matesError = null;
    notifyListeners();

    try {
      if (planId != null && planId.isNotEmpty) {
        final results = await Future.wait([
          _repo.fetchReviewsForPlan(planId),
          if (isGroup) _repo.fetchPlanMates(planId) else Future.value(<PlanMate>[]),
        ]);
        _matesReviews = results[0] as List<Review>;
        _planMates = results[1] as List<PlanMate>;
      } else if (movieId != null) {
        final solo = await _repo.fetchSoloReview(movieId);
        _matesReviews = solo != null ? [solo] : [];
        _planMates = [];
      } else {
        _matesReviews = [];
        _planMates = [];
      }
      _matesError = null;
    } catch (e) {
      _matesError = 'Failed to load reviews. Please try again.';
      debugPrint('ReviewProvider.loadMatesReviews error: $e');
    } finally {
      _isLoadingMates = false;
      notifyListeners();
    }
  }

  /// Loads the user's finished tickets for Popcorn Bucket Tab 3 Journal.
  Future<void> refreshJournal() async {
    _isLoadingJournal = true;
    _journalError = null;
    notifyListeners();

    try {
      _journalTickets = await _repo.fetchJournalTickets();
      _journalError = null;
    } catch (e) {
      _journalError = 'Failed to load Journal. Please try again.';
      debugPrint('ReviewProvider.refreshJournal error: $e');
    } finally {
      _isLoadingJournal = false;
      notifyListeners();
    }
  }

  /// Clears user-specific state on logout.
  void reset() {
    _isPosting = false;
    _postError = null;
    _matesReviews = [];
    _planMates = [];
    _isLoadingMates = false;
    _matesError = null;
    _journalTickets = [];
    _isLoadingJournal = false;
    _journalError = null;
    notifyListeners();
  }
}
