import 'package:flutter/material.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';

/// The app's card (final.md §14.1, §19 N12): white, radius 16, a thin
/// border, padding 16, and an optional upper-case [title] with a
/// [trailing] mark. With [onTap] the whole card is pressed, its ripple
/// kept inside the card. Every card on every screen is one of these.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.title,
    this.trailing,
    this.onTap,
    this.padding = inset,
    this.color = AppColors.background,
    this.borderColor = AppColors.border,
    this.shadows,
    super.key,
  });

  /// The padding inside every card.
  static const inset = EdgeInsets.all(AppSpacing.md);

  /// The space between two cards in a list.
  static const double gap = AppSpacing.sm;

  final Widget child;
  final String? title;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  /// A tinted card (a result) keeps the same shape in its own colours.
  final Color color;
  final Color borderColor;

  /// A card lifted off the page (the splash's logo): `AppShadow`.
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final body = Padding(
      padding: padding,
      child: title == null
          ? child
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title.toUpperCase(),
                          style: AppTypography.sectionTitle,
                        ),
                      ),
                    ),
                    ?trailing,
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                child,
              ],
            ),
    );
    final card = Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.card,
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? body : InkWell(onTap: onTap, child: body),
    );
    final shadows = this.shadows;
    if (shadows == null) return card;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadius.card,
        boxShadow: shadows,
      ),
      child: card,
    );
  }
}
