import 'package:flutter/material.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/widgets/app_dialog.dart';

/// A picker in a dialog as tall as the screen: its title, its search, and
/// its list, kept above the keyboard while searching (production audit
/// P-40: the check and retail user pickers' frame, written once; a dialog
/// since the user's decision of 2026-12-03, final.md §19 N24), on
/// [AppDialog].
class PickerDialogFrame extends StatelessWidget {
  const PickerDialogFrame({
    required this.title,
    required this.search,
    required this.list,
    super.key,
  });

  final String title;
  final Widget search;

  /// Fills the room under the search.
  final Widget list;

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      key: const Key('picker.frame'),
      title: title,
      fill: true,
      padded: false,
      // With the title: at a large font both scroll above the list.
      above: Padding(
        // The dialog's sides (24), as its title.
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.xxs,
          AppSpacing.screen,
          AppSpacing.md,
        ),
        child: search,
      ),
      child: list,
    );
  }
}
