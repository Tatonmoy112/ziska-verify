import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/presentation/models/result_view.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/verification_result_card.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/label_value_row.dart';

/// The name of a lookup way ("Serial", "QR code").
String wayName(LookupWay way, AppLocalizations l10n) => switch (way) {
  LookupWay.serial => l10n.waySerial,
  LookupWay.qr => l10n.wayQr,
};

/// **WHAT YOU ENTERED** for a result without an item (final.md
/// §13.1, decision 49): the submitted serial/QR value,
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
      (wayName(view.input.way, l10n), view.input.shown, null),
      (l10n.resultRowLabel, style.title, style.color),
      (l10n.referenceNumber, view.result.ref, null),
    ];
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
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
      ),
    );
  }
}

/// **HINTS** for a `not_found` result, by how the value was entered
/// (final.md §13.1): a typed serial is told how many digits a serial has
/// (from `GET formats`; backend D41: no fixed lengths) and to scan the QR
/// code; a scanned QR is told to type the serial printed on the pack, when
/// the Check tab has the serial card (`SHOW_SERIAL_FORM`).
class HintsCard extends StatelessWidget {
  const HintsCard({
    required this.way,
    this.formats,
    this.canType = true,
    super.key,
  });

  final LookupWay way;
  final InputFormats? formats;

  /// The Check tab has the serial card: a scan may be told to type.
  final bool canType;

  /// The hints, in order.
  static List<String> hints(
    AppLocalizations l10n,
    LookupWay way,
    InputFormats? formats, {
    bool canType = true,
  }) {
    final f = formats;
    return switch (way) {
      LookupWay.qr => [if (canType) l10n.hintTypeSerial],
      LookupWay.serial => [
        if (f != null) l10n.inputWrongSerial(f.serialMaxDigits),
        l10n.hintScanQr,
      ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.infoBackground,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.infoBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  LucideIcons.lightbulb,
                  size: 20,
                  color: AppColors.infoAccent,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    l10n.hintsTitle.toUpperCase(),
                    style: AppTypography.sectionTitle.copyWith(
                      color: AppColors.infoAccent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final hint in hints(l10n, way, formats, canType: canType))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('•', style: AppTypography.body),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(child: Text(hint, style: AppTypography.body)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
