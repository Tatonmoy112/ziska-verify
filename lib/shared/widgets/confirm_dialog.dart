import 'package:flutter/material.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// Asks before an action that cannot be taken back, the same everywhere
/// (final.md §19 N12): the title, what happens, Cancel and the action as
/// link-style text buttons. A [destructive] action (Log Out, leaving a
/// report) is red. `true` when the official confirms.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
  required String cancel,
  bool destructive = false,
  Key? confirmKey,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      // One line on every phone (P-107).
      title: OneLineText(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(cancel),
        ),
        TextButton(
          key: confirmKey,
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(
            confirm,
            style: destructive
                ? AppTypography.link.copyWith(color: AppColors.danger)
                : null,
          ),
        ),
      ],
    ),
  );
  return answer ?? false;
}
