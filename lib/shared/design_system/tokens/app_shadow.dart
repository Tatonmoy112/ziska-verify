import 'package:flutter/painting.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';

/// Shadows (final.md §14, §19 N12): every `BoxShadow` comes from here.
abstract final class AppShadow {
  /// A card lifted off the page (the splash's logo card).
  static final card = [
    BoxShadow(
      color: AppColors.primaryDark.withValues(alpha: 0.10),
      blurRadius: 32,
      offset: const Offset(0, 12),
    ),
  ];

  /// A round mark lifted off its card, in [color]: the profile avatar, the
  /// result's icon.
  static List<BoxShadow> raised(Color color) => [
    BoxShadow(
      color: color.withValues(alpha: 0.25),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  /// The splash's navy glow.
  static final glow = [
    BoxShadow(
      color: AppColors.primary.withValues(alpha: 0.30),
      blurRadius: 56,
      spreadRadius: 6,
    ),
  ];
}
