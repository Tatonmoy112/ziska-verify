import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/tools_section.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/widgets/app_empty_state.dart';

/// The Check tab of a role that may not check one item: its tools, or "No
/// Features Yet" (final.md §13.7; production audit P-81).
class NoLookupPage extends StatelessWidget {
  const NoLookupPage({required this.tools, required this.inList, super.key});

  /// The entry points the role allows; none shows "No Features Yet".
  final List<Widget> tools;

  /// It sits in the list that scrolls with the header (a large font, the
  /// phone on its side); otherwise it fills the space below the header.
  final bool inList;

  @override
  Widget build(BuildContext context) {
    if (tools.isEmpty) {
      final l10n = AppLocalizations.of(context);
      return AppEmptyState(
        icon: LucideIcons.lockKeyhole,
        title: l10n.noFeaturesTitle,
        body: l10n.noFeaturesBody,
      );
    }
    final section = ToolsSection(tools: tools);
    return inList
        ? Padding(
            padding: const EdgeInsets.all(AppSpacing.screen),
            child: section,
          )
        : ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [section],
          );
  }
}
