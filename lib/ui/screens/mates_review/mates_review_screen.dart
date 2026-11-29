import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/movie.dart';
import '../../../data/models/pop_pass_data.dart';
import '../../../data/models/review.dart';
import '../../../providers/review_provider.dart';
import '../../widgets/error_retry.dart';

/// Screen 12 Mates Review (Frames 12a-12g).
///
/// Features:
/// - Movie header (poster, title, showtime / year).
/// - Average Score Card:
///   - Group: "Average from N mates" computed dynamically, with breakdown of reviewed vs unreviewed.
///   - Solo / Watched Before: "Your rating" with the user's score.
/// - Review cards for each participant who posted a review.
/// - Placeholder card for mates who haven't reviewed yet (12c).
/// - Skeleton loading (12f), Error retry (12g).
class MatesReviewScreen extends StatefulWidget {
  const MatesReviewScreen({
    super.key,
    this.movie,
    this.planId,
    this.isGroup = true,
    this.subtitle,
    this.myReview,
  });

  final Movie? movie;
  final String? planId;
  final bool isGroup;
  final String? subtitle;
  final Review? myReview;

  @override
  State<MatesReviewScreen> createState() => _MatesReviewScreenState();
}

class _MatesReviewScreenState extends State<MatesReviewScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadReviews();
    });
  }

  Future<void> _loadReviews() async {
    final provider = context.read<ReviewProvider>();
    await provider.loadMatesReviews(
      planId: widget.planId,
      movieId: widget.movie?.id,
      isGroup: widget.isGroup,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReviewProvider>();
    final movie = widget.movie;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar
            _buildTopBar(context),

            // Content
            Expanded(
              child: _buildContent(provider, movie),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(
                side: BorderSide(color: AppColors.line),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.of(context).maybePop(),
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(
                    Icons.chevron_left,
                    color: AppColors.ink,
                    size: 24,
                  ),
                ),
              ),
            ),
          ),
          const Text(
            'Mates Review',
            style: TextStyle(
              fontFamily: 'Bricolage Grotesque',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(ReviewProvider provider, Movie? movie) {
    if (provider.isLoadingMates) {
      return _buildSkeleton();
    }

    if (provider.matesError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ErrorRetry(
            message: provider.matesError!,
            onRetry: _loadReviews,
          ),
        ),
      );
    }

    final reviews = provider.matesReviews;
    final unreviewed = provider.unreviewedMates;

    return RefreshIndicator(
      onRefresh: _loadReviews,
      color: AppColors.red,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Movie Header (Poster 60x80)
            _buildMovieHeader(movie),
            const SizedBox(height: 20),

            // 2. Average Score Card
            _buildAverageCard(provider),
            const SizedBox(height: 20),

            // 3. Reviews list
            ...reviews.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildReviewCard(r),
                )),

            // 4. Unreviewed mates cards (if group plan)
            if (widget.isGroup)
              ...unreviewed.map((mate) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildUnreviewedMateCard(mate),
                  )),
          ],
        ),
      ),
    );
  }

  Widget _buildMovieHeader(Movie? movie) {
    final title = movie?.title ?? 'Interstellar';
    final subtitle = widget.subtitle ??
        (widget.isGroup ? 'Sun, Nov 29 · Cineplex Central' : 'Solo plan');
    final posterUrl = movie?.posterUrl;

    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 60,
            height: 80,
            child: posterUrl != null
                ? CachedNetworkImage(
                    imageUrl: posterUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: AppColors.warmGray),
                    errorWidget: (_, __, ___) => Container(
                      color: AppColors.line,
                      child: const Icon(Icons.movie, size: 30, color: AppColors.muted),
                    ),
                  )
                : Container(
                    color: AppColors.line,
                    child: const Icon(Icons.movie, size: 30, color: AppColors.muted),
                  ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Bricolage Grotesque',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Bricolage Grotesque',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAverageCard(ReviewProvider provider) {
    final reviewedCount = provider.reviewedCount;
    final totalCount = provider.totalMatesCount;
    final scoreStr = provider.formattedAverageScore;

    if (!widget.isGroup) {
      // Solo / Watched Before Card (12d, 12e)
      final myRating = provider.matesReviews.isNotEmpty
          ? provider.matesReviews.first.rating
          : 0;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.butter, width: 1),
        ),
        child: Row(
          children: [
            const Icon(Icons.star_rounded, size: 36, color: AppColors.red),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your rating',
                  style: TextStyle(
                    fontFamily: 'Bricolage Grotesque',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF7A5A00),
                  ),
                ),
                Text(
                  myRating > 0 ? '$myRating / 10' : '- / 10',
                  style: const TextStyle(
                    fontFamily: 'Bricolage Grotesque',
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Group Plan Card (12a, 12b, 12c)
    final unreviewedCount = provider.unreviewedMates.length;
    final String subtext;
    if (unreviewedCount == 0) {
      subtext = '$reviewedCount of $totalCount mates reviewed';
    } else {
      subtext = '$reviewedCount of $totalCount mates reviewed ($unreviewedCount mate belum review)';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.butter, width: 1),
      ),
      child: Row(
        children: [
          const Icon(Icons.star_rounded, size: 40, color: AppColors.red),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      scoreStr,
                      style: const TextStyle(
                        fontFamily: 'Bricolage Grotesque',
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Average from $reviewedCount ${reviewedCount == 1 ? 'mate' : 'mates'}',
                      style: const TextStyle(
                        fontFamily: 'Bricolage Grotesque',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtext,
                  style: const TextStyle(
                    fontFamily: 'Bricolage Grotesque',
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF7A5A00),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(Review review) {
    final initial = review.authorUsername.isNotEmpty
        ? review.authorUsername[0].toUpperCase()
        : 'M';
    final dateStr = DateFormat('MMM d').format(review.createdAt.toLocal());

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Author & Rating header
          Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: AppColors.cream,
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontFamily: 'Bricolage Grotesque',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.red,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  review.authorUsername,
                  style: const TextStyle(
                    fontFamily: 'Bricolage Grotesque',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              // Stars & Score
              _buildStarRow(review.rating),
              const SizedBox(width: 8),
              Text(
                '${review.rating}/10',
                style: const TextStyle(
                  fontFamily: 'Bricolage Grotesque',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.red,
                ),
              ),
            ],
          ),

          // Body text if present
          if (review.body != null && review.body!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              review.body!,
              style: const TextStyle(
                fontFamily: 'Bricolage Grotesque',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.ink,
                height: 1.4,
              ),
            ),
          ],

          const SizedBox(height: 10),
          Text(
            'Posted · $dateStr',
            style: const TextStyle(
              fontFamily: 'Bricolage Grotesque',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnreviewedMateCard(PlanMate mate) {
    final initial =
        mate.username.isNotEmpty ? mate.username[0].toUpperCase() : 'M';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: AppColors.warmGray,
            child: Text(
              initial,
              style: const TextStyle(
                fontFamily: 'Bricolage Grotesque',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              mate.isMe ? 'You' : mate.username,
              style: const TextStyle(
                fontFamily: 'Bricolage Grotesque',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          const Text(
            'Belum menulis review',
            style: TextStyle(
              fontFamily: 'Bricolage Grotesque',
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStarRow(int rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(10, (i) {
        final filled = i < rating;
        return Icon(
          Icons.star_rounded,
          size: 11,
          color: filled ? AppColors.red : const Color(0xFFCFC8C2),
        );
      }),
    );
  }

  Widget _buildSkeleton() {
    return Skeletonizer(
      enabled: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          children: [
            Container(height: 80, color: Colors.white),
            const SizedBox(height: 20),
            Container(height: 70, color: Colors.white),
            const SizedBox(height: 20),
            Container(height: 100, color: Colors.white),
            const SizedBox(height: 12),
            Container(height: 100, color: Colors.white),
          ],
        ),
      ),
    );
  }
}
