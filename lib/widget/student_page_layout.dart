import 'package:flutter/material.dart';

import '../static_classes.dart';

/// Responsive spacing and height helpers for student / teacher student-detail pages.
class StudentPageLayout {
  StudentPageLayout._({
    required this.horizontalPadding,
    required this.maxContentWidth,
    required this.contentHeight,
    required this.topInset,
    required this.isWide,
    required this.isCompact,
  });

  final double horizontalPadding;
  final double maxContentWidth;
  final double contentHeight;
  final double topInset;
  final bool isWide;
  final bool isCompact;

  factory StudentPageLayout.of(
    BuildContext context, {
    bool hasTeacherAction = false,
  }) {
    final media = MediaQuery.of(context);
    final width = media.size.width;
    final height = media.size.height;
    final isWide = width >= 900;
    final isCompact = width < 600;

    final topMenu = media.padding.top + kToolbarHeight;
    var reservedTop = topMenu + 6;
    if (hasTeacherAction && globalcurrentusertype == 'teacher') {
      reservedTop += 50;
    }

    var reservedBottom = media.padding.bottom;

    final available = (height - reservedTop - reservedBottom).clamp(240.0, height);

    final hPad = width >= 1200
        ? 40.0
        : width >= 900
            ? 28.0
            : width >= 600
                ? 16.0
                : 12.0;

    final maxW = width >= 1200
        ? 1000.0
        : width >= 900
            ? 880.0
            : width;

    return StudentPageLayout._(
      horizontalPadding: hPad,
      maxContentWidth: maxW,
      contentHeight: available,
      topInset: topMenu,
      isWide: isWide,
      isCompact: isCompact,
    );
  }

  double titleFontSize({double normal = 18, double compact = 16}) =>
      isCompact ? compact : normal;

  double bodyFontSize({double normal = 16, double compact = 14}) =>
      isCompact ? compact : normal;

  /// Height for the main scroll panel below the mode switch / legend.
  double mainPanelHeight({double headerReserve = 92}) =>
      (contentHeight - headerReserve).clamp(280.0, 720.0);

  double subPanelHeight({
    required double panelHeight,
    double ratio = 0.5,
    double min = 200,
    double max = 420,
  }) =>
      (panelHeight * ratio).clamp(min, max);

  /// Centers page content on wide screens.
  Widget constrainContent(Widget child) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxContentWidth),
        child: child,
      ),
    );
  }

  EdgeInsets pagePadding({double vertical = 8}) => EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: vertical,
      );
}
