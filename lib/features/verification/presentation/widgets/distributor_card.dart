import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/app_card.dart';
import 'package:ziska_verify/shared/widgets/app_message.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// Who distributes the product, and how to reach them on WeChat: the same
/// on every Genuine result (the user's decision of 2026-11-30, final.md
/// §19 N15). Written here only (TC-UI-226).
abstract final class Distributor {
  static const name = 'China Pharmaceutical Ltd';

  /// A placeholder shown to the client until they give the real number.
  static const weChat = '+86 138 0013 8000';
}

/// The distributor under Product Details: its name, then the WeChat logo
/// and number, which can be copied.
class DistributorCard extends StatelessWidget {
  const DistributorCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.distributedBy,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    const OneLineText(
                      Distributor.name,
                      style: AppTypography.bodyStrong,
                    ),
                  ],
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
          const Divider(height: AppSpacing.xl),
          Row(
            children: [
              // Read as one item: "WeChat +86 …".
              Expanded(
                child: MergeSemantics(
                  child: Row(
                    children: [
                      const FaIcon(
                        FontAwesomeIcons.weixin,
                        size: AppIconSize.lg,
                        color: AppColors.weChat,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      // At a large font the label may wrap too, never
                      // push the row past the card.
                      Flexible(
                        child: Text(
                          l10n.weChatLabel,
                          style: AppTypography.caption,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      // The number on one line on every phone, drawn as
                      // small as it must be (the user's choice of
                      // 2026-12-03).
                      const Expanded(
                        child: OneLineText.number(
                          Distributor.weChat,
                          textAlign: TextAlign.end,
                          style: AppTypography.bodyStrong,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                key: const Key('distributor.copy'),
                tooltip: l10n.copyWeChat,
                icon: const Icon(LucideIcons.copy, size: AppIconSize.lg),
                onPressed: () async {
                  await Clipboard.setData(
                    const ClipboardData(text: Distributor.weChat),
                  );
                  if (!context.mounted) return;
                  showAppMessage(context, l10n.copied);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
