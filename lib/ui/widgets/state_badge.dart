import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Coloured pill badge that shows a plan member's state label.
/// Colours follow SRS Table 11 / design token rules.
enum PlanStatus { pending, accepted, declined, canceled, finished }

class StateBadge extends StatelessWidget {
  const StateBadge({super.key, required this.status});

  final PlanStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = _resolve(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  static (Color bg, Color fg, String label) _resolve(PlanStatus s) =>
      switch (s) {
        PlanStatus.pending => (AppColors.butter, AppColors.ink, 'Pending'),
        PlanStatus.accepted => (AppColors.green, Colors.white, 'Accepted'),
        PlanStatus.declined => (AppColors.brightRed, Colors.white, 'Declined'),
        PlanStatus.canceled => (AppColors.warmGray, AppColors.muted, 'Canceled'),
        PlanStatus.finished => (AppColors.ink, Colors.white, 'Finished'),
      };

  /// Parse DB status string to [PlanStatus].
  static PlanStatus fromString(String s) => switch (s) {
        'pending' => PlanStatus.pending,
        'accepted' => PlanStatus.accepted,
        'declined' => PlanStatus.declined,
        'canceled' => PlanStatus.canceled,
        'finished' => PlanStatus.finished,
        _ => PlanStatus.pending,
      };
}
