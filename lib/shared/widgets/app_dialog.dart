import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// Opens the [AppDialog] that [builder] gives. Back, a tap outside it or
/// its X close it with `null`, so nothing changes.
Future<T?> showAppDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showDialog<T>(context: context, builder: builder);

/// A choice in a dialog over the page (the user's decision of 2026-12-03,
/// final.md §19 N21, N24): History's filters, the language, Add Photo and
/// the pickers. Its title on one line, read as a header, and an X that
/// closes it; the [child] scrolls when it is taller than the screen (a
/// large font), so nothing overflows. It takes the screen's width less the
/// page's sides, so a narrow phone keeps the room.
class AppDialog extends StatelessWidget {
  const AppDialog({
    required this.title,
    required this.child,
    this.padded = true,
    this.fill = false,
    this.above,
    super.key,
  });

  final String title;
  final Widget child;

  /// Whether [child] sits at the 24 px sides; off for a list whose rows
  /// carry the sides themselves (a ListTile's content padding).
  final bool padded;

  /// The dialog takes the screen's height (less its 24 px and the
  /// keyboard: [Dialog] keeps out of it) and leaves the room under the
  /// title to [child], a list that scrolls itself: a picker.
  final bool fill;

  /// In a [fill] dialog, what sits under the title and above the list (a
  /// picker's search). It stays with the title: see [_topShare].
  final Widget? above;

  /// No wider than this on a tablet.
  static const _maxWidth = 480.0;

  /// In a [fill] dialog the title and [above] take at most this share of
  /// it and scroll there, so the list always keeps the rest: at a large
  /// font the search would not leave it any room (P-111).
  static const _topShare = 0.6;

  @override
  Widget build(BuildContext context) {
    final header = _DialogHeader(title, small: fill);
    final above = this.above;
    return Dialog(
      // A picker takes nearly the whole screen: 8 px at the sides keep its
      // title and its rows on one line on a 320 dp phone, as in the sheet
      // it was (TC-UI-241, -245).
      insetPadding: EdgeInsets.symmetric(
        horizontal: fill ? AppSpacing.xs : AppSpacing.screen,
        vertical: AppSpacing.xl,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: fill
            ? LayoutBuilder(
                builder: (context, box) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: box.maxHeight * _topShare,
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [header, ?above],
                        ),
                      ),
                    ),
                    Expanded(
                      child: padded
                          ? Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.screen,
                              ),
                              child: child,
                            )
                          : child,
                    ),
                  ],
                ),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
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

/// A dialog's title on one line, read as a header, and its X.
class _DialogHeader extends StatelessWidget {
  const _DialogHeader(this.title, {required this.small});

  final String title;

  /// A picker's title is a step smaller (`heading`, 18): with the X beside
  /// it, "Choose a Retail User" in Bangla keeps one line on a 320 dp phone
  /// at 1.3× (TC-UI-241).
  final bool small;

  @override
  Widget build(BuildContext context) => Padding(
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
              style: small
                  ? DialogTheme.of(
                      context,
                    ).titleTextStyle?.merge(AppTypography.heading)
                  : DialogTheme.of(context).titleTextStyle,
            ),
          ),
        ),
        IconButton(
          key: const Key('dialog.close'),
          tooltip: AppLocalizations.of(context).close,
          icon: const Icon(LucideIcons.x, size: AppIconSize.lg),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}
