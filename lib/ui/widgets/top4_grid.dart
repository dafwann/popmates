import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/router.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/movie.dart';

/// Reusable 2x2 grid displaying user's Top 4 favorite movies.
/// Used in Popcorn Bucket Tab Top 4 (06e-j) and Profile (14a-b).
class Top4Grid extends StatelessWidget {
  const Top4Grid({
    super.key,
    required this.slots,
    this.isEditMode = false,
    this.onTapEmptySlot,
    this.onClearSlot,
    this.onReorder,
    this.onTapMovie,
  });

  /// 4 elements representing slots 1..4 (can contain null)
  final List<Movie?> slots;
  final bool isEditMode;
  final void Function(int slotIndex)? onTapEmptySlot;
  final void Function(int slotIndex)? onClearSlot;
  final void Function(int oldIndex, int newIndex)? onReorder;
  final void Function(Movie movie)? onTapMovie;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Row 1: Slot 1 (index 0) and Slot 2 (index 1)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildSlotItem(context, 0)),
            const SizedBox(width: 14),
            Expanded(child: _buildSlotItem(context, 1)),
          ],
        ),
        const SizedBox(height: 16),
        // Row 2: Slot 3 (index 2) and Slot 4 (index 3)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildSlotItem(context, 2)),
            const SizedBox(width: 14),
            Expanded(child: _buildSlotItem(context, 3)),
          ],
        ),
      ],
    );
  }

  Widget _buildSlotItem(BuildContext context, int slotIndex) {
    final movie = slotIndex < slots.length ? slots[slotIndex] : null;

    if (movie != null) {
      final filledWidget = _buildFilledSlot(context, slotIndex, movie);
      if (!isEditMode) return filledWidget;

      // In edit mode: wrap in DragTarget and LongPressDraggable for grid reordering
      return DragTarget<int>(
        onWillAcceptWithDetails: (details) => details.data != slotIndex,
        onAcceptWithDetails: (details) {
          onReorder?.call(details.data, slotIndex);
        },
        builder: (context, candidateData, rejectedData) {
          final isHovered = candidateData.isNotEmpty;
          return AnimatedOpacity(
            duration: const Duration(milliseconds: 150),
            opacity: isHovered ? 0.6 : 1.0,
            child: LongPressDraggable<int>(
              data: slotIndex,
              feedback: Material(
                color: Colors.transparent,
                child: SizedBox(
                  width: 165,
                  height: 200,
                  child: Opacity(
                    opacity: 0.85,
                    child: _buildFilledSlot(context, slotIndex, movie, isFeedback: true),
                  ),
                ),
              ),
              childWhenDragging: Opacity(
                opacity: 0.3,
                child: filledWidget,
              ),
              child: filledWidget,
            ),
          );
        },
      );
    } else {
      final emptyWidget = _buildEmptySlot(context, slotIndex);
      if (!isEditMode) return emptyWidget;

      // Allow dragging into an empty slot as well
      return DragTarget<int>(
        onWillAcceptWithDetails: (details) => details.data != slotIndex,
        onAcceptWithDetails: (details) {
          onReorder?.call(details.data, slotIndex);
        },
        builder: (context, candidateData, rejectedData) {
          final isHovered = candidateData.isNotEmpty;
          return AnimatedOpacity(
            duration: const Duration(milliseconds: 150),
            opacity: isHovered ? 0.6 : 1.0,
            child: emptyWidget,
          );
        },
      );
    }
  }

  Widget _buildFilledSlot(
    BuildContext context,
    int slotIndex,
    Movie movie, {
    bool isFeedback = false,
  }) {
    final slotNumber = slotIndex + 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Poster Box
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (isEditMode) return;
            if (onTapMovie != null) {
              onTapMovie!(movie);
            } else {
              context.push(Routes.movieDetailsPath(movie.id));
            }
          },
          child: Container(
            height: 200,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              color: AppColors.warmGray,
            ),
            child: Stack(
              children: [
                // 1. Poster Image
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(17),
                    child: movie.posterUrl != null
                        ? CachedNetworkImage(
                            imageUrl: movie.posterUrl!,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: AppColors.warmGray,
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: AppColors.warmGray,
                              child: const Icon(
                                Icons.movie_outlined,
                                color: AppColors.muted,
                                size: 36,
                              ),
                            ),
                          )
                        : Container(
                            color: AppColors.warmGray,
                            child: const Icon(
                              Icons.movie_outlined,
                              color: AppColors.muted,
                              size: 36,
                            ),
                          ),
                  ),
                ),

                // 2. Slot Number Badge (Top-Left)
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: isEditMode ? AppColors.red : AppColors.red.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$slotNumber',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                // 3. Clear 'X' Button in Edit Mode (Top-Right)
                if (isEditMode && !isFeedback)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onClearSlot?.call(slotIndex),
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: AppColors.red,
                        ),
                      ),
                    ),
                  ),

                // 4. Drag Handle Indicator in Edit Mode (Bottom-Right)
                if (isEditMode && !isFeedback)
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      width: 32,
                      height: 22,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.drag_indicator_rounded,
                        size: 16,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        // Movie Title
        Text(
          movie.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptySlot(BuildContext context, int slotIndex) {
    final slotNumber = slotIndex + 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onTapEmptySlot?.call(slotIndex),
          child: CustomPaint(
            painter: _DashedBorderPainter(
              color: const Color(0xFFCFC8C2),
              strokeWidth: 1.5,
              radius: 17,
              dashLength: 5,
              gapLength: 5,
            ),
            child: Container(
              height: 200,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(17),
              ),
              child: Stack(
                children: [
                  // Slot Number Badge (Top-Left)
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: Color(0xFFD8D1CB),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$slotNumber',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  // Center 'Add film' Button / Icon
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFFF0D8),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.add_rounded,
                            size: 24,
                            color: AppColors.red,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Add film',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        // Empty placeholder height to match title
        const Text(
          '',
          style: TextStyle(fontSize: 13),
        ),
      ],
    );
  }
}

/// Custom painter for dashed rectangle borders.
class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
    required this.dashLength,
    required this.gapLength,
  });

  final Color color;
  final double strokeWidth;
  final double radius;
  final double dashLength;
  final double gapLength;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        strokeWidth / 2,
        strokeWidth / 2,
        size.width - strokeWidth,
        size.height - strokeWidth,
      ),
      Radius.circular(radius),
    );

    final path = Path()..addRRect(rrect);
    final metrics = path.computeMetrics();

    for (final metric in metrics) {
      double distance = 0.0;
      while (distance < metric.length) {
        final currentLength = (distance + dashLength < metric.length)
            ? dashLength
            : metric.length - distance;
        final extractPath = metric.extractPath(distance, distance + currentLength);
        canvas.drawPath(extractPath, paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.radius != radius;
  }
}
