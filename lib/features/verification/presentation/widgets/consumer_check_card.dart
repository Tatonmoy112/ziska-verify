import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/app_card.dart';
import 'package:ziska_verify/shared/widgets/app_pill.dart';
import 'package:ziska_verify/shared/widgets/large_text.dart';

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
    final label = Row(
      children: [
        const Icon(
          LucideIcons.users,
          size: AppIconSize.lg,
          color: AppColors.primary,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(l10n.consumerCheckLabel, style: AppTypography.body),
        ),
      ],
    );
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
        // At a large font the pill goes under the label instead of
        // pushing it off the card.
        child: isLargeText(context)
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  label,
                  const SizedBox(height: AppSpacing.xs),
                  pill,
                ],
              )
            : Row(
                children: [
                  Expanded(child: label),
                  const SizedBox(width: AppSpacing.sm),
                  pill,
                ],
              ),
      ),
    );
  }
}
