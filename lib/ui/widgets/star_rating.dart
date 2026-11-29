import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Star rating widget – supports both display (read-only) and input (1–10).
///
/// Design rule: rating always shown as "★ 7.8" (star icon + number scale 10).
/// When [interactive] is true, shows 10 tappable stars; onChanged is called.
class StarRating extends StatelessWidget {
  const StarRating({
    super.key,
    required this.rating,
    this.onChanged,
    this.interactive = false,
    this.starSize = 20,
    this.showNumber = true,
    this.color,
    this.emptyColor,
  });

  /// Rating value 0.0–10.0 (display) or 1–10 (input, stored as int).
  final double rating;

  /// Called with the selected integer rating when [interactive] is true.
  final ValueChanged<int>? onChanged;

  final bool interactive;
  final double starSize;
  final bool showNumber;
  final Color? color;
  final Color? emptyColor;

  @override
  Widget build(BuildContext context) {
    final filled = color ?? AppColors.butter;
    final empty = emptyColor ?? AppColors.line;

    if (!interactive) {
      // Display mode: single star + number (scale down to avoid overflow on extreme text scales)
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star_rounded, color: filled, size: starSize),
            if (showNumber) ...[
              const SizedBox(width: 3),
              Text(
                rating == 0 ? '0.0' : rating.toStringAsFixed(1),
                style: TextStyle(
                  fontSize: starSize * 0.75,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ],
          ],
        ),
      );
    }

    // Input mode: 10 tappable stars in a row
    final selected = rating.round().clamp(0, 10);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(10, (i) {
        final isFilled = i < selected;
        return GestureDetector(
          onTap: () => onChanged?.call(i + 1),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: Icon(
              isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
              color: isFilled ? filled : empty,
              size: starSize,
            ),
          ),
        );
      }),
    );
  }
}
