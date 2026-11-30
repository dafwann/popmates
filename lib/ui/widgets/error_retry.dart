import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import 'pill_button.dart';

/// Generic error state with optional [message] and a [Retry] button.
class ErrorRetry extends StatelessWidget {
  const ErrorRetry({
    super.key,
    this.message = 'Something went wrong. Please try again.',
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 48, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 14),
            ),
            const SizedBox(height: 20),
            PillButton(
              label: 'Retry',
              onPressed: onRetry,
              minimumWidth: 140,
            ),
          ],
        ),
      ),
    );
  }
}
