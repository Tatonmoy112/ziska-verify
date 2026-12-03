import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/utils/reference_display.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/domain/entities/scan_session.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/verification_result_card.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// One scan in the list: its result's icon and colour, serial and product.
/// Opens the full result when this run answered it.
class SessionScanRow extends StatelessWidget {
  const SessionScanRow({
    required this.row,
    this.onTap,
    this.checked = false,
    super.key,
  });

  final RecoveredScan row;
  final VoidCallback? onTap;

  /// This run's answer says consumers checked it (N16); a row resumed from
  /// the server cannot say, and stays plain.
  final bool checked;

  // A recovered row has no reasons: only `valid` is Genuine.
  @override
  Widget build(BuildContext context) => ScanResultRow(
    look: ResultLook.of(row.outcome, const <LookupReason>[]),
    // No serial: "QR Code" (Scanner Mode reads QR codes only), while the
    // reference is hidden (N20).
    title:
        row.serial ??
        (ReferenceDisplay.shown ? row.ref : AppLocalizations.of(context).wayQr),
    product: row.product,
    onTap: onTap,
    checked: checked,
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
    this.checked = false,
    super.key,
  });

  final ResultLook look;
  final String title;
  final String? product;
  final String? reference;
  final VoidCallback? onTap;

  /// A gold border round the row, its colours unchanged: a Genuine result
  /// whose hidden code consumers checked (`LookupResult.checkedByConsumers`,
  /// N16).
  final bool checked;

  /// A row's own padding, written out so a checked row can line up with
  /// it: 16 at the start; 16 at the end and 12 after the icon, tighter than
  /// Material's 24 and 16, so a row's line with a product name keeps one
  /// line on a small phone (the user's choice of 2026-12-02, P-102).
  static const _start = 16.0;
  static const _end = 16.0;
  static const _gap = 12.0;

  /// How far a checked row's gold frame sits in from the screen's edge.
  static const double _inset = AppSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final style = outcomeStyle(look, AppLocalizations.of(context));
    final reference = this.reference;
    final tile = ListTile(
      horizontalTitleGap: _gap,
      onTap: onTap,
      // Inside a frame, the inset is taken back, so the icon, the text and
      // the chevron stand where a plain row's do (the user's screenshot of
      // 2026-12-02).
      contentPadding: checked
          ? const EdgeInsetsDirectional.only(
              start: _start - _inset,
              end: _end - _inset,
            )
          : const EdgeInsetsDirectional.only(start: _start, end: _end),
      // A tap's ripple keeps to the frame's round corners.
      shape: checked
          ? const RoundedRectangleBorder(borderRadius: AppRadius.input)
          : null,
      leading: Icon(style.icon, color: style.color),
      title: OneLineText(title, style: AppTypography.bodyStrong),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // One line on every phone (P-102).
          OneLineText(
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
    if (!checked) return tile;
    // The row framed in gold, clear of the screen's edge (N16), and clear of
    // the next frame: 4 px above and below, so two checked rows stand 8 px
    // apart and never share a border.
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: _inset,
        vertical: AppSpacing.xxs,
      ),
      child: DecoratedBox(
        key: const Key('row.checked'),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.checkedBorder, width: 1.5),
          borderRadius: AppRadius.input,
        ),
        child: tile,
      ),
    );
  }
}
