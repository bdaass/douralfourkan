import 'package:flutter/material.dart';

import '../responsive_layout.dart';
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
    required this.responsive,
  });

  final double horizontalPadding;
  final double maxContentWidth;
  final double contentHeight;
  final double topInset;
  final bool isWide;
  final bool isCompact;
  final AppResponsive responsive;

  factory StudentPageLayout.of(
    BuildContext context, {
    bool hasTeacherAction = false,
  }) {
    final r = AppResponsive.of(context);
    final media = MediaQuery.of(context);
    final height = media.size.height;

    final topMenu = media.padding.top + r.sp(56, desktop: 64);
    var reservedTop = topMenu + 6;
    if (hasTeacherAction && globalcurrentusertype == 'teacher') {
      reservedTop += r.sp(50, desktop: 56);
    }

    final reservedBottom = media.padding.bottom;
    final available =
        (height - reservedTop - reservedBottom).clamp(280.0, height);

    return StudentPageLayout._(
      horizontalPadding: r.horizontalPadding,
      maxContentWidth: r.isPhone ? media.size.width : r.shellMaxWidth,
      contentHeight: available,
      topInset: topMenu,
      isWide: r.isDesktop,
      isCompact: r.isPhone,
      responsive: r,
    );
  }

  double titleFontSize({double normal = 18, double compact = 16}) {
    if (isCompact) return compact;
    return responsive.sp(normal, tablet: normal + 1, desktop: normal + 3);
  }

  double bodyFontSize({double normal = 16, double compact = 14}) {
    if (isCompact) return compact;
    return responsive.sp(normal, tablet: normal + 1, desktop: normal + 2);
  }

  double mainPanelHeight({double headerReserve = 92}) =>
      (contentHeight - headerReserve).clamp(280.0, 820.0);

  double subPanelHeight({
    required double panelHeight,
    double ratio = 0.5,
    double min = 200,
    double max = 420,
  }) =>
      (panelHeight * ratio).clamp(min, max);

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
