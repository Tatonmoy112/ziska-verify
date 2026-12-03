import 'package:flutter/material.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_opacity.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// What a pill says by its colour.
enum PillTone {
  /// Genuine, a role, done.
  success,

  /// Invalid.
  danger,

  /// A status, a count.
  neutral,

  /// A count that is a link's (History's tracking log).
  primary,

  /// Over the camera picture: white on a dark see-through fill.
  onDark,
}

/// The app's pill (final.md §14.1, §19 N12): one padding, one text, a tint
/// of its tone. The Genuine and Invalid badge, a session's status, a role,
/// a count, the scanner's status.
class AppPill extends StatelessWidget {
  const AppPill({
    required this.label,
    this.tone = PillTone.neutral,
    this.leading,
    super.key,
  });

  final String label;
  final PillTone tone;

  /// A dot or a spinner before the label.
  final Widget? leading;

  /// The pill's text and fill for [tone].
  static (Color, Color) colors(PillTone tone) => switch (tone) {
    // The text a shade deeper than the tint's colour, so it reads at
    // 4.5:1 or more on any card (WCAG AA; the user's decision of
    // 2026-12-02).
    PillTone.success => (
      AppColors.successStrong,
      AppColors.success.withValues(alpha: AppOpacity.tint),
    ),
    PillTone.danger => (
      AppColors.dangerStrong,
      AppColors.danger.withValues(alpha: AppOpacity.tint),
    ),
    PillTone.neutral => (AppColors.textBody, AppColors.surfaceMuted),
    PillTone.primary => (AppColors.primary, AppColors.surfaceMuted),
    PillTone.onDark => (
      AppColors.onPrimary,
      AppColors.textStrong.withValues(alpha: AppOpacity.overlay),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (text, fill) = colors(tone);
    final leading = this.leading;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading != null) ...[
              leading,
              const SizedBox(width: AppSpacing.xs),
            ],
            // One line on every phone (P-109).
            Flexible(
              child: OneLineText(
                label,
                style: AppTypography.pill.copyWith(color: text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
