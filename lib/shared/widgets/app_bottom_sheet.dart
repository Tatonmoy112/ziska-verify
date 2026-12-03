import 'package:flutter/material.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// Every bottom sheet of the app (final.md §14.1, §19 N12): the drag
/// handle, out of the system bars, the [title] in `headline` read as a
/// header, and the [child] at the page's 24 px sides.
class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    required this.child,
    this.title,
    this.fill = false,
    this.padded = true,
    this.above,
    super.key,
  });

  /// Opens the sheet [builder] gives, which is an [AppBottomSheet]: the
  /// handle, out of the system bars, as tall as it needs.
  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
  }) => showModalBottomSheet<T>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    isScrollControlled: true,
    builder: builder,
  );

  final String? title;
  final Widget child;

  /// The sheet takes 80 % of the screen and leaves the room under the
  /// title to a list (a picker), kept above the keyboard; otherwise it is
  /// as tall as its content and scrolls when taller than the screen.
  final bool fill;

  /// Whether [child] sits at the 24 px sides; off for a list whose rows
  /// carry the sides themselves (a ListTile's content padding).
  final bool padded;

  /// In a [fill] sheet, what sits under the title and above the list (a
  /// picker's search). It stays with the title: see [_topShare].
  final Widget? above;

  static const _sides = EdgeInsets.symmetric(horizontal: AppSpacing.screen);

  /// In a [fill] sheet the title and [above] take at most this share of
  /// the sheet and scroll there, so the list always keeps the rest: at a
  /// large font a wrapped title and the search would not leave it any
  /// room (P-111).
  static const _topShare = 0.6;

  @override
  Widget build(BuildContext context) {
    final heading = title == null
        ? null
        : Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              0,
              AppSpacing.screen,
              AppSpacing.md,
            ),
            child: Semantics(
              header: true,
              // One line on every phone (P-107).
              child: OneLineText(title!, style: AppTypography.headline),
            ),
          );
    final body = padded ? Padding(padding: _sides, child: child) : child;
    if (fill) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.8,
          child: LayoutBuilder(
            builder: (context, box) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (heading != null || above != null)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: box.maxHeight * _topShare,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [?heading, ?above],
                      ),
                    ),
                  ),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppSpacing.screen),
      // Across the screen whatever the content's width: a column alone
      // takes its widest line's width (F-6).
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [?heading, body],
        ),
      ),
    );
  }
}
