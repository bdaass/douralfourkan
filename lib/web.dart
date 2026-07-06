import 'package:flutter/material.dart';

import 'responsive_layout.dart';
import 'widget/web_layout.dart';

/// Wraps page content with optional max-width centering on tablet/desktop web.
class ResponsiveScaffold extends StatelessWidget {
  final Widget body;
  final bool constrainWidth;
  final Color? backgroundColor;

  const ResponsiveScaffold({
    super.key,
    required this.body,
    this.constrainWidth = true,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final r = AppResponsive.of(context);
    final isWebsite = WebLayout.isWebsite(context);

    Widget content = body;
    if (constrainWidth && (!r.isPhone || isWebsite)) {
      content = Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: r.shellMaxWidth),
          child: SizedBox(width: double.infinity, child: body),
        ),
      );
    }

    return Scaffold(
      backgroundColor: backgroundColor ?? WebLayout.pageBackground(context),
      body: SizedBox.expand(child: content),
    );
  }
}

class ResponsiveLayout {
  static bool isWideScreen(BuildContext context) {
    return AppResponsive.of(context).isDesktop;
  }

  static bool isPhone(BuildContext context) {
    return AppResponsive.of(context).isPhone;
  }
}
