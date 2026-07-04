import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'responsive_layout.dart';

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
  static const instituteLogo = 'assets/web/logo1.png';

  static const service1 = 'assets/web/service-1.jpg';
  static const service2 = 'assets/web/service-2.jpg';
  static const service3 = 'assets/web/service-3.jpg';

  static const donate1 = 'assets/web/donate-1.jpg';
  static const donate2 = 'assets/web/donate-2.jpg';
  static const donate3 = 'assets/web/donate-3.jpg';
  static const donate4 = 'assets/web/donate-4.jpg';
  static const donate5 = 'assets/web/donate-5.jpg';

  static const galleryImages = [
    'assets/web/gallery-5.jpg',
    'assets/web/gallery-1.jpg',
    'assets/web/gallery-2.jpg',
    'assets/web/gallery-6.jpg',
    'assets/web/gallery-7.jpg',
    'assets/web/gallery-3.jpg',
    'assets/web/gallery-4.jpg',
    'assets/web/gallery-8.jpg',
  ];

  static String genderIcon(String? gender) =>
      gender == 'أنثى' ? 'assets/girlicon.png' : 'assets/boyicon.png';
}

/// Application-wide Material theme.
class AppTheme {
  static ThemeData lightFor(BuildContext context) =>
      _buildTheme(AppResponsive.of(context));

  static ThemeData lightForWidth(double width) =>
      _buildTheme(AppResponsive.fromWidth(width));

  static ThemeData _buildTheme(AppResponsive r) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        onPrimary: Colors.white,
        surface: Colors.white,
        onSurface: Colors.black87,
      ),
      visualDensity:
          r.isDesktop ? VisualDensity.standard : VisualDensity.compact,
    );

    final textTheme = GoogleFonts.notoNaskhArabicTextTheme(base.textTheme)
        .apply(
      bodyColor: Colors.black87,
      displayColor: Colors.black87,
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: AppColors.primaryDark,
        foregroundColor: Colors.white,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: r.sp(18, tablet: 20, desktop: 22),
        ),
        toolbarHeight: r.sp(56, desktop: 64),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: r.sp(14, desktop: 16),
        ),
        labelStyle: TextStyle(fontSize: r.sp(14, desktop: 16)),
        hintStyle: TextStyle(fontSize: r.sp(14, desktop: 16)),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: TextStyle(
          fontSize: r.sp(15, desktop: 17),
          color: Colors.black87,
        ),
        menuStyle: MenuStyle(
          maximumSize: WidgetStatePropertyAll(
            Size(r.controlMaxWidth, 320),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        labelStyle: TextStyle(fontSize: r.sp(14, desktop: 15)),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: textTheme.titleMedium?.copyWith(
          fontSize: r.sp(16, desktop: 18),
        ),
        subtitleTextStyle: textTheme.bodyMedium?.copyWith(
          fontSize: r.sp(14, desktop: 16),
        ),
      ),
    );
  }

  static ThemeData get light => lightForWidth(390);
}
