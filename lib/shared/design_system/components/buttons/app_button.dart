import 'package:flutter/material.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_opacity.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/app_spinner.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

enum AppButtonVariant {
  /// Filled navy ("Login securely").
  primary,

  /// Navy outline: every second action (Retry, Clear, Back to Login,
  /// Request Access on Login; final.md §19 N12).
  outlined,

  /// White, red text, a light red border ("Log out").
  danger,
}

/// The app's button. While [loading] it shows a spinner and ignores taps,
/// so a request is never sent twice from one screen.
class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.loading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  /// A button's height when its label fits on one line.
  static const double _height = 56;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final (background, foreground, side) = switch (variant) {
      AppButtonVariant.primary => (
        AppColors.primary,
        AppColors.onPrimary,
        BorderSide.none,
      ),
      AppButtonVariant.outlined => (
        AppColors.background,
        AppColors.primary,
        const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      AppButtonVariant.danger => (
        AppColors.background,
        AppColors.danger,
        const BorderSide(color: AppColors.dangerBackground, width: 1.5),
      ),
    };

    final child = loading
        ? AppSpinner(
            size: AppSpinnerSize.medium,
            color: foreground,
            // A screen reader still hears what the button does, or is
            // doing.
            semanticsLabel: label,
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: AppIconSize.lg),
                const SizedBox(width: AppSpacing.xs),
              ],
              // One line up to 1.3x, drawn smaller where it must (to 80%),
              // then wrapping; above 1.3x it wraps. Never cut (P-108,
              // P-111).
              Flexible(
                child: OneLineText(
                  label,
                  style: AppTypography.button,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          );

    // 56 high and the full width; taller only when the label needs two
    // lines.
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: double.infinity,
        minHeight: _height,
      ),
      child: FilledButton(
        onPressed: enabled ? onPressed : null,
        style:
            FilledButton.styleFrom(
              backgroundColor: background,
              foregroundColor: foreground,
              disabledBackgroundColor: loading
                  ? background
                  : background.withValues(alpha: AppOpacity.disabled),
              disabledForegroundColor: loading
                  ? foreground
                  : foreground.withValues(alpha: AppOpacity.disabledText),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.button,
              ),
              elevation: 0,
            ).copyWith(
              // Disabled (not loading): the border fades with the fill.
              side: WidgetStateProperty.resolveWith(
                (states) =>
                    states.contains(WidgetState.disabled) &&
                        !loading &&
                        side != BorderSide.none
                    ? side.copyWith(
                        color: side.color.withValues(
                          alpha: AppOpacity.disabled,
                        ),
                      )
                    : side,
              ),
            ),
        child: child,
      ),
    );
  }
}
