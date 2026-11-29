import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/movie.dart';
import 'star_rating.dart';

enum MovieCardVariant {
  /// Vertical poster card for horizontal lists (Now Popping, etc.)
  poster,

  /// Horizontal list row card with poster on left, details on right (Search, See all, Journal)
  listRow,
}

/// Standard Movie Card following SRS specifications:
/// - Poster, title, year, rating ★ (scale 10).
/// - Rating 0.0 STILL displays.
/// - NO GENRE TEXT on the card (genre only in Movie Details, SRS Table 5).
class MovieCard extends StatelessWidget {
  const MovieCard({
    super.key,
    required this.movie,
    this.onTap,
    this.variant = MovieCardVariant.poster,
    this.width = 140,
    this.trailing,
  });

  final Movie movie;
  final VoidCallback? onTap;
  final MovieCardVariant variant;
  final double width;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    if (variant == MovieCardVariant.listRow) {
      return _buildListRow(context);
    }
    return _buildPoster(context);
  }

  Widget _buildPoster(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Poster image with exact 2:3 aspect ratio
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: width,
                height: width * 1.5,
                child: _buildPosterImage(),
              ),
            ),
            const SizedBox(height: 6),

            // Title (strictly single line with ellipsis to prevent overflow)
            Text(
              movie.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 2),

            // Year & Rating
            Row(
              children: [
                if (movie.releaseYear.isNotEmpty) ...[
                  Text(
                    movie.releaseYear,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text('·', style: TextStyle(color: AppColors.muted)),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: StarRating(
                    rating: movie.voteAverage,
                    starSize: 14,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListRow(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            // Poster
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 64,
                height: 96,
                child: _buildPosterImage(),
              ),
            ),
            const SizedBox(width: 14),

            // Info (No genre text!)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    movie.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (movie.releaseYear.isNotEmpty) ...[
                        Text(
                          movie.releaseYear,
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.muted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: StarRating(
                          rating: movie.voteAverage,
                          starSize: 16,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }

  Widget _buildPosterImage() {
    if (movie.posterUrl == null) {
      return _placeholder();
    }

    return CachedNetworkImage(
      imageUrl: movie.posterUrl!,
      fit: BoxFit.cover,
      placeholder: (_, __) => Container(
        color: AppColors.warmGray,
        child: const Center(
          child: Icon(Icons.movie_rounded, color: AppColors.line, size: 28),
        ),
      ),
      errorWidget: (_, __, ___) => _placeholder(),
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.warmGray,
      child: const Center(
        child: Icon(Icons.movie_outlined, color: AppColors.muted, size: 32),
      ),
    );
  }
}
