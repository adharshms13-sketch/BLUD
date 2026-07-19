import 'package:flutter/material.dart';

/// A consistent gradient background used across all pages in the app.
///
/// Wrap any page's body content with this widget to apply the unified
/// gradient background. Uses a warm, deep-red tone that keeps white text
/// and white cards highly readable.
class AppBackground extends StatelessWidget {
  final Widget child;

  const AppBackground({super.key, required this.child});

  /// The app-wide gradient colors for reuse.
  static const List<Color> gradientColors = [
    Color(0xFF2B0A0A), // deep blood-black (top)
    Color(0xFF4A0E0E), // dark crimson
    Color(0xFF5E1414), // rich maroon
    Color(0xFF3A0C0C), // dark wine (bottom)
  ];

  /// The app-wide gradient decoration — use this if you need the raw
  /// [BoxDecoration] (e.g. for a Container or Scaffold background).
  static const BoxDecoration gradientDecoration = BoxDecoration(
    gradient: LinearGradient(
      colors: gradientColors,
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: [0.0, 0.3, 0.65, 1.0],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: gradientDecoration,
      child: child,
    );
  }
}
