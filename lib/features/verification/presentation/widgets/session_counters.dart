import 'package:flutter/material.dart';
import 'package:ziska_verify/features/verification/domain/entities/scan_session.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// A session's totals (app API guide §4.3–4.7, SRS FR-SCN-04): scanned,
/// Genuine (`valid`), Invalid (warning, not found and not in a batch
/// together: the user's decision of 2026-11-29, final.md §13.2), and how
/// many more the session can take. Taken from the backend's totals, never
/// counted in the app. One small cell each, coloured like the results; they
/// wrap at large text.
class SessionCounters extends StatelessWidget {
  const SessionCounters({required this.totals, super.key});

  final SessionTotals totals;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final left = totals.left;
    // One row on every phone, drawn smaller where it must (P-96).
    return OneLineGroup(
      key: const Key('session.counters'),
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        _Cell(l.sessionScanned, totals.scanned, AppColors.textStrong),
        _Cell(l.sessionGenuine, totals.valid, AppColors.success),
        _Cell(
          l.sessionInvalid,
          totals.warning + totals.notFound + totals.unassigned,
          AppColors.danger,
        ),
        if (left != null) _Cell(l.sessionLeft, left, AppColors.textMuted),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.label, this.value, this.color);

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$label: $value',
    excludeSemantics: true,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.button,
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$value',
                style: AppTypography.bodyStrong.copyWith(color: color),
              ),
              TextSpan(text: ' $label', style: AppTypography.caption),
            ],
          ),
        ),
      ),
    ),
  );
}
