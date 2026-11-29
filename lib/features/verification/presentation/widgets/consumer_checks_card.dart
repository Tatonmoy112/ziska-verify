import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/utils/display_time.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/label_value_row.dart';

/// **CONSUMER CHECKS** of a found item (final.md §13.1; backend DEC-431,
/// guide §4.2): whether consumers checked its code on the client's
/// verification website, how often, and the first and last time, in
/// Bangladesh time. Information only: the result stays the server's. None
/// yet is said plainly; checks are an amber note, as a reason to look.
class ConsumerChecksCard extends StatelessWidget {
  const ConsumerChecksCard({required this.consumer, super.key});

  final ConsumerChecks consumer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    String when(DateTime? at) =>
        at == null ? '—' : DisplayTime.dateTime(at, locale);
    final checked = consumer.checked && consumer.times > 0;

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
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.consumerChecksTitle.toUpperCase(),
                    style: AppTypography.sectionTitle,
                  ),
                ),
                const Icon(
                  LucideIcons.users,
                  size: 20,
                  color: AppColors.textMuted,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (!checked)
              Text(l10n.consumerChecksNone, style: AppTypography.body)
            else ...[
              DecoratedBox(
                key: const Key('consumers.note'),
                decoration: BoxDecoration(
                  color: AppColors.warningBackground,
                  borderRadius: AppRadius.input,
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.35),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        LucideIcons.info,
                        size: 20,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          l10n.consumerChecksTimes(consumer.times),
                          style: AppTypography.bodyStrong,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              for (final (label, at) in [
                (l10n.consumerFirstLabel, consumer.firstAt),
                (l10n.consumerLastLabel, consumer.lastAt),
              ]) ...[
                const Divider(height: AppSpacing.md),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.xs,
                  ),
                  child: LabelValueRow(label: label, value: when(at)),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
