import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/domain/entities/scan_session.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/verification_result_card.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';

/// One scan in the list: its result's icon and colour, serial and product.
/// Opens the full result when this run answered it.
class SessionScanRow extends StatelessWidget {
  const SessionScanRow({required this.row, this.onTap, super.key});

  final RecoveredScan row;
  final VoidCallback? onTap;

  // A recovered row has no reasons: only `valid` is Genuine.
  @override
  Widget build(BuildContext context) => ScanResultRow(
    look: ResultLook.of(row.outcome, const <LookupReason>[]),
    title: row.serial ?? row.ref,
    product: row.product,
    onTap: onTap,
  );
}

/// One result in a list of many (Scanner Mode, the serial stack), the
/// same row everywhere (final.md §19 N12): the result's icon and colour,
/// the serial, Genuine or Invalid with the product, and [reference] when
/// given; a chevron when it opens the result.
class ScanResultRow extends StatelessWidget {
  const ScanResultRow({
    required this.look,
    required this.title,
    this.product,
    this.reference,
    this.onTap,
    super.key,
  });

  final ResultLook look;
  final String title;
  final String? product;
  final String? reference;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final style = outcomeStyle(look, AppLocalizations.of(context));
    final reference = this.reference;
    return ListTile(
      onTap: onTap,
      leading: Icon(style.icon, color: style.color),
      title: Text(title, style: AppTypography.bodyStrong),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [style.title, ?product].join(' · '),
            style: AppTypography.caption.copyWith(color: style.color),
          ),
          if (reference != null)
            Text(
              reference,
              style: AppTypography.caption.copyWith(
                color: AppColors.textMuted,
              ),
            ),
        ],
      ),
      trailing: onTap == null
          ? null
          : const Icon(
              LucideIcons.chevronRight,
              size: AppIconSize.chevron,
              color: AppColors.textMuted,
            ),
    );
  }
}
