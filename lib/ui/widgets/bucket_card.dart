import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/router.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/bucket_item.dart';
import '../../data/models/movie.dart';

/// Card component for Popcorn Bucket (Want to watch) list.
/// Matches Figma frame 06a (Want Card/Dune: Part Two).
class BucketCard extends StatelessWidget {
  const BucketCard({
    super.key,
    required this.item,
    this.onPlanPressed,
  });

  final BucketItem item;
  final VoidCallback? onPlanPressed;

  @override
  Widget build(BuildContext context) {
    final movie = item.movie ??
        Movie(
          id: item.movieId,
          title: 'Unknown Title',
          voteAverage: 0.0,
        );

    return Container(
      height: 96,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            context.push(Routes.movieDetailsPath(movie.id));
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                // 1. Poster: 56 x 76, radius 10
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: movie.posterUrl != null
                      ? CachedNetworkImage(
                          imageUrl: movie.posterUrl!,
                          width: 56,
                          height: 76,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            width: 56,
                            height: 76,
                            color: AppColors.warmGray,
                          ),
                          errorWidget: (context, url, error) => Container(
                            width: 56,
                            height: 76,
                            color: AppColors.warmGray,
                            child: const Icon(
                              Icons.movie_outlined,
                              color: AppColors.muted,
                              size: 24,
                            ),
                          ),
                        )
                      : Container(
                          width: 56,
                          height: 76,
                          color: AppColors.warmGray,
                          child: const Icon(
                            Icons.movie_outlined,
                            color: AppColors.muted,
                            size: 24,
                          ),
                        ),
                ),
                const SizedBox(width: 14),

                // 2. Info: Title, Year, Rating
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        movie.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (movie.releaseYear.isNotEmpty) ...[
                            Text(
                              movie.releaseYear,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.muted,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          const Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: Color(0xFFE0A128),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            movie.voteAverage.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFA66008),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 3. Plan Button: width 84, height 28, pill
                SizedBox(
                  width: 84,
                  height: 28,
                  child: ElevatedButton(
                    onPressed: onPlanPressed ??
                        () {
                          context.push(Routes.createPlan, extra: movie);
                        },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.zero,
                      shape: const StadiumBorder(),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Plan',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
