import 'package:flutter/material.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// An empty or "nothing here" state (final.md §14.2), and every state
/// that is a message on its own: an icon, a title, a line, and what to do
/// next ([action]) under it.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    required this.icon,
    required this.title,
    this.body,
    this.action,
    this.iconColor = AppColors.textMuted,
    this.titleKey,
    this.padding = const EdgeInsets.all(AppSpacing.xxl),
    super.key,
  });

  final IconData icon;
  final String title;
  final String? body;

  /// The buttons under the text, as wide as the state.
  final Widget? action;

  /// Muted for "nothing here"; the success colour for a request sent.
  final Color iconColor;
  final Key? titleKey;

  /// Round the state; a page that has its own sides passes only the top
  /// and bottom.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: AppIconSize.empty, color: iconColor),
            const SizedBox(height: AppSpacing.md),
            // One line on every phone (P-107).
            OneLineText(
              title,
              key: titleKey,
              style: AppTypography.bodyStrong,
              textAlign: TextAlign.center,
            ),
            if (body != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                body!,
                style: AppTypography.caption,
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpacing.lg),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
