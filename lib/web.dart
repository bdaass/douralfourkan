import 'package:flutter/material.dart';

import 'responsive_layout.dart';

/// Wraps page content with optional max-width centering on tablet/desktop web.
class ResponsiveScaffold extends StatelessWidget {
  final Widget body;
  final bool constrainWidth;

  const ResponsiveScaffold({
    super.key,
    required this.body,
    this.constrainWidth = true,
  });

  @override
  Widget build(BuildContext context) {
    final r = AppResponsive.of(context);

    Widget content = body;
    if (constrainWidth && !r.isPhone) {
      content = Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: r.shellMaxWidth),
          child: SizedBox(width: double.infinity, child: body),
        ),
      );
    }

    return Scaffold(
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
