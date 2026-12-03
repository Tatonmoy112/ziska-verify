import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/utils/display_time.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/app_card.dart';
import 'package:ziska_verify/shared/widgets/label_value_row.dart';

/// The item's details (final.md §13.1, SRS FR-LKP-06): every field
/// of a found item — the product (name, generic, short), the batch and its
/// dates, the serial, and the masked hidden code. A missing field shows as a
/// blank "—". The picture has its own card. Never names the officials of
/// earlier checks (FR-LKP-09); no check number either, which the answer no
/// longer has (backend DEC-431).
class ItemDetailsCard extends StatelessWidget {
  const ItemDetailsCard({required this.item, super.key});

  final ItemDetails item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final product = item.product;
    final batch = item.batch;
    String? date(DateTime? d) => d == null ? null : DisplayTime.date(d, locale);

    // Each row: its label, its value, and whether it is a number, which
    // keeps one line (the user's choice of 2026-12-03).
    final rows = <(String, String?, bool)>[
      (l10n.productLabel, product.name, false),
      (l10n.genericLabel, product.genericName, false),
      (l10n.shortNameLabel, product.shortName, false),
      (l10n.batchLabel, batch.number, true),
      (l10n.madeLabel, date(batch.made), false),
      (l10n.expiresLabel, date(batch.expires), false),
      (l10n.serialLabel, item.serial, true),
      (l10n.codeLabel2, item.maskedCode, true),
    ];
    // A missing field stays, blank (FR-LKP-06: "missing ones are blank").
    final shown = [
      for (final (label, value, number) in rows)
        (label, value ?? '—', number && value != null),
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.detailsProductTitle.toUpperCase(),
                  style: AppTypography.sectionTitle,
                ),
              ),
              const Icon(
                LucideIcons.package,
                size: AppIconSize.lg,
                color: AppColors.textMuted,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final (i, (label, value, number)) in shown.indexed) ...[
            if (i > 0) const Divider(height: AppSpacing.md),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              // A long value (a generic name, say) wraps instead of
              // running off the screen.
              child: LabelValueRow(
                label: label,
                value: value,
                number: number,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
