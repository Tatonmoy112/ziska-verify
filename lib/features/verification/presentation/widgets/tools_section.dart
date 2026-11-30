import 'package:flutter/material.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/widgets/app_card.dart';
import 'package:ziska_verify/shared/widgets/icon_action_tile.dart';
import 'package:ziska_verify/shared/widgets/section_label.dart';

class ToolsSection extends StatelessWidget {
  const ToolsSection({required this.tools, super.key});

  final List<Widget> tools;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l10n.toolsTitle),
        const SizedBox(height: AppSpacing.xs),
        ...tools,
      ],
    );
  }
}

class ToolTile extends StatelessWidget {
  const ToolTile({
    required this.icon,
    required this.title,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppCard.gap),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: IconActionTile(icon: icon, title: title, onTap: onTap),
      ),
    );
  }
}
