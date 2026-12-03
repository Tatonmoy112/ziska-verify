import 'package:flutter/material.dart';
import 'package:ziska_verify/core/utils/reference_display.dart';
import 'package:ziska_verify/features/verification/domain/entities/serial_stack.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/session_counters.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/session_scan_row.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/components/buttons/app_button.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';

/// A checked stack: its counters, one row per serial (built as it scrolls
/// into view), the way to its session in History, and New Stack (production
/// audit P-85).
class SerialStackResults extends StatelessWidget {
  const SerialStackResults({
    required this.result,
    required this.onOpenRow,
    required this.onStartOver,
    this.onOpenSession,
    super.key,
  });

  final SerialStackResult result;
  final void Function(SerialStackRow row) onOpenRow;
  final VoidCallback onStartOver;

  /// Its session in History; `null` for a role without History.
  final VoidCallback? onOpenSession;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.md,
              AppSpacing.screen,
              AppSpacing.sm,
            ),
            child: SessionCounters(totals: result.session),
          ),
        ),
        SliverList.builder(
          itemCount: result.items.length,
          itemBuilder: (_, i) {
            final row = result.items[i];
            return ScanResultRow(
              key: Key('serials.row.${row.serial}'),
              look: row.result.look,
              title: row.serial,
              product: row.result.item?.product.name,
              // Hidden while the reference is (N20).
              reference: ReferenceDisplay.shown ? row.result.ref : null,
              checked: row.result.checkedByConsumers,
              onTap: () => onOpenRow(row),
            );
          },
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.screen),
            child: Column(
              children: [
                if (onOpenSession case final open?)
                  TextButton(
                    onPressed: open,
                    child: Text(l.serialStackHistory),
                  ),
                AppButton(label: l.serialStackNew, onPressed: onStartOver),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
