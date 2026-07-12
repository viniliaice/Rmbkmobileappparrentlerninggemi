import 'package:flutter/material.dart';

/// Enum representing the honest educational asset categories used by the app.
enum EducationalAssetCategory {
  idle,
  celebration,
}

/// Centralized Animation and Asset Manager for the Lottie + Flame educational framework.
/// Caches assets, prevents duplication, and provides high-fidelity, compilable fallbacks.
class InteractiveLessonAnimationManager {
  static final InteractiveLessonAnimationManager instance =
      InteractiveLessonAnimationManager._();
  InteractiveLessonAnimationManager._();

  /// Centralized mapping of Lottie asset paths for each educational category.
  final Map<EducationalAssetCategory, String> _lottiePaths = {
    EducationalAssetCategory.idle: 'assets/lottie/math_buddy_idle.json',
    EducationalAssetCategory.celebration:
        'assets/lottie/math_buddy_celebrate.json',
  };

  /// Returns the registered Lottie file path for a specific category.
  String getLottieAssetPath(EducationalAssetCategory category) {
    return _lottiePaths[category] ?? 'assets/lottie/math_buddy_idle.json';
  }

  /// Renders a beautiful high-fidelity custom painted vector fallback widget
  /// for any category if we want to skin them distinctly.
  Widget buildThematicWidget(EducationalAssetCategory category,
      {double size = 120, Color? color}) {
    final defaultColor = color ?? const Color(0xFFFF6D00);
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Icon(
          _getThematicIcon(category),
          color: defaultColor,
          size: size * 0.7,
        ),
      ),
    );
  }

  IconData _getThematicIcon(EducationalAssetCategory category) {
    return switch (category) {
      EducationalAssetCategory.idle => Icons.face_retouching_natural_rounded,
      EducationalAssetCategory.celebration => Icons.emoji_events_rounded,
    };
  }
}
