import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/utils/display_time.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';

/// The look of a result: only Genuine or Invalid (the user's decision of
/// 2026-11-29, final.md §13.1; [ResultLook]). Invalid is the Figma
/// "Invalid product": red, a cross, "Verification failed".
({
  Color color,
  Color background,
  IconData icon,
  String title,
  String badge,
  String body,
})
outcomeStyle(ResultLook look, AppLocalizations l10n) => switch (look) {
  ResultLook.genuine => (
    color: AppColors.success,
    background: AppColors.successBackground,
    icon: LucideIcons.shieldCheck,
    title: l10n.resultValidTitle,
    badge: l10n.badgeGenuine,
    body: l10n.resultValidBody,
  ),
  ResultLook.invalid => (
    color: AppColors.danger,
    background: AppColors.dangerBackground,
    icon: LucideIcons.shieldX,
    title: l10n.resultInvalidTitle,
    badge: l10n.badgeInvalid,
    body: l10n.resultInvalidBody,
  ),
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

    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: AppRadius.card,
        border: Border.all(color: style.color.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The round icon in a soft halo of its colour (the Figma result).
            Center(
              child: DecoratedBox(
                key: const Key('result.icon.halo'),
                decoration: BoxDecoration(
                  color: style.color.withValues(alpha: 0.12),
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
                        boxShadow: [
                          BoxShadow(
                            color: style.color.withValues(alpha: 0.3),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Icon(
                        style.icon,
                        color: AppColors.onPrimary,
                        size: 32,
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
              child: ResultBadge(label: style.badge, color: style.color),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              style.body,
              style: AppTypography.body,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_hiddenCode(result) case final code?) ...[
              Semantics(
                container: true,
                label: _spokenCode(l10n, code),
                excludeSemantics: true,
                child: Text(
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
            if (result.at case final at?)
              Text(
                l10n.resultCheckedAtPlace(
                  DisplayTime.dateTime(at, locale),
                  result.city ?? l10n.locationUnknown,
                ),
                key: const Key('result.checkedAt'),
                style: AppTypography.caption,
                textAlign: TextAlign.center,
              ),
            const Divider(height: AppSpacing.xl),
            _ReferenceRow(reference: result.ref),
          ],
        ),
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

/// The result's badge: upper-case white text on the result colour.
class ResultBadge extends StatelessWidget {
  const ResultBadge({required this.label, required this.color, super.key});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      child: Text(
        label.toUpperCase(),
        style: AppTypography.fieldLabel.copyWith(color: AppColors.onPrimary),
        textAlign: TextAlign.center,
      ),
    ),
  );
}

class _ReferenceRow extends StatelessWidget {
  const _ReferenceRow({required this.reference});

  final String reference;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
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
        IconButton(
          tooltip: l10n.copyReference,
          icon: const Icon(LucideIcons.copy, size: 20),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: reference));
            if (!context.mounted) return;
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l10n.copied)));
          },
        ),
      ],
    );
  }
}
