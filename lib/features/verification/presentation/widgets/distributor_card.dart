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
/// backend D67, DEC-432), on a Genuine and an Invalid result alike:
/// "Distributed by" and the name, then one way to reach them, WeChat when
/// the answer has it, otherwise WhatsApp, never both (the user's decisions
/// of 2026-12-06, final.md §19 N25). WeChat has no link, so its ID is
/// copied; a WhatsApp chat is opened. The brand icons are used here only
/// (TC-UI-226).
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
    final contact = switch (distributor.contact) {
      WeChatContact(value: final id) => _ContactRow(
        part: 'weChat',
        icon: const FaIcon(
          FontAwesomeIcons.weixin,
          size: AppIconSize.lg,
          color: AppColors.weChat,
        ),
        label: l10n.weChatLabel,
        value: id,
        action: IconButton(
          key: const Key('distributor.copy'),
          tooltip: l10n.copyWeChat,
          icon: const Icon(LucideIcons.copy, size: AppIconSize.lg),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: id));
            if (!context.mounted) return;
            showAppMessage(context, l10n.copied);
          },
        ),
      ),
      WhatsAppContact(value: final number) => _ContactRow(
        part: 'whatsApp',
        icon: const FaIcon(
          FontAwesomeIcons.whatsapp,
          size: AppIconSize.lg,
          color: AppColors.whatsApp,
        ),
        label: l10n.whatsAppLabel,
        value: number,
        action: IconButton(
          key: const Key('distributor.whatsApp'),
          tooltip: l10n.openWhatsApp,
          icon: const Icon(LucideIcons.messageCircle, size: AppIconSize.lg),
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            if (!await launcher.whatsApp(number)) {
              // No app opens it: the number, to use by hand.
              messenger.showAppMessage(l10n.noWhatsApp(number));
            }
          },
        ),
      ),
      null => null,
    };

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(name: distributor.name),
          if (contact != null) ...[
            const Divider(height: AppSpacing.xl),
            contact,
          ],
        ],
      ),
    );
  }
}

/// "Distributed by" and the name.
class _Header extends StatelessWidget {
  const _Header({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // The icon beside "Distributed by", so that the name has the card's
    // whole width.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.distributedBy,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Icon(
              LucideIcons.building2,
              size: AppIconSize.lg,
              color: AppColors.textMuted,
            ),
          ],
        ),
        OneLineText(name, style: AppTypography.bodyStrong),
      ],
    );
  }
}

/// The way to reach the distributor: its logo, the label over the ID or
/// number (read as one: "WeChat szmed_01"), and what a tap does.
class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.part,
    required this.icon,
    required this.label,
    required this.value,
    required this.action,
  });

  /// Names the row's key, `distributor.row.<part>`.
  final String part;
  final Widget icon;
  final String label;

  /// An ID or a number: one line, drawn as small as it must be, never
  /// split (N19; the user's choice of 2026-12-03).
  final String value;
  final Widget action;

  @override
  Widget build(BuildContext context) => Row(
    key: Key('distributor.row.$part'),
    children: [
      Expanded(
        child: MergeSemantics(
          child: Row(
            children: [
              // One width for both logos, so that the label sits where the
              // other's would.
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
                    OneLineText.number(value, style: AppTypography.bodyStrong),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      action,
    ],
  );
}
