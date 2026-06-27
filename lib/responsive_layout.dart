import 'package:flutter/material.dart';

/// Screen-size buckets used across the app.
enum AppScreenSize { phone, tablet, desktop, wide }

/// Shared responsive metrics for web, tablet, and phone layouts.
class AppResponsive {
  AppResponsive._(this.width, this.height);

  final double width;
  final double height;

  static AppResponsive of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return AppResponsive._(size.width, size.height);
  }

  static AppResponsive fromWidth(double width) =>
      AppResponsive._(width, 800);

  AppScreenSize get screenSize {
    if (width >= 1400) return AppScreenSize.wide;
    if (width >= 900) return AppScreenSize.desktop;
    if (width >= 600) return AppScreenSize.tablet;
    return AppScreenSize.phone;
  }

  bool get isPhone => screenSize == AppScreenSize.phone;
  bool get isTablet => screenSize == AppScreenSize.tablet;
  bool get isDesktop => screenSize == AppScreenSize.desktop || isWide;
  bool get isWide => screenSize == AppScreenSize.wide;

  /// Max width for the whole app shell on large screens.
  double get shellMaxWidth {
    switch (screenSize) {
      case AppScreenSize.wide:
        return 1400;
      case AppScreenSize.desktop:
        return 1280;
      case AppScreenSize.tablet:
        return 960;
      case AppScreenSize.phone:
        return width;
    }
  }

  /// Max width for form controls (dropdowns, narrow fields).
  double get controlMaxWidth {
    if (isPhone) return width;
    if (isTablet) return 520;
    return 440;
  }

  /// Max width for auth / narrow cards (login, dialogs).
  double get cardMaxWidth {
    if (isPhone) return 480;
    if (isTablet) return 520;
    return 560;
  }

  double get horizontalPadding {
    switch (screenSize) {
      case AppScreenSize.wide:
        return 40;
      case AppScreenSize.desktop:
        return 32;
      case AppScreenSize.tablet:
        return 24;
      case AppScreenSize.phone:
        return 16;
    }
  }

  /// Global text scale applied via [MaterialApp.builder] on larger screens.
  double get textScale {
    switch (screenSize) {
      case AppScreenSize.wide:
        return 1.14;
      case AppScreenSize.desktop:
        return 1.1;
      case AppScreenSize.tablet:
        return 1.04;
      case AppScreenSize.phone:
        return 1.0;
    }
  }

  /// Pick a value by screen size.
  double sp(
    double phone, {
    double? tablet,
    double? desktop,
    double? wide,
  }) {
    switch (screenSize) {
      case AppScreenSize.wide:
        return wide ?? desktop ?? tablet ?? phone;
      case AppScreenSize.desktop:
        return desktop ?? tablet ?? phone;
      case AppScreenSize.tablet:
        return tablet ?? phone;
      case AppScreenSize.phone:
        return phone;
    }
  }

  int get gridColumns {
    if (width >= 1100) return 4;
    if (width >= 820) return 3;
    if (width >= 560) return 2;
    return 2;
  }

  EdgeInsets get pagePadding =>
      EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 16);

  Widget constrainContent(Widget child, {double? maxWidth}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth ?? shellMaxWidth,
        ),
        child: child,
      ),
    );
  }

  Widget constrainControl(Widget child, {Alignment alignment = Alignment.centerRight}) {
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: controlMaxWidth),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}

extension ResponsiveBuildContext on BuildContext {
  AppResponsive get responsive => AppResponsive.of(this);
}
