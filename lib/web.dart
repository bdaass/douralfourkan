import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';


class ResponsiveScaffold extends StatelessWidget {
  final Widget body;

  const ResponsiveScaffold({Key? key, required this.body}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Get normalized dimensions
    final double maxWidth = ResponsiveLayout.normalizedWidth(context);
    final double maxHeight = ResponsiveLayout.normalizedHeight(context);

    return Scaffold(
      body: Center(
        child: Container(
          width: maxWidth,
          height: maxHeight,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            border: kIsWeb
                ? Border.all(color: Colors.blueAccent, width: 2) // Add border for web clarity
                : null, // No border for native platforms
          ),
          child: body, // Page content goes here
        ),
      ),
    );
  }
}

class ResponsiveLayout {
  static const double phoneWidth = 411; // Typical phone width
  static const double phoneHeight = 815; // Typical phone height

  /// Returns the normalized width
  static double normalizedWidth(BuildContext context) {
    if (kIsWeb) return phoneWidth; // Simulate phone width for web
    return MediaQuery.of(context).size.width; // Use actual device width
  }

  /// Returns the normalized height
  static double normalizedHeight(BuildContext context) {
    if (kIsWeb) return phoneHeight; // Simulate phone height for web
    return MediaQuery.of(context).size.height; // Use actual device height
  }
}
