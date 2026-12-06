import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/services/launcher/launcher_service.dart';
import 'package:ziska_verify/features/verification/domain/entities/distributor.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/app_card.dart';
import 'package:ziska_verify/shared/widgets/app_message.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// Who the client gave the item to, as the answer says (guide §4.2;
/// backend D67, DEC-432), on a Genuine and an Invalid result alike (the
/// user's decision of 2026-12-06, final.md §19 N25): the name and region,
/// then one row for each way to reach them that the answer has. A phone
/// is called, an email written, a WhatsApp chat opened; WeChat has no link,
/// so its ID is copied. The brand icons are used here only (TC-UI-226).
class DistributorCard extends StatelessWidget {
  const DistributorCard({
    required this.distributor,
    required this.launcher,
    super.key,
  });

  final Distributor distributor;
  final LauncherService launcher;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final d = distributor;

    /// Opens [open]; when no app can, says how to reach them by hand.
    Future<void> reach(Future<bool> open, String otherwise) async {
      final messenger = ScaffoldMessenger.of(context);
      if (!await open) messenger.showAppMessage(otherwise);
    }

    final rows = [
      if (d.contactPerson case final person?)
        _ContactRow(
          part: 'contactPerson',
          icon: const Icon(
            LucideIcons.user,
            size: AppIconSize.lg,
            color: AppColors.textMuted,
          ),
          label: l10n.distributorContactPerson,
          value: person,
        ),
      if (d.phone case final phone?)
        _ContactRow(
          part: 'phone',
          icon: const Icon(
            LucideIcons.phone,
            size: AppIconSize.lg,
            color: AppColors.textMuted,
          ),
          label: l10n.distributorPhone,
          value: phone,
          keepsLine: true,
          action: IconButton(
            key: const Key('distributor.call'),
            tooltip: l10n.callDistributor,
            icon: const Icon(LucideIcons.phoneCall, size: AppIconSize.lg),
            onPressed: () =>
                reach(launcher.call(phone), l10n.noPhoneApp(phone)),
          ),
        ),
      if (d.email case final email?)
        _ContactRow(
          part: 'email',
          icon: const Icon(
            LucideIcons.mail,
            size: AppIconSize.lg,
            color: AppColors.textMuted,
          ),
          label: l10n.emailLabel,
          value: email,
          keepsLine: true,
          action: IconButton(
            key: const Key('distributor.email'),
            tooltip: l10n.emailDistributor,
            icon: const Icon(LucideIcons.send, size: AppIconSize.lg),
            onPressed: () =>
                reach(launcher.email(to: email), l10n.noMailApp(email)),
          ),
        ),
      if (d.whatsApp case final number?)
        _ContactRow(
          part: 'whatsApp',
          icon: const FaIcon(
            FontAwesomeIcons.whatsapp,
            size: AppIconSize.lg,
            color: AppColors.whatsApp,
          ),
          label: l10n.whatsAppLabel,
          value: number,
          keepsLine: true,
          action: IconButton(
            key: const Key('distributor.whatsApp'),
            tooltip: l10n.openWhatsApp,
            icon: const Icon(
              LucideIcons.messageCircle,
              size: AppIconSize.lg,
            ),
            onPressed: () =>
                reach(launcher.whatsApp(number), l10n.noWhatsApp(number)),
          ),
        ),
      if (d.weChat case final weChat?)
        _ContactRow(
          part: 'weChat',
          icon: const FaIcon(
            FontAwesomeIcons.weixin,
            size: AppIconSize.lg,
            color: AppColors.weChat,
          ),
          label: l10n.weChatLabel,
          value: weChat,
          keepsLine: true,
          action: IconButton(
            key: const Key('distributor.copy'),
            tooltip: l10n.copyWeChat,
            icon: const Icon(LucideIcons.copy, size: AppIconSize.lg),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: weChat));
              if (!context.mounted) return;
              showAppMessage(context, l10n.copied);
            },
          ),
        ),
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(name: d.name, region: d.region),
          if (rows.isNotEmpty) ...[
            const Divider(height: AppSpacing.xl),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: rows,
            ),
          ],
        ],
      ),
    );
  }
}

/// "Distributed by", the name, and the region under it when known.
class _Header extends StatelessWidget {
  const _Header({required this.name, required this.region});

  final String name;
  final String? region;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final muted = AppTypography.caption.copyWith(color: AppColors.textMuted);
    // The icon beside "Distributed by", so that the name has the card's
    // whole width.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(l10n.distributedBy, style: muted)),
            const SizedBox(width: AppSpacing.sm),
            const Icon(
              LucideIcons.building2,
              size: AppIconSize.lg,
              color: AppColors.textMuted,
            ),
          ],
        ),
        OneLineText(name, style: AppTypography.bodyStrong),
        if (region case final region?)
          Text(region, key: const Key('distributor.region'), style: muted),
      ],
    );
  }
}

/// One way to reach the distributor: its icon, the label over the value
/// (read as one: "Phone +880…"), and what a tap does, if anything.
class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.part,
    required this.icon,
    required this.label,
    required this.value,
    this.keepsLine = false,
    this.action,
  });

  /// Names the row's key, `distributor.row.<part>`.
  final String part;
  final Widget icon;
  final String label;
  final String value;

  /// A number, an ID or an address: kept on one line, drawn as small as
  /// it must be, never split (N19; the user's choice of 2026-12-03).
  final bool keepsLine;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
    key: Key('distributor.row.$part'),
    children: [
      Expanded(
        child: MergeSemantics(
          child: Row(
            children: [
              // One width for every icon, so that the labels line up: the
              // brand logos are narrower than the others.
              ExcludeSemantics(
                child: SizedBox.square(
                  dimension: AppIconSize.lg,
                  child: Center(child: icon),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (keepsLine)
                      OneLineText.number(
                        value,
                        style: AppTypography.bodyStrong,
                      )
                    else
                      OneLineText(value, style: AppTypography.bodyStrong),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      ?action,
    ],
  );
}
