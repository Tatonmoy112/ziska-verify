import 'package:flutter/material.dart';
import 'package:ziska_verify/shared/design_system/theme/app_theme.dart';

/// Every short message at the bottom of the screen (final.md §14.1, §19
/// N12): one look, the theme's.
void showAppMessage(
  BuildContext context,
  String text, {
  ({String label, VoidCallback onPressed})? action,
}) => ScaffoldMessenger.of(context).showAppMessage(text, action: action);

/// The same message from a messenger taken before a wait, when the page
/// may be gone by the time it shows.
extension AppMessenger on ScaffoldMessengerState {
  /// [action]: one button on the message, such as Open Settings. It sits
  /// under the text, at its end, where its label may wrap: in the
  /// message's own action slot a long label at a large font runs past a
  /// small phone's edge (N19).
  void showAppMessage(
    String text, {
    ({String label, VoidCallback onPressed})? action,
  }) => showSnackBar(
    SnackBar(
      content: action == null
          ? Text(text)
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(text),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Builder(
                    builder: (context) => TextButton(
                      style: AppTheme.messageAction(context),
                      onPressed: () {
                        hideCurrentSnackBar();
                        action.onPressed();
                      },
                      child: Text(action.label, textAlign: TextAlign.end),
                    ),
                  ),
                ),
              ],
            ),
    ),
  );
}
