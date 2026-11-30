import 'package:flutter/material.dart';

/// Every short message at the bottom of the screen (final.md §14.1, §19
/// N12): one look, the theme's.
void showAppMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showAppMessage(text);

/// The same message from a messenger taken before a wait, when the page
/// may be gone by the time it shows.
extension AppMessenger on ScaffoldMessengerState {
  void showAppMessage(String text) =>
      showSnackBar(SnackBar(content: Text(text)));
}
