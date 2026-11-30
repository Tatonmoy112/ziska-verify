import 'package:flutter/material.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_opacity.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';

/// An icon button on the navy header or the dark camera: white icon on a
/// faint white square (final.md §19 N12: written once). The back button of
/// `GradientHeader`, the Check header's profile button, the camera's torch.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// The square's side; the icon button's own when `null`.
  final double? size;

  /// The white over navy or the camera.
  static const double fill = AppOpacity.glass;

  @override
  Widget build(BuildContext context) {
    final button = IconButton(
      tooltip: tooltip,
      icon: Icon(icon, size: AppIconSize.lg),
      color: AppColors.onPrimary,
      onPressed: onPressed,
    );
    return Material(
      color: AppColors.onPrimary.withValues(alpha: fill),
      borderRadius: AppRadius.button,
      child: size == null
          ? button
          : SizedBox.square(dimension: size, child: button),
    );
  }
}
