import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../providers/auth_provider.dart';

/// Screen 01 Login (SRS v2.1 FR-01, FR-40; Table 5).
///
/// Displays Popmates mascot/logo and a single "Lanjut dengan Google" button.
/// No email/password fields, no Register or Forgot Password links.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isLoading = auth.isSigningIn;
    final error = auth.loginError;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Popmates Mascot (matching Figma 01-Login)
                  Center(
                    child: CustomPaint(
                      size: const Size(120, 148),
                      painter: _PopcornMascotPainter(),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Tagline
                  const Text(
                    'PICK IT. PLAN IT. POP IT.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.red,
                      letterSpacing: 2.5,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // App Title
                  const Text(
                    'Popmates',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Jadwalkan nonton film bareng temanmu\ndengan mudah dan seru.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: AppColors.muted,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Friendly error banner (cancelled, network error, rejected, config error)
                  if (error != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDECEC),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.brightRed.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.brightRed,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              error,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.ink,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // Single CTA: Lanjut dengan Google
                  SizedBox(
                    height: 54,
                    child: ElevatedButton(
                      onPressed: isLoading
                          ? null
                          : () => context.read<AuthProvider>().signInWithGoogle(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.ink,
                        disabledBackgroundColor: AppColors.warmGray,
                        disabledForegroundColor: AppColors.muted,
                        elevation: 0,
                        shape: const StadiumBorder(
                          side: BorderSide(color: AppColors.line, width: 1.2),
                        ),
                      ),
                      child: isLoading
                          ? FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: AppColors.red,
                                    ),
                                  ),
                                  SizedBox(width: 12),
                                  Text(
                                    'Menghubungkan ke Google...',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CachedNetworkImage(
                                    imageUrl:
                                        'https://raw.githubusercontent.com/lobehub/lobe-icons/refs/heads/master/packages/static-png/light/google-color.png',
                                    width: 22,
                                    height: 22,
                                    fit: BoxFit.contain,
                                    placeholder: (_, __) => const SizedBox(
                                      width: 22,
                                      height: 22,
                                    ),
                                    errorWidget: (_, __, ___) => Container(
                                      width: 22,
                                      height: 22,
                                      decoration: const BoxDecoration(
                                        color: AppColors.cream,
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: const Text(
                                        'G',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.red,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Text(
                                    'Lanjut dengan Google',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PopcornMascotPainter extends CustomPainter {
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

    // Symmetrical converging stripes matching bucket taper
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

    // Subtle shadow right below the rim for depth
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
