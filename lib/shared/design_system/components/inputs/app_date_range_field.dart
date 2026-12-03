import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/utils/display_time.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// Days to filter by, drawn as the Login field (the user's decision of
/// 2026-11-30, final.md §19 N12): the upper-case label above, the same box
/// with a calendar icon, the chosen days or [placeholder] inside, and a
/// clear button once days are chosen. A tap opens the date-range picker:
/// the phone's days, from five years back to today (History and Sessions).
class AppDateRangeField extends StatelessWidget {
  const AppDateRangeField({
    required this.label,
    required this.placeholder,
    required this.onChanged,
    this.range,
    this.fieldKey,
    super.key,
  });

  final String label;

  /// Shown while no days are chosen, for example "Choose Dates".
  final String placeholder;

  /// The days chosen, or `null` when cleared.
  final ValueChanged<DateTimeRange?> onChanged;
  final DateTimeRange? range;

  /// Key of the tappable box, for tests.
  final Key? fieldKey;

  /// How far back a day can be chosen.
  static const years = 5;

  Future<void> _pick(BuildContext context) async {
    final now = DisplayTime.inZone(clock.now());
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year - years),
      lastDate: today,
      initialDateRange: range,
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final chosen = range;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: AppTypography.fieldLabel),
        const SizedBox(height: AppSpacing.xs),
        InkWell(
          key: fieldKey,
          borderRadius: AppRadius.input,
          onTap: () => unawaited(_pick(context)),
          child: InputDecorator(
            decoration: InputDecoration(
              prefixIcon: const Icon(
                LucideIcons.calendar,
                size: AppIconSize.lg,
              ),
              suffixIcon: chosen == null
                  ? null
                  : IconButton(
                      tooltip: l10n.clear,
                      icon: const Icon(LucideIcons.x, size: AppIconSize.md),
                      onPressed: () => onChanged(null),
                    ),
            ),
            // One line, drawn smaller where it must; above 1.3× the font
            // it wraps and the box grows, never cut (P-111).
            child: OneLineText(
              chosen == null
                  ? placeholder
                  : '${DisplayTime.date(chosen.start, locale)} – '
                        '${DisplayTime.date(chosen.end, locale)}',
              style: chosen == null
                  ? AppTypography.body.copyWith(color: AppColors.textMuted)
                  : AppTypography.body,
            ),
          ),
        ),
      ],
    );
  }
}
