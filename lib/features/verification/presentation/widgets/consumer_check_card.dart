import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/app_card.dart';
import 'package:ziska_verify/shared/widgets/app_pill.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// Whether consumers checked this code on the client's verification
/// website (`consumer.checked`, app API guide §4.2): status only, "Hidden
/// Code Check" with a light red "Checked" or a green "Not Checked" (the
/// user's decisions of 2026-11-30, final.md §19 N14). Shown on a Genuine
/// result, above Product Details.
class ConsumerCheckCard extends StatelessWidget {
  const ConsumerCheckCard({required this.checked, super.key});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = checked ? l10n.consumerChecked : l10n.consumerNotChecked;
    final pill = AppPill(
      key: const Key('result.consumer'),
      label: status,
      // Checked: light red; not checked: green (the user's decision of
      // 2026-11-30, N14).
      tone: checked ? PillTone.danger : PillTone.success,
    );
    return AppCard(
      title: l10n.consumerCheckTitle,
      // Read as one item: "Hidden Code Check: Checked".
      child: MergeSemantics(
        child: Row(
          children: [
            const Icon(
              LucideIcons.users,
              size: AppIconSize.lg,
              color: AppColors.primary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _LabelAndPill(
                label: l10n.consumerCheckLabel,
                status: status,
                pill: pill,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Hidden Code Check" and its pill on the same line, on every phone and
/// at every font size (the user's choice of 2026-12-03, with their Bangla
/// screenshot): the label at the start, the pill at the end. Where they do
/// not fit, both are drawn smaller together, as far as they must; at a
/// large font (above 1.3x) never smaller than the normal size. Past that
/// the label wraps beside the pill, which takes at most [_pillShare] of
/// the row; never under it, never cut.
class _LabelAndPill extends StatelessWidget {
  const _LabelAndPill({
    required this.label,
    required this.status,
    required this.pill,
  });

  final String label;
  final String status;
  final Widget pill;

  static const _pillShare = 0.45;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final font = scaler.scale(1);
    // How small the line may be drawn: as small as it must up to 1.3x;
    // at a large font, no smaller than the normal size.
    final smallest = font > OneLineText.largestOneLineFont + 0.001
        ? 1 / font
        : 0.0;
    const gap = SizedBox(width: AppSpacing.sm);
    return LayoutBuilder(
      builder: (context, box) {
        // Measured with the inherited font, as both are drawn.
        final inherited = DefaultTextStyle.of(context).style;
        double width(String text, TextStyle style) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: inherited.merge(style)),
            textDirection: Directionality.of(context),
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final w = painter.width;
          painter.dispose();
          return w;
        }

        final needed =
            width(label, AppTypography.body) +
            AppSpacing.sm +
            width(status, AppTypography.pill) +
            2 * AppSpacing.sm;
        if (needed <= box.maxWidth) {
          return Row(
            children: [
              Expanded(child: OneLineText(label, style: AppTypography.body)),
              gap,
              pill,
            ],
          );
        }
        if (box.maxWidth / needed < smallest) {
          // Too small even so: the label wraps beside the pill.
          return Row(
            children: [
              Expanded(child: Text(label, style: AppTypography.body)),
              gap,
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: box.maxWidth * _pillShare,
                ),
                child: pill,
              ),
            ],
          );
        }
        // Too wide: the label and the pill drawn smaller together, so the
        // line fills the row and the pill still ends it.
        return FittedBox(
          key: const Key('result.consumerLine'),
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: AppTypography.body, maxLines: 1),
              gap,
              // A pill's label is flexible; here it takes its own width.
              IntrinsicWidth(child: pill),
            ],
          ),
        );
      },
    );
  }
}
