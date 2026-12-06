import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/utils/display_time.dart';
import 'package:ziska_verify/core/utils/reference_display.dart';
import 'package:ziska_verify/features/history/domain/entities/check.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/app_card.dart';
import 'package:ziska_verify/shared/widgets/app_pill.dart';
import 'package:ziska_verify/shared/widgets/large_text.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// The badge, its colour, and the sentence of a check in History: Genuine
/// or Invalid only, no reasons (the user's decision of 2026-11-29, final.md
/// §13.4).
(String, Color, String) checkLookStyle(CheckLook look, AppLocalizations l) =>
    switch (look) {
      CheckLook.genuine => (
        l.sessionGenuine,
        AppColors.success,
        l.resultValidTitle,
      ),
      CheckLook.invalid => (
        l.sessionInvalid,
        AppColors.danger,
        l.resultInvalidTitle,
      ),
    };

/// One check in History (final.md §13.4), in the Figma "product
/// history" layout: the serial and the result badge; batch, day, and time;
/// who checked it, and where (its city, or "Location unknown"); a grey box
/// saying Genuine or Invalid; the way, the
/// session when the check belongs to one, and the reference (SRS
/// FR-HIS-04: "the official, and the session if any"). The official is
/// always the one logged in (backend D61). Under the city, who held the
/// item when it was checked, when the answer names them and the build
/// shows it: the name beside a building icon (final.md N25).
class CheckTile extends StatelessWidget {
  const CheckTile({
    required this.check,
    this.number,
    this.showsDistributor = false,
    super.key,
  });

  final CheckRecord check;

  /// A real backend's build: the distributor's name is shown
  /// (`AppConfig.showDistributor`; never in the mock build, N25).
  final bool showsDistributor;

  /// The place in a tracking log ("01"), newest first; none in the plain
  /// list.
  final int? number;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final (label, color, sentence) = checkLookStyle(check.look, l10n);
    final (wayIcon, wayLabel) = switch (check.way) {
      CheckWay.qr => (LucideIcons.qrCode, l10n.wayQr),
      CheckWay.serial => (LucideIcons.hash, l10n.waySerial),
      CheckWay.hiddenCode => (LucideIcons.tag, l10n.wayHiddenCode),
      CheckWay.unknown => (LucideIcons.circleHelp, l10n.wayOther),
    };
    final when = DisplayTime.dayAndTime(
      check.at,
      locale,
      now: clock.now(),
      today: l10n.historyToday,
      yesterday: l10n.historyYesterday,
    );
    final details = [
      ?check.product,
      if (check.batch != null) '${l10n.batchLabel} ${check.batch}',
    ].join(' · ');
    final number = this.number;

    return Padding(
      // The row, found by its check whether or not the reference shows.
      key: Key('check.${check.ref}'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        0,
        AppSpacing.screen,
        AppSpacing.sm,
      ),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The badge on the serial's line; the lines under it take the
            // card's full width, so each keeps one line on a small phone
            // (P-101).
            Row(
              children: [
                if (number != null) ...[
                  _Number(number),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  // No serial: the way, while the reference is hidden
                  // (N20).
                  child: OneLineText(
                    check.serial ??
                        (ReferenceDisplay.shown ? check.ref : wayLabel),
                    style: AppTypography.bodyStrong,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                AppPill(
                  label: label,
                  tone: check.look == CheckLook.genuine
                      ? PillTone.success
                      : PillTone.danger,
                ),
              ],
            ),
            if (details.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xxs),
              OneLineText(
                details,
                key: const Key('checkTile.details'),
                style: AppTypography.caption,
              ),
            ],
            OneLineText(
              when,
              key: const Key('checkTile.when'),
              style: AppTypography.caption,
            ),
            if (check.official.trim().isNotEmpty)
              OneLineText(
                l10n.historyCheckedBy(check.official.trim()),
                key: const Key('checkTile.official'),
                style: AppTypography.caption,
              ),
            // Where it was made (backend DEC-431).
            OneLineText(
              check.city ?? l10n.locationUnknown,
              key: const Key('checkTile.city'),
              style: AppTypography.caption,
            ),
            // Who held it then (guide §5; backend DEC-432; N25): the name
            // beside the result card's building icon, so a long name keeps
            // one line on a small phone; a screen reader says "Distributed
            // by" and the name (the user's choice of 2026-12-06).
            if (check.distributor case final name? when showsDistributor)
              Semantics(
                key: const Key('checkTile.distributor'),
                label: l10n.historyDistributedBy(name),
                excludeSemantics: true,
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.building2,
                      size: AppIconSize.xs,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Expanded(
                      child: OneLineText(name, style: AppTypography.caption),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            DecoratedBox(
              key: const Key('checkTile.sentence'),
              decoration: const BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.all(
                  Radius.circular(AppRadius.sm),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Text(
                    sentence,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textStrong,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _Footer(
              way: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    wayIcon,
                    size: AppIconSize.xs,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Flexible(
                    child: Text(
                      // An old serial stack's session is not listed
                      // (QR only, 2026-12-06): its way alone.
                      switch (check.sessionId) {
                        final id? when check.way != CheckWay.serial => [
                          wayLabel,
                          l10n.historySession(shortSessionId(id)),
                        ].join(' · '),
                        _ => wayLabel,
                      },
                      key: const Key('checkTile.way'),
                      style: AppTypography.caption,
                    ),
                  ),
                ],
              ),
              // Hidden while the reference is (N20).
              reference: ReferenceDisplay.shown
                  ? Text(
                      check.ref,
                      key: const Key('checkTile.ref'),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// A session as officials see it: the ID's first 8 characters in capitals
/// ("7F3C2A10"), enough to tell sessions apart on a screen.
String shortSessionId(String id) {
  final plain = id.replaceAll('-', '').toUpperCase();
  return plain.length <= 8 ? plain : plain.substring(0, 8);
}

/// A check's place in a tracking log: "01" in a small grey square.
class _Number extends StatelessWidget {
  const _Number(this.number);

  final int number;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const Key('checkTile.number'),
      decoration: const BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        child: Text(
          number.toString().padLeft(2, '0'),
          style: AppTypography.bodyStrong.copyWith(color: AppColors.primary),
        ),
      ),
    );
  }
}

/// The way on the left, the reference on the right; one above the other
/// at a large font, so the reference never breaks. The way alone while
/// the reference is hidden (N20).
class _Footer extends StatelessWidget {
  const _Footer({required this.way, required this.reference});

  final Widget way;
  final Text? reference;

  @override
  Widget build(BuildContext context) {
    final reference = this.reference;
    if (reference == null) return way;
    if (isLargeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          way,
          const SizedBox(height: AppSpacing.xxs),
          reference,
        ],
      );
    }
    // The reference keeps its own width (it is short); the way takes
    // what is left and wraps if it must.
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: way),
        const SizedBox(width: AppSpacing.sm),
        reference,
      ],
    );
  }
}
