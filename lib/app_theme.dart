import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'responsive_layout.dart';

/// Shared brand colors used across the app.
class AppColors {
  static const primary = Color(0xFF009688);
  static const primaryDark = Color(0xFF00796B);
  static const primaryDarker = Color(0xFF004D40);
  static const primaryLight = Color(0xFF26A69A);
  static const background = Color(0xFFF0F4F8);
  static const surface = Color(0xFFFFFFFF);
  static const infoBanner = Color(0xFFE0F2F1);
  static const warningBanner = Color(0xFFFFF3E0);
  static const textMuted = Color(0xFF64748B);
}

/// Reusable surfaces for cards, heroes, and stat blocks.
class AppDecorations {
  AppDecorations._();

  static const double cardRadius = 20;
  static const double tileRadius = 18;

  static const LinearGradient heroGradient = LinearGradient(
    colors: [AppColors.primaryDarker, AppColors.primaryDark, AppColors.primaryLight],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );

  static BoxDecoration heroCard() => BoxDecoration(
        gradient: heroGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      );

  static BoxDecoration surfaceCard({Color? accent}) => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(cardRadius),
        border: Border.all(
          color: accent?.withValues(alpha: 0.18) ?? const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      );

  static BoxDecoration iconTile(Color color, {double radius = 16}) =>
      BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(radius),
      );

  static BoxDecoration accentTopBar(Color color) => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(tileRadius),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.1),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      );
}

/// Centralized asset paths.
class AppAssets {
  static const logo = 'assets/logo.png';
  static const gradeIcon = 'assets/gradeicon.png';
  static const menuLogo = 'assets/logo.png';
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
      visualDensity:
          onWeb ? VisualDensity.standard : VisualDensity.compact,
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
            fontSize: onWeb ? 15 : r.sp(15, desktop: 16),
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
            fontSize: onWeb ? 15 : r.sp(15, desktop: 16),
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
        labelStyle: TextStyle(fontSize: onWeb ? 15 : r.sp(14, desktop: 16)),
        hintStyle: TextStyle(fontSize: onWeb ? 15 : r.sp(14, desktop: 16)),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: TextStyle(
          fontSize: onWeb ? 15 : r.sp(15, desktop: 17),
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
          fontSize: onWeb ? 17 : r.sp(16, desktop: 18),
        ),
        subtitleTextStyle: textTheme.bodyMedium?.copyWith(
          fontSize: onWeb ? 15 : r.sp(14, desktop: 16),
        ),
      ),
    );
  }

  static ThemeData get light => lightForWidth(390);
}

/// Shared loading and confirmation dialogs.
class AppDialogs {
  AppDialogs._();

  static BuildContext? _loadingDialogContext;

  /// Shows a blocking loading overlay. Completes once the dialog is on-screen
  /// (not when it is dismissed — use [hideLoading] for that).
  static Future<void> showLoading(
    BuildContext context, {
    String message = 'جاري التحميل...',
    String? subtitle,
  }) async {
    if (!context.mounted) return;

    final shown = Completer<void>();
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black54,
        useRootNavigator: true,
        builder: (ctx) {
          _loadingDialogContext = ctx;
          if (!shown.isCompleted) shown.complete();
          return PopScope(
            canPop: false,
            child: Center(
              child: Material(
                color: Colors.transparent,
                elevation: 8,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 36),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 38,
                        height: 38,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          height: 1.4,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          subtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ).whenComplete(() => _loadingDialogContext = null),
    );
    await shown.future;
  }

  static void hideLoading([BuildContext? fallbackContext]) {
    final loadingContext = _loadingDialogContext;
    if (loadingContext == null) return;

    _loadingDialogContext = null;
    try {
      final navigator = Navigator.of(loadingContext, rootNavigator: true);
      if (navigator.canPop()) {
        navigator.pop();
      }
    } catch (_) {
      // Overlay may already be gone.
    }
  }

  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'تأكيد',
    String cancelLabel = 'إلغاء',
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, textAlign: TextAlign.center),
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(height: 1.5),
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(backgroundColor: Colors.red.shade700)
                : null,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}
