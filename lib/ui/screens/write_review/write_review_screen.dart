import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/result/result.dart';
import '../../../core/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/movie.dart';
import '../../../providers/movie_details_provider.dart';
import '../../../providers/review_provider.dart';
import '../../../providers/ticket_provider.dart';
import '../../widgets/pill_button.dart';

/// Screen 11 Write Review (Frames 11a-11g).
///
/// Features:
/// - 10-star mandatory rating (1–10). Displays "X / 10".
/// - Optional thoughts up to 500 characters with live counter (0/500).
/// - "Post review" button disabled until at least 1 star is selected.
/// - NO tag mates section (FR-30, FR-31).
/// - Contextual info note:
///   - Group: "Peserta ditentukan otomatis: mates yang Accepted pada plan ini bisa melihat review-mu."
///   - Solo plan: "Review ini bersifat privat untuk diri sendiri (Solo plan)."
///   - Watched before (planId == null): "Review mandiri (Watched before) bersifat pribadi."
/// - Note below button: "Review tidak dapat diedit atau dihapus setelah diposting"
/// - On success, navigates to Screen 12 Mates Review.
class WriteReviewScreen extends StatefulWidget {
  const WriteReviewScreen({
    super.key,
    this.movie,
    this.planId,
    this.planType,
    this.subtitle,
  });

  final Movie? movie;
  final String? planId;
  final String? planType; // 'group', 'personal', or null for watched-before
  final String? subtitle;

  @override
  State<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends State<WriteReviewScreen> {
  int _rating = 0; // 0 = unselected
  final TextEditingController _reviewController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  bool get _isGroup => widget.planType == 'group';
  bool get _isSoloPlan => widget.planType == 'personal';
  bool get _isWatchedBefore => widget.planId == null || widget.planId!.isEmpty;

  @override
  void initState() {
    super.initState();
    _reviewController.addListener(() {
      setState(() {});
    });
    _focusNode.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _reviewController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    if (_rating < 1 || _rating > 10) return;

    final effectiveMovie = widget.movie ??
        const Movie(
          id: 0,
          title: 'Movie',
          voteAverage: 0.0,
        );

    final provider = context.read<ReviewProvider>();
    final result = await provider.postReview(
      movieId: effectiveMovie.id,
      rating: _rating,
      body: _reviewController.text.trim(),
      planId: widget.planId,
      movie: effectiveMovie,
    );

    if (!mounted) return;

    result.fold(
      (review) {
        // If watched before from movie details, update movie details status
        if (_isWatchedBefore) {
          try {
            context.read<MovieDetailsProvider>().setReviewStatus(reviewed: true);
          } catch (_) {}
        } else {
          // Refresh schedule/tickets so finished-unreviewed ticket is updated
          try {
            context.read<TicketProvider>().refresh();
          } catch (_) {}
        }

        // Navigate to Mates Review (Screen 12)
        context.pushReplacement(
          Routes.matesReview,
          extra: {
            'movie': effectiveMovie,
            'planId': widget.planId,
            'isGroup': _isGroup,
            'subtitle': widget.subtitle,
            'myReview': review,
          },
        );
      },
      (errMsg) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errMsg),
            backgroundColor: AppColors.brightRed,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;
    final isPosting = context.watch<ReviewProvider>().isPosting;
    final canPost = _rating > 0 && !isPosting;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar
            _buildTopBar(context),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Movie Header summary
                    _buildMovieHeader(movie),
                    const SizedBox(height: 24),

                    // Star Rating Section
                    _buildStarRatingSection(),
                    const SizedBox(height: 24),

                    // Your Review (Optional) Section
                    _buildReviewTextField(),
                    const SizedBox(height: 20),

                    // Contextual Info Banner
                    _buildInfoBanner(),
                  ],
                ),
              ),
            ),

            // Bottom Post Button Container
            _buildBottomBar(canPost, isPosting),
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
            'Write Review',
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

  Widget _buildMovieHeader(Movie? movie) {
    final title = movie?.title ?? 'Movie';
    final subtitle = widget.subtitle ??
        (_isWatchedBefore ? 'Watched before' : 'Movie plan');
    final posterUrl = movie?.posterUrl;

    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 40,
            height: 56,
            child: posterUrl != null
                ? CachedNetworkImage(
                    imageUrl: posterUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: AppColors.warmGray),
                    errorWidget: (_, __, ___) => Container(
                      color: AppColors.line,
                      child: const Icon(Icons.movie, size: 24, color: AppColors.muted),
                    ),
                  )
                : Container(
                    color: AppColors.line,
                    child: const Icon(Icons.movie, size: 24, color: AppColors.muted),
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Bricolage Grotesque',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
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

  Widget _buildStarRatingSection() {
    return Column(
      children: [
        // 10 stars row (responsive with Expanded + FittedBox so it never overflows narrow screens)
        Row(
          children: List.generate(10, (index) {
            final starNumber = index + 1;
            final isFilled = starNumber <= _rating;
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _rating = starNumber;
                  });
                },
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Icon(
                        isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 28,
                        color: isFilled ? AppColors.red : const Color(0xFFCFC8C2),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 12),

        // Rating feedback text
        Text(
          _rating > 0 ? '$_rating / 10' : 'Tap a star to rate (1–10)',
          style: TextStyle(
            fontFamily: 'Bricolage Grotesque',
            fontSize: _rating > 0 ? 16 : 13,
            fontWeight: _rating > 0 ? FontWeight.w700 : FontWeight.w500,
            color: _rating > 0 ? AppColors.ink : AppColors.muted,
          ),
        ),
      ],
    );
  }

  Widget _buildReviewTextField() {
    final charCount = _reviewController.text.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'YOUR REVIEW (OPTIONAL)',
          style: TextStyle(
            fontFamily: 'Bricolage Grotesque',
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.muted,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 120,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.warmGray,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _focusNode.hasFocus ? AppColors.red : AppColors.line,
              width: _focusNode.hasFocus ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: TextField(
                  controller: _reviewController,
                  focusNode: _focusNode,
                  maxLength: 500,
                  maxLines: null,
                  expands: true,
                  style: const TextStyle(
                    fontFamily: 'Bricolage Grotesque',
                    fontSize: 14,
                    color: AppColors.ink,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Write your thoughts…',
                    hintStyle: TextStyle(
                      fontFamily: 'Bricolage Grotesque',
                      fontSize: 14,
                      color: AppColors.muted,
                    ),
                    counterText: '',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomRight,
                child: Text(
                  '$charCount/500',
                  style: const TextStyle(
                    fontFamily: 'Bricolage Grotesque',
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoBanner() {
    final String infoText;
    if (_isGroup) {
      infoText =
          'Participants are set automatically: mates who accepted this plan can see your review.';
    } else if (_isSoloPlan) {
      infoText = 'This review is private to you (Solo plan).';
    } else {
      infoText = 'Standalone review (Watched before) is private to you.';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 20,
            color: AppColors.red,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              infoText,
              style: const TextStyle(
                fontFamily: 'Bricolage Grotesque',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF7A5A00),
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(bool canPost, bool isPosting) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PillButton(
            label: 'Post review',
            isLoading: isPosting,
            onPressed: canPost ? _submitReview : null,
            color: canPost ? AppColors.red : const Color(0xFFE3DCD6),
            textColor: canPost ? Colors.white : const Color(0xFFA9A29D),
            height: 52,
            fontSize: 14,
          ),
          const SizedBox(height: 10),
          const Text(
            'Reviews cannot be edited or deleted after posting',
            style: TextStyle(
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
}
