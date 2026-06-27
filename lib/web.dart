import 'package:flutter/material.dart';

/// Wraps page content to fill the available screen on phone, tablet, and desktop.
class ResponsiveScaffold extends StatelessWidget {
  final Widget body;

  const ResponsiveScaffold({super.key, required this.body});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(child: body),
    );
  }
}

class ResponsiveLayout {
  static bool isWideScreen(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= 900;
  }
}
