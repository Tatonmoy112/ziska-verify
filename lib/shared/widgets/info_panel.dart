import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_opacity.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';

/// What a panel says by its colour.
enum PanelTone { info, success, danger }

/// A tinted note (final.md §14.1, §19 N12): one padding, radius 16, a
/// tinted border, the tone's icon, an optional upper-case [title], then
/// [child]. Hints, the report's notes, and every error (`ErrorBanner`).
class InfoPanel extends StatelessWidget {
  const InfoPanel({
    required this.child,
    this.tone = PanelTone.info,
    this.title,
    this.icon,
    super.key,
  });

  final Widget child;
  final PanelTone tone;
  final String? title;

  /// The tone's own icon when `null`.
  final IconData? icon;

  /// The panel's accent (icon, title, error text), fill and border.
  static (Color, Color, Color) colors(PanelTone tone) => switch (tone) {
    PanelTone.info => (
      AppColors.infoAccent,
      AppColors.infoBackground,
      AppColors.infoBorder,
    ),
    PanelTone.success => (
      AppColors.success,
      AppColors.successBackground,
      AppColors.success.withValues(alpha: AppOpacity.line),
    ),
    PanelTone.danger => (
      AppColors.danger,
      AppColors.dangerBackground,
      AppColors.danger.withValues(alpha: AppOpacity.line),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (accent, fill, border) = colors(tone);
    final title = this.title;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: AppRadius.card,
        border: Border.all(color: border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon ??
                  switch (tone) {
                    PanelTone.info => LucideIcons.info,
                    PanelTone.success => LucideIcons.circleCheck,
                    PanelTone.danger => LucideIcons.circleAlert,
                  },
              size: AppIconSize.lg,
              color: accent,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null) ...[
                    Semantics(
                      header: true,
                      child: Text(
                        title.toUpperCase(),
                        style: AppTypography.sectionTitle.copyWith(
                          color: accent,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                  child,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
