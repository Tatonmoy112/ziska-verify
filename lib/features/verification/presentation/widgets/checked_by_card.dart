import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/app_card.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// Who made the check, at the top of every result: the logged-in
/// official's name and role from `GET me`, so a result and its screenshot
/// say who checked it; beside it, Save Screenshot (final.md §13.1, §19
/// N18).
class CheckedByCard extends StatelessWidget {
  const CheckedByCard({
    required this.name,
    required this.role,
    required this.onScreenshot,
    super.key,
  });

  final String name;
  final String role;

  /// Saves a picture of the page; `null` while one is being taken, when
  /// the button keeps its room but is not drawn, so the picture never
  /// shows it.
  final VoidCallback? onScreenshot;

  /// The round badge with the person in it.
  static const double _badge = 40;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onScreenshot = this.onScreenshot;
    return AppCard(
      key: const Key('result.checkedBy'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: MergeSemantics(
              child: Semantics(
                label: l10n.checkedBySemantics(name, role),
                child: ExcludeSemantics(
                  child: Row(
                    children: [
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.infoBackground,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox.square(
                          dimension: _badge,
                          child: Icon(
                            LucideIcons.userCheck,
                            size: AppIconSize.md,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.whoCheckedLabel.toUpperCase(),
                              style: AppTypography.fieldLabel,
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            // The name, then the role on a smaller line, so
                            // each keeps one line on every phone (the user's
                            // choice of 2026-12-02, P-104).
                            OneLineText(
                              name,
                              key: const Key('result.checkedBy.who'),
                              style: AppTypography.bodyStrong,
                            ),
                            OneLineText(
                              role,
                              key: const Key('result.checkedBy.role'),
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          // Kept in place while a picture is taken, so nothing moves.
          Visibility.maintain(
            visible: onScreenshot != null,
            child: IconButton.filledTonal(
              key: const Key('result.screenshot'),
              tooltip: l10n.saveScreenshot,
              onPressed: onScreenshot,
              icon: const Icon(LucideIcons.camera),
            ),
          ),
        ],
      ),
    );
  }
}
