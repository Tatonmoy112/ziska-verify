import 'package:flutter/material.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/widgets/app_bottom_sheet.dart';

/// A picker in a bottom sheet: its title, its search, and its list, kept
/// above the keyboard while searching (production audit P-40: the check
/// and retail user pickers' frame, written once), on [AppBottomSheet].
class PickerSheetFrame extends StatelessWidget {
  const PickerSheetFrame({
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
    return AppBottomSheet(
      key: const Key('picker.frame'),
      title: title,
      fill: true,
      padded: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            // The page's sides (24), as History's search.
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              0,
              AppSpacing.screen,
              AppSpacing.md,
            ),
            child: search,
          ),
          Expanded(child: list),
        ],
      ),
    );
  }
}
