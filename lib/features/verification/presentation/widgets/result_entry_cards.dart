import 'package:flutter/material.dart';
import 'package:ziska_verify/core/utils/reference_display.dart';
import 'package:ziska_verify/features/verification/presentation/models/result_view.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/verification_result_card.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/app_card.dart';
import 'package:ziska_verify/shared/widgets/label_value_row.dart';

/// **WHAT YOU ENTERED** for a result without an item (final.md
/// §13.1, decision 49): the scanned QR value,
/// the result, and the reference; the check's time and place are the top
/// card's (backend DEC-431).
class EnteredCard extends StatelessWidget {
  const EnteredCard({required this.view, super.key});

  final ResultView view;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = outcomeStyle(view.result.look, l10n);
    final rows = <(String, String, Color?)>[
      (l10n.wayQr, view.input.shown, null),
      (l10n.resultRowLabel, style.title, style.color),
      // Hidden while the reference is (N20).
      if (ReferenceDisplay.shown) (l10n.referenceNumber, view.result.ref, null),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.enteredTitle.toUpperCase(),
            style: AppTypography.sectionTitle,
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final (i, (label, value, color)) in rows.indexed) ...[
            if (i > 0) const Divider(height: AppSpacing.md),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: LabelValueRow(
                label: label,
                value: value,
                valueColor: color,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
