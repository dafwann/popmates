import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../../core/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/movie_details_provider.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/star_rating.dart';

class MovieDetailsScreen extends StatefulWidget {
  const MovieDetailsScreen({super.key, required this.movieId});

  final int movieId;

  @override
  State<MovieDetailsScreen> createState() => _MovieDetailsScreenState();
}

class _MovieDetailsScreenState extends State<MovieDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MovieDetailsProvider>().loadDetails(widget.movieId);
    });
  }

  void _onPlanToWatch(MovieDetailsProvider provider) async {
    final success = await provider.planToWatch();
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.check_rounded, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Text(
                'Ditambahkan ke Want to watch',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.ink,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.saveError ?? 'Gagal menyimpan. Coba lagi.',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          backgroundColor: AppColors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailsProvider = context.watch<MovieDetailsProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: _buildBody(context, detailsProvider),
      bottomNavigationBar: detailsProvider.details != null
          ? _buildBottomBar(context, detailsProvider)
          : null,
    );
  }

  Widget _buildBody(BuildContext context, MovieDetailsProvider provider) {
    if (provider.isLoading) {
      return Skeletonizer(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 340, color: Colors.white),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(height: 28, width: 200, color: Colors.white),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(height: 100, color: Colors.white),
              ),
            ],
          ),
        ),
      );
    }

    if (provider.error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Movie Details')),
        body: ErrorRetry(
          message: 'Detail film gagal dimuat.\n${provider.error}',
          onRetry: () => provider.loadDetails(widget.movieId),
        ),
      );
    }

    final m = provider.details;
    if (m == null) return const SizedBox.shrink();

    return CustomScrollView(
      slivers: [
        // App Bar with Backdrop / Poster header
        SliverAppBar(
          expandedHeight: 360,
          pinned: true,
          backgroundColor: AppColors.background,
          leading: IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(
              fit: StackFit.expand,
              children: [
                if (m.backdropUrl != null || m.posterUrl != null)
                  CachedNetworkImage(
                    imageUrl: m.backdropUrl ?? m.posterUrl!,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: AppColors.warmGray),
                    errorWidget: (_, __, ___) => Container(color: AppColors.warmGray),
                  )
                else
                  Container(color: AppColors.warmGray),
                // Gradient overlay
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.transparent,
                        AppColors.background,
                      ],
                      stops: [0.0, 0.6, 1.0],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Movie Info Content
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                Text(
                  m.title,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),

                // Rating & Year & Duration
                Row(
                  children: [
                    StarRating(rating: m.voteAverage, starSize: 18),
                    const SizedBox(width: 12),
                    Text(
                      [
                        if (m.releaseYear.isNotEmpty) m.releaseYear,
                        if (m.formattedDuration.isNotEmpty) m.formattedDuration,
                      ].join(' · '),
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Genre Badges (SRS: genre ONLY appears here in Movie Details)
                if (m.genres.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: m.genres.map((g) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.warmGray,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          g,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                const SizedBox(height: 24),

                // Story / Synopsis
                const Text(
                  'Story',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  m.overview.isNotEmpty ? m.overview : 'Tidak ada sinopsis tersedia.',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.ink,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 20),

                // Director
                if (m.director != null && m.director!.isNotEmpty) ...[
                  const Text(
                    'DIRECTOR',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.muted,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    m.director!,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Cast (up to 5 actors as comma-separated text line)
                if (m.topActors.isNotEmpty) ...[
                  const Text(
                    'CAST',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.muted,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    m.topActors.join(', '),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.ink,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context, MovieDetailsProvider provider) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          // Button 1: Plan to watch
          Expanded(
            child: provider.isInBucket
                ? Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppColors.warmGray,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.check_rounded, size: 20, color: AppColors.green),
                        SizedBox(width: 8),
                        Text(
                          'In your Bucket',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.green,
                          ),
                        ),
                      ],
                    ),
                  )
                : PillButton(
                    label: 'Plan to watch',
                    isLoading: provider.isSavingPlanToWatch,
                    color: AppColors.ink,
                    onPressed: () => _onPlanToWatch(provider),
                  ),
          ),
          const SizedBox(width: 12),

          // Button 2: Review / See review (SRS FR-13)
          Expanded(
            child: provider.hasReviewed
                ? PillButton(
                    label: 'See review',
                    isOutlined: true,
                    onPressed: () {
                      final movie = provider.details?.toMovie();
                      context.push(
                        Routes.matesReview,
                        extra: {
                          'movie': movie,
                          'planId': null,
                          'isGroup': false,
                          'subtitle': 'Watched before',
                        },
                      );
                    },
                  )
                : PillButton(
                    label: 'Review',
                    onPressed: () async {
                      final movie = provider.details?.toMovie();
                      await context.push(
                        Routes.writeReview,
                        extra: {
                          'movie': movie,
                          'planId': null,
                          'planType': null,
                          'subtitle': 'Watched before',
                        },
                      );
                      provider.refreshReviewStatus();
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
