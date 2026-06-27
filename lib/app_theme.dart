import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Shared brand colors used across the app.
class AppColors {
  static const primary = Color(0xFF009688);
  static const primaryDark = Color(0xFF00796B);
  static const primaryDarker = Color(0xFF004D40);
  static const background = Color(0xFFF5F7FA);
  static const infoBanner = Color(0xFFE0F2F1);
  static const warningBanner = Color(0xFFFFF3E0);
}

/// Centralized asset paths.
class AppAssets {
  static const logo = 'assets/logo.png';
  static const gradeIcon = 'assets/gradeicon.png';
  static const menuLogo = 'assets/logointaige.png';
  static const branchesMap = 'assets/branches_list.jpg';

  static String genderIcon(String? gender) =>
      gender == 'أنثى' ? 'assets/girlicon.png' : 'assets/boyicon.png';
}

/// Application-wide Material theme.
class AppTheme {
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        onPrimary: Colors.white,
        surface: Colors.white,
        onSurface: Colors.black87,
      ),
    );

    return base.copyWith(
      textTheme: GoogleFonts.notoNaskhArabicTextTheme(base.textTheme),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: AppColors.primaryDark,
        foregroundColor: Colors.white,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}
