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

    final kernelFill = Paint()
      ..color = AppColors.cream
      ..style = PaintingStyle.fill;
    final kernelStroke = Paint()
      ..color = AppColors.butter
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final kernels = [
      (const Offset(26, 34), 20.0),
      (const Offset(60, 22), 23.0),
      (const Offset(94, 34), 20.0),
      (const Offset(44, 46), 19.0),
      (const Offset(77, 46), 19.0),
    ];

    for (final (center, radius) in kernels) {
      canvas.drawCircle(center, radius, kernelFill);
      canvas.drawCircle(center, radius, kernelStroke);
    }

    // Bucket body
    final bucketPaint = Paint()..color = AppColors.red;
    final bucketPath = Path()
      ..moveTo(10, 62)
      ..lineTo(110, 62)
      ..lineTo(96, 144)
      ..lineTo(24, 144)
      ..close();
    canvas.drawPath(bucketPath, bucketPaint);

    // Stripes
    final stripePaint = Paint()..color = Colors.white.withValues(alpha: 0.88);
    final stripe1 = Path()
      ..moveTo(28, 62)
      ..lineTo(42, 62)
      ..lineTo(39, 144)
      ..lineTo(28, 144)
      ..close();
    final stripe2 = Path()
      ..moveTo(53, 62)
      ..lineTo(67, 62)
      ..lineTo(65, 144)
      ..lineTo(55, 144)
      ..close();
    final stripe3 = Path()
      ..moveTo(78, 62)
      ..lineTo(92, 62)
      ..lineTo(90, 144)
      ..lineTo(79, 144)
      ..close();
    canvas.drawPath(stripe1, stripePaint);
    canvas.drawPath(stripe2, stripePaint);
    canvas.drawPath(stripe3, stripePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
