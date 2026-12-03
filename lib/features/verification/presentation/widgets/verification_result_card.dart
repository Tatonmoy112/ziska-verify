import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/utils/display_time.dart';
import 'package:ziska_verify/core/utils/reference_display.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_opacity.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_shadow.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/app_card.dart';
import 'package:ziska_verify/shared/widgets/app_message.dart';
import 'package:ziska_verify/shared/widgets/app_pill.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// The look of a result: only Genuine or Invalid (the user's decision of
/// 2026-11-29, final.md §13.1; [ResultLook]): the colour, the icon, the
/// title and the badge. No sentence under them (the user's decision of
/// 2026-11-30).
({
  Color color,
  Color background,
  IconData icon,
  String title,
  String badge,
})
outcomeStyle(ResultLook look, AppLocalizations l10n) => switch (look) {
  ResultLook.genuine => (
    color: AppColors.success,
    background: AppColors.successBackground,
    icon: LucideIcons.shieldCheck,
    title: l10n.resultValidTitle,
    badge: l10n.sessionGenuine,
  ),
  ResultLook.invalid => (
    color: AppColors.danger,
    background: AppColors.dangerBackground,
    icon: LucideIcons.shieldX,
    title: l10n.resultInvalidTitle,
    badge: l10n.sessionInvalid,
  ),
};

/// A result's frame, in a list of results and on Scanner Mode's live
/// card (final.md §19 N16; every row framed by the user's decision of
/// 2026-12-03): gold when consumers checked a Genuine item's hidden code,
/// green for any other Genuine result, red for an Invalid one, checked or
/// not.
Color resultFrameColor(ResultLook look, {required bool checked}) =>
    switch (look) {
      ResultLook.genuine when checked => AppColors.checkedBorder,
      ResultLook.genuine => AppColors.success,
      ResultLook.invalid => AppColors.danger,
    };

/// The top card of the result screen (final.md §13.1, decision
/// 46): a round icon, the title, a badge, what the result means, when and
/// where the check was made (backend DEC-431: in the phone's time zone;
/// "Location unknown" without a city), and the reference number. No
/// reasons: a result is Genuine or Invalid only.
class VerificationResultCard extends StatelessWidget {
  const VerificationResultCard({required this.result, super.key});

  final LookupResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = outcomeStyle(result.look, l10n);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return AppCard(
      // The result's own tint, in the shape of every card.
      // Pale yellow when consumers checked the hidden code of a Genuine
      // item, wherever the card is shown: the result page and Scanner
      // Mode's live card (the user's decisions of 2026-11-30 and
      // 2026-12-01, final.md §19 N16).
      color: result.checkedByConsumers
          ? AppColors.checkedBackground
          : style.background,
      borderColor: style.color.withValues(alpha: AppOpacity.line),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The round icon in a soft halo of its colour (the Figma result).
          Center(
            child: DecoratedBox(
              key: const Key('result.icon.halo'),
              decoration: BoxDecoration(
                color: style.color.withValues(alpha: AppOpacity.tint),
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xs),
                child: SizedBox.square(
                  dimension: 64,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: style.color,
                      shape: BoxShape.circle,
                      boxShadow: AppShadow.raised(style.color),
                    ),
                    child: Icon(
                      style.icon,
                      color: AppColors.onPrimary,
                      size: AppIconSize.xxl,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            header: true,
            child: Text(
              style.title,
              style: AppTypography.headline,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Center(
            child: ResultBadge(look: result.look),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_hiddenCode(result) case final code?) ...[
            Semantics(
              container: true,
              label: _spokenCode(l10n, code),
              excludeSemantics: true,
              // One line at every size: a code is never split (the
              // user's choice of 2026-12-03).
              child: OneLineText.number(
                '${l10n.codeLabel2}: $code',
                key: const Key('result.hiddenCode'),
                style: AppTypography.caption,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          // No time from the server (an answer before the 2026-11-25
          // change reaches it): no line, never a made-up time.
          // The time, then the place on its own line, so each keeps one
          // line on every phone (the user's choice of 2026-12-02, P-104).
          if (result.at case final at?) ...[
            OneLineText(
              l10n.resultCheckedWhen(DisplayTime.dateTime(at, locale)),
              key: const Key('result.checkedAt'),
              style: AppTypography.caption,
              textAlign: TextAlign.center,
            ),
            OneLineText(
              result.city ?? l10n.locationUnknown,
              key: const Key('result.checkedPlace'),
              style: AppTypography.caption,
              textAlign: TextAlign.center,
            ),
          ],
          // The reference number, hidden by the user's decision of
          // 2026-12-03 (N20): one switch brings it back.
          if (ReferenceDisplay.shown) ...[
            const Divider(height: AppSpacing.xl),
            _ReferenceRow(reference: result.ref),
          ],
        ],
      ),
    );
  }
}

/// The hidden code of a Genuine item as the API sends it, masked
/// (`*****7K2`; guide §4: the full code is never sent), or `null`: an
/// Invalid result, no item, or a blank code.
String? _hiddenCode(LookupResult result) {
  final code = result.item?.maskedCode.trim();
  if (result.look != ResultLook.genuine || code == null || code.isEmpty) {
    return null;
  }
  return code;
}

/// What a screen reader says for [code]: "Hidden Code ending 7K2", not
/// "star" five times; the code as shown when it has no stars to skip.
String _spokenCode(AppLocalizations l10n, String code) {
  final last = code.replaceFirst(RegExp(r'^\*+'), '');
  return last.isEmpty || last == code
      ? '${l10n.codeLabel2}: $code'
      : l10n.resultHiddenCodeEnding(l10n.codeLabel2, last);
}

/// The result's badge: the tinted pill, "Genuine" or "Invalid", the same
/// on the result as in every list (the user's decision of 2026-11-30,
/// final.md §19 N12).
class ResultBadge extends StatelessWidget {
  const ResultBadge({required this.look, super.key});

  final ResultLook look;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppPill(
      label: outcomeStyle(look, l10n).badge,
      tone: look == ResultLook.genuine ? PillTone.success : PillTone.danger,
    );
  }
}

class _ReferenceRow extends StatelessWidget {
  const _ReferenceRow({required this.reference});

  final String reference;

  /// The smallest a tap target may be (Material, WCAG).
  static const double _minTarget = 48;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        // The label and the number are one item for a screen reader, as
        // tall as the copy button beside it: long-pressed to select, it is
        // a 48 px target (TC-NFR-016), and it looks the same.
        Expanded(
          child: MergeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _minTarget),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.referenceNumber.toUpperCase(),
                    style: AppTypography.fieldLabel,
                  ),
                  SelectableText(reference, style: AppTypography.bodyStrong),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: l10n.copyReference,
          icon: const Icon(LucideIcons.copy, size: AppIconSize.lg),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: reference));
            if (!context.mounted) return;
            showAppMessage(context, l10n.copied);
          },
        ),
      ],
    );
  }
}
