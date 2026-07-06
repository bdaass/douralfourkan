import 'package:flutter/foundation.dart' show kIsWeb;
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

  /// True on Flutter web at tablet/desktop widths — use website layouts.
  bool get isWebsite => kIsWeb && width >= 768;

  /// Max width for the whole app shell on large screens.
  double get shellMaxWidth {
    if (isWebsite) return width;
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
    if (isWebsite) {
      if (isWide) return 300;
      if (isDesktop) return 280;
      return 260;
    }
    if (isPhone) return width;
    if (isTablet) return 520;
    return 440;
  }

  /// Max width for stacked form sections on the public website.
  double get formMaxWidth {
    if (isWebsite) {
      if (isWide) return 520;
      if (isDesktop) return 480;
      return 420;
    }
    return controlMaxWidth;
  }

  /// Max width for primary action buttons on the website.
  double get buttonMaxWidth {
    if (isWebsite) return 220;
    return double.infinity;
  }

  /// Max width for auth / narrow cards (login, dialogs).
  double get cardMaxWidth {
    if (isPhone) return 480;
    if (isTablet) return 520;
    return 560;
  }

  double get horizontalPadding {
    if (isWebsite) {
      switch (screenSize) {
        case AppScreenSize.wide:
          return 48;
        case AppScreenSize.desktop:
          return 40;
        case AppScreenSize.tablet:
          return 32;
        case AppScreenSize.phone:
          return 16;
      }
    }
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
    if (isWebsite) {
      switch (screenSize) {
        case AppScreenSize.wide:
          return 1.12;
        case AppScreenSize.desktop:
          return 1.10;
        case AppScreenSize.tablet:
          return 1.06;
        case AppScreenSize.phone:
          return 1.0;
      }
    }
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
    if (isWebsite) {
      if (width >= 1200) return 4;
      if (width >= 900) return 3;
      return 2;
    }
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
    if (isWebsite) {
      return Align(
        alignment: alignment,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: controlMaxWidth),
          child: child,
        ),
      );
    }

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: controlMaxWidth),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }

  Widget constrainForm(Widget child, {Alignment alignment = Alignment.centerRight}) {
    if (!isWebsite) {
      return SizedBox(width: double.infinity, child: child);
    }

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: formMaxWidth),
        child: child,
      ),
    );
  }
}

extension ResponsiveBuildContext on BuildContext {
  AppResponsive get responsive => AppResponsive.of(this);
}
