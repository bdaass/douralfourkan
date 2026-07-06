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
  static const instituteLogo = 'assets/logo1.png';

  static const donate1 = 'assets/donate-1.jpg';
  static const donate2 = 'assets/donate-2.jpg';
  static const donate3 = 'assets/donate-3.jpg';
  static const donate4 = 'assets/donate-4.jpg';
  static const donate5 = 'assets/donate-5.jpg';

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
    final onWeb = r.isWebsite;
    final fieldRadius = onWeb ? 8.0 : 12.0;
    final buttonRadius = onWeb ? 8.0 : 12.0;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        onPrimary: Colors.white,
        surface: Colors.white,
        onSurface: Colors.black87,
      ),
      visualDensity: onWeb
          ? VisualDensity.compact
          : (r.isDesktop ? VisualDensity.standard : VisualDensity.compact),
    );

    final textTheme = GoogleFonts.notoNaskhArabicTextTheme(base.textTheme)
        .apply(
      bodyColor: Colors.black87,
      displayColor: Colors.black87,
    );

    final buttonPadding = onWeb
        ? const EdgeInsets.symmetric(horizontal: 18, vertical: 10)
        : EdgeInsets.symmetric(
            horizontal: 20,
            vertical: r.sp(12, desktop: 14),
          );
    final buttonMinSize = onWeb ? const Size(0, 38) : const Size(64, 44);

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
        toolbarHeight: onWeb ? r.sp(56, desktop: 60) : r.sp(56, desktop: 64),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonMinSize,
          padding: buttonPadding,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: TextStyle(
            fontSize: onWeb ? 14 : r.sp(15, desktop: 16),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: buttonMinSize,
          padding: buttonPadding,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: TextStyle(
            fontSize: onWeb ? 14 : r.sp(15, desktop: 16),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonMinSize,
          padding: buttonPadding,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: TextStyle(fontSize: onWeb ? 14 : r.sp(14, desktop: 15)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          padding: onWeb
              ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
              : const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: TextStyle(
            fontSize: onWeb ? 14 : r.sp(14, desktop: 15),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: onWeb,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(fieldRadius)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(fieldRadius),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(fieldRadius),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: onWeb ? 12 : 16,
          vertical: onWeb ? 10 : r.sp(14, desktop: 16),
        ),
        labelStyle: TextStyle(fontSize: onWeb ? 13 : r.sp(14, desktop: 16)),
        hintStyle: TextStyle(fontSize: onWeb ? 13 : r.sp(14, desktop: 16)),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: TextStyle(
          fontSize: onWeb ? 14 : r.sp(15, desktop: 17),
          color: Colors.black87,
        ),
        menuStyle: MenuStyle(
          maximumSize: WidgetStatePropertyAll(
            Size(r.controlMaxWidth, 320),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(fieldRadius)),
          ),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        labelStyle: TextStyle(fontSize: onWeb ? 13 : r.sp(14, desktop: 15)),
        padding: onWeb
            ? const EdgeInsets.symmetric(horizontal: 8, vertical: 2)
            : base.chipTheme.padding,
      ),
      listTileTheme: ListTileThemeData(
        dense: onWeb,
        minVerticalPadding: onWeb ? 4 : null,
        titleTextStyle: textTheme.titleMedium?.copyWith(
          fontSize: onWeb ? 15 : r.sp(16, desktop: 18),
        ),
        subtitleTextStyle: textTheme.bodyMedium?.copyWith(
          fontSize: onWeb ? 13 : r.sp(14, desktop: 16),
        ),
      ),
    );
  }

  static ThemeData get light => lightForWidth(390);
}
