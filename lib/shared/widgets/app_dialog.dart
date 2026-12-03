import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// Opens the [AppDialog] that [builder] gives. Back, a tap outside it or
/// its X close it with `null`, so nothing changes.
Future<T?> showAppDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showDialog<T>(context: context, builder: builder);

/// A choice in a dialog over the page (the user's decision of 2026-12-03,
/// final.md §19 N21): History's filters and the language. Its title on one
/// line, read as a header, and an X that closes it; the [child] scrolls
/// when it is taller than the screen (a large font), so nothing overflows.
/// It takes the screen's width less the page's sides, so a narrow phone
/// keeps the room.
class AppDialog extends StatelessWidget {
  const AppDialog({
    required this.title,
    required this.child,
    this.padded = true,
    super.key,
  });

  final String title;
  final Widget child;

  /// Whether [child] sits at the 24 px sides; off for a list whose rows
  /// carry the sides themselves (a ListTile's content padding).
  final bool padded;

  /// No wider than this on a tablet.
  static const _maxWidth = 480.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screen,
        vertical: AppSpacing.xl,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.screen,
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      // One line on every phone (P-107).
                      child: OneLineText(
                        title,
                        style: DialogTheme.of(context).titleTextStyle,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('dialog.close'),
                    tooltip: l10n.close,
                    icon: const Icon(LucideIcons.x, size: AppIconSize.lg),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: padded
                    ? const EdgeInsets.fromLTRB(
                        AppSpacing.screen,
                        AppSpacing.xs,
                        AppSpacing.screen,
                        AppSpacing.screen,
                      )
                    : const EdgeInsets.only(bottom: AppSpacing.md),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
