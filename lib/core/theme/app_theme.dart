import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static ThemeData get light {
    final textTheme = GoogleFonts.interTextTheme().apply(
      bodyColor: AppColors.darkPetrol,
      displayColor: AppColors.darkPetrol,
    );

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.white,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryGreen,
        primary: AppColors.primaryGreen,
        onPrimary: AppColors.darkPetrol,
        secondary: AppColors.darkPetrol,
        surface: AppColors.white,
      ),
      textTheme: textTheme.copyWith(
        // Brand display moments only (e.g. "eTem!" headlines).
        displayLarge: textTheme.displayLarge?.copyWith(
          color: AppColors.darkPetrol,
          fontSize: 29,
          height: 1.1,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
        headlineMedium: textTheme.headlineMedium?.copyWith(
          color: AppColors.darkPetrol,
          fontSize: 28,
          fontWeight: FontWeight.w700,
        ),
        bodyMedium: textTheme.bodyMedium?.copyWith(
          color: AppColors.darkPetrol,
        ),
      ),
    );
  }
}
