import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// A pill-shaped elevated button that supports enabled / disabled / loading states.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.isOutlined = false,
    this.color,
    this.textColor,
    this.minimumWidth = double.infinity,
    this.height = 52,
    this.fontSize = 16,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isOutlined;
  final Color? color;
  final Color? textColor;
  final double minimumWidth;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;

    if (isOutlined) {
      return SizedBox(
        width: minimumWidth == double.infinity ? double.infinity : minimumWidth,
        height: height,
        child: OutlinedButton(
          onPressed: effectiveOnPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: color ?? AppColors.red,
            side: BorderSide(color: color ?? AppColors.red),
          ),
          child: _child(context),
        ),
      );
    }

    return SizedBox(
      width: minimumWidth == double.infinity ? double.infinity : minimumWidth,
      height: height,
      child: ElevatedButton(
        onPressed: effectiveOnPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: textColor,
        ),
        child: _child(context),
      ),
    );
  }

  Widget _child(BuildContext context) {
    if (isLoading) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation(Colors.white),
        ),
      );
    }
    return Text(
      label,
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
