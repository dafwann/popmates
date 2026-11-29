import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.red,
      onPrimary: Colors.white,
      primaryContainer: AppColors.cream,
      onPrimaryContainer: AppColors.ink,
      secondary: AppColors.butter,
      onSecondary: AppColors.ink,
      secondaryContainer: AppColors.warmGray,
      onSecondaryContainer: AppColors.ink,
      error: AppColors.brightRed,
      onError: Colors.white,
      surface: AppColors.background,
      onSurface: AppColors.ink,
      surfaceContainerHighest: AppColors.warmGray,
      onSurfaceVariant: AppColors.muted,
      outline: AppColors.line,
    );

    final base = ThemeData(colorScheme: colorScheme);
    final textTheme = GoogleFonts.bricolageGrotesqueTextTheme(base.textTheme)
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);

    return base.copyWith(
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.bricolageGrotesque(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        iconTheme: const IconThemeData(color: AppColors.ink),
      ),
      // Pill-shaped filled button
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.red,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.line,
          disabledForegroundColor: AppColors.muted,
          shape: const StadiumBorder(),
          minimumSize: const Size.fromHeight(52),
          textStyle: GoogleFonts.bricolageGrotesque(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
          elevation: 0,
        ),
      ),
      // Pill-shaped outlined button
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.red,
          side: const BorderSide(color: AppColors.red),
          shape: const StadiumBorder(),
          minimumSize: const Size.fromHeight(52),
          textStyle: GoogleFonts.bricolageGrotesque(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      // Pill-shaped text field
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.warmGray,
        hintStyle: GoogleFonts.bricolageGrotesque(
          color: AppColors.muted,
          fontSize: 15,
        ),
        labelStyle: GoogleFonts.bricolageGrotesque(
          color: AppColors.muted,
          fontSize: 15,
        ),
        floatingLabelStyle: GoogleFonts.bricolageGrotesque(
          color: AppColors.red,
          fontSize: 12,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(100),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(100),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(100),
          borderSide: const BorderSide(color: AppColors.red, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(100),
          borderSide: const BorderSide(color: AppColors.brightRed, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(100),
          borderSide: const BorderSide(color: AppColors.brightRed, width: 2),
        ),
        errorStyle: GoogleFonts.bricolageGrotesque(
          color: AppColors.brightRed,
          fontSize: 12,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.line),
        ),
        margin: EdgeInsets.zero,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.warmGray,
        selectedColor: AppColors.red,
        labelStyle: GoogleFonts.bricolageGrotesque(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        shape: const StadiumBorder(),
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.red,
        unselectedItemColor: AppColors.muted,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        showUnselectedLabels: true,
      ),
      extensions: const [AppThemeExtension.light],
    );
  }
}
