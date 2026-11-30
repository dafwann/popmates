import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Shared Popmates popcorn bucket mascot illustration with a gentle looping
/// float/tilt animation.
/// Used in Screen 01 Login and on the Now Popping banner card.
class PopcornMascot extends StatefulWidget {
  const PopcornMascot({
    super.key,
    this.width = 120,
    this.height = 148,
    this.animate = true,
  });

  final double width;
  final double height;
  final bool animate;

  @override
  State<PopcornMascot> createState() => _PopcornMascotState();
}

class _PopcornMascotState extends State<PopcornMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    if (widget.animate) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant PopcornMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate != oldWidget.animate) {
      if (widget.animate) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
        _controller.value = 0;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final painterWidget = CustomPaint(
      size: Size(widget.width, widget.height),
      painter: PopcornMascotPainter(),
    );

    if (!widget.animate) return painterWidget;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOutSine.transform(_controller.value);
        final dy = -4.0 * math.sin(t * math.pi);
        final angle = -0.04 + (0.08 * t);
        final scale = 0.98 + (0.04 * math.sin(t * math.pi));

        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.rotate(
            angle: angle,
            child: Transform.scale(
              scale: scale,
              child: child,
            ),
          ),
        );
      },
      child: painterWidget,
    );
  }
}

class PopcornMascotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 120;
    final sy = size.height / 148;
    canvas.scale(sx, sy);

    // 1. Soft ground shadow beneath the bucket
    final shadowPaint = Paint()
      ..color = AppColors.ink.withValues(alpha: 0.08)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawOval(
      const Rect.fromLTWH(26, 139, 68, 8),
      shadowPaint,
    );

    // 2. Fluffy popcorn kernels (back layer -> front layer)
    final kernelFill = Paint()
      ..color = AppColors.cream
      ..style = PaintingStyle.fill;
    final kernelInnerGlow = Paint()
      ..color = const Color(0xFFFFFBF2)
      ..style = PaintingStyle.fill;
    final kernelButterAccent = Paint()
      ..color = AppColors.butter.withValues(alpha: 0.45)
      ..style = PaintingStyle.fill;
    final kernelStroke = Paint()
      ..color = AppColors.butter
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final backKernels = [
      (const Offset(34, 42), 16.0),
      (const Offset(86, 42), 16.0),
      (const Offset(60, 26), 19.0),
    ];

    for (final (center, radius) in backKernels) {
      canvas.drawCircle(center, radius, kernelFill);
      canvas.drawCircle(center, radius, kernelStroke);
    }

    final midKernels = [
      (const Offset(24, 53), 14.5),
      (const Offset(96, 53), 14.5),
      (const Offset(45, 36), 16.5),
      (const Offset(75, 36), 16.5),
    ];

    for (final (center, radius) in midKernels) {
      canvas.drawCircle(center, radius, kernelFill);
      canvas.drawCircle(
        center + Offset(-radius * 0.22, -radius * 0.22),
        radius * 0.55,
        kernelInnerGlow,
      );
      canvas.drawCircle(center, radius, kernelStroke);
    }

    final frontKernels = [
      (const Offset(42, 54), 15.0),
      (const Offset(78, 54), 15.0),
      (const Offset(60, 49), 17.0),
    ];

    for (final (center, radius) in frontKernels) {
      canvas.drawCircle(center, radius, kernelFill);
      canvas.drawCircle(
        center + Offset(radius * 0.15, radius * 0.22),
        radius * 0.48,
        kernelButterAccent,
      );
      canvas.drawCircle(
        center + Offset(-radius * 0.24, -radius * 0.24),
        radius * 0.52,
        kernelInnerGlow,
      );
      canvas.drawCircle(center, radius, kernelStroke);
    }

    // 3. Bucket body with rounded bottom corners
    final bucketPath = Path()
      ..moveTo(14, 62)
      ..lineTo(106, 62)
      ..lineTo(94, 132)
      ..quadraticBezierTo(93, 141, 84, 141)
      ..lineTo(36, 141)
      ..quadraticBezierTo(27, 141, 26, 132)
      ..close();

    final bucketPaint = Paint()..color = AppColors.red;
    canvas.drawPath(bucketPath, bucketPaint);

    // Clip stripes cleanly inside the bucket silhouette
    canvas.save();
    canvas.clipPath(bucketPath);

    final stripePaint = Paint()..color = Colors.white.withValues(alpha: 0.92);

    final leftStripe = Path()
      ..moveTo(29, 62)
      ..lineTo(42, 62)
      ..lineTo(46, 142)
      ..lineTo(35, 142)
      ..close();

    final centerStripe = Path()
      ..moveTo(53.5, 62)
      ..lineTo(66.5, 62)
      ..lineTo(65.5, 142)
      ..lineTo(54.5, 142)
      ..close();

    final rightStripe = Path()
      ..moveTo(78, 62)
      ..lineTo(91, 62)
      ..lineTo(85, 142)
      ..lineTo(74, 142)
      ..close();

    canvas.drawPath(leftStripe, stripePaint);
    canvas.drawPath(centerStripe, stripePaint);
    canvas.drawPath(rightStripe, stripePaint);

    final rimShadowPaint = Paint()
      ..color = const Color(0xFF9E1020).withValues(alpha: 0.28);
    canvas.drawRect(const Rect.fromLTWH(10, 62, 100, 6), rimShadowPaint);

    canvas.restore();

    // 4. Rounded bucket rim at the top
    final rimRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(10, 56, 100, 10),
      const Radius.circular(5),
    );
    canvas.drawRRect(rimRect, Paint()..color = AppColors.red);

    final rimHighlight = RRect.fromRectAndRadius(
      const Rect.fromLTWH(14, 57.5, 92, 2.2),
      const Radius.circular(1.1),
    );
    canvas.drawRRect(
      rimHighlight,
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
