import 'package:flutter/material.dart';

// ─── Design Tokens ────────────────────────────────────────────────────────────

class AppColors {
  AppColors._();

  static const red = Color(0xFFC9182B);
  static const brightRed = Color(0xFFE52B38);
  static const cream = Color(0xFFFFF0D8);
  static const butter = Color(0xFFFFD36A);
  static const background = Color(0xFFFFF9F3);
  static const warmGray = Color(0xFFF4F1ED);
  static const ink = Color(0xFF292525);
  static const muted = Color(0xFF817B78);
  static const line = Color(0xFFE9E2DC);
  static const green = Color(0xFF3B7D62);

  // State colours for plan cards
  static const statePending = butter;
  static const stateAccepted = green;
  static const stateDeclined = brightRed;
  static const stateCanceled = warmGray; // "abu" = WarmGray (DECISIONS.md)
  static const stateFinished = ink;
}

// ─── ThemeExtension ───────────────────────────────────────────────────────────

class AppThemeExtension extends ThemeExtension<AppThemeExtension> {
  const AppThemeExtension({
    required this.red,
    required this.brightRed,
    required this.cream,
    required this.butter,
    required this.background,
    required this.warmGray,
    required this.ink,
    required this.muted,
    required this.line,
    required this.green,
    required this.cardRadius,
    required this.pillRadius,
  });

  final Color red;
  final Color brightRed;
  final Color cream;
  final Color butter;
  final Color background;
  final Color warmGray;
  final Color ink;
  final Color muted;
  final Color line;
  final Color green;
  final BorderRadius cardRadius;
  final BorderRadius pillRadius;

  static const light = AppThemeExtension(
    red: AppColors.red,
    brightRed: AppColors.brightRed,
    cream: AppColors.cream,
    butter: AppColors.butter,
    background: AppColors.background,
    warmGray: AppColors.warmGray,
    ink: AppColors.ink,
    muted: AppColors.muted,
    line: AppColors.line,
    green: AppColors.green,
    cardRadius: BorderRadius.all(Radius.circular(20)),
    pillRadius: BorderRadius.all(Radius.circular(100)),
  );

  @override
  AppThemeExtension copyWith({
    Color? red,
    Color? brightRed,
    Color? cream,
    Color? butter,
    Color? background,
    Color? warmGray,
    Color? ink,
    Color? muted,
    Color? line,
    Color? green,
    BorderRadius? cardRadius,
    BorderRadius? pillRadius,
  }) {
    return AppThemeExtension(
      red: red ?? this.red,
      brightRed: brightRed ?? this.brightRed,
      cream: cream ?? this.cream,
      butter: butter ?? this.butter,
      background: background ?? this.background,
      warmGray: warmGray ?? this.warmGray,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      line: line ?? this.line,
      green: green ?? this.green,
      cardRadius: cardRadius ?? this.cardRadius,
      pillRadius: pillRadius ?? this.pillRadius,
    );
  }

  @override
  AppThemeExtension lerp(AppThemeExtension? other, double t) {
    if (other == null) return this;
    return AppThemeExtension(
      red: Color.lerp(red, other.red, t)!,
      brightRed: Color.lerp(brightRed, other.brightRed, t)!,
      cream: Color.lerp(cream, other.cream, t)!,
      butter: Color.lerp(butter, other.butter, t)!,
      background: Color.lerp(background, other.background, t)!,
      warmGray: Color.lerp(warmGray, other.warmGray, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      green: Color.lerp(green, other.green, t)!,
      cardRadius: BorderRadius.lerp(cardRadius, other.cardRadius, t)!,
      pillRadius: BorderRadius.lerp(pillRadius, other.pillRadius, t)!,
    );
  }
}

// ─── Helper extension on BuildContext ─────────────────────────────────────────

extension AppThemeExtensionX on BuildContext {
  AppThemeExtension get appTheme =>
      Theme.of(this).extension<AppThemeExtension>()!;
}
