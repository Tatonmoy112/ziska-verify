import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// A choice among a few values, drawn as the Login field (the user's
/// decision of 2026-11-30, final.md §19 N12): the upper-case label above,
/// the same box, height and text, a leading icon, and a chevron. Its menu
/// opens under the field at the field's width, or above it when there is
/// no room below; never over it (TC-UI-218 … -220).
class AppDropdownField<T> extends StatelessWidget {
  const AppDropdownField({
    required this.label,
    required this.items,
    required this.onChanged,
    this.value,
    this.hint,
    this.prefixIcon,
    this.errorText,
    this.fieldKey,
    super.key,
  });

  final String label;

  /// Each choice: its value and the text shown for it.
  final List<({T value, String label})> items;

  /// `null` holds the field (while a request runs).
  final ValueChanged<T?>? onChanged;
  final T? value;
  final String? hint;
  final IconData? prefixIcon;
  final String? errorText;

  /// Key of the inner field, for tests.
  final Key? fieldKey;

  /// The menu shows this many rows, then scrolls.
  static const _rows = 5;
  static const _rowHeight = 48.0;

  /// The chevron's button: the icon and its padding.
  static const double _iconButton = AppIconSize.lg + 2 * AppSpacing.xs;

  /// At a large font the hint takes as many lines as it needs: more than
  /// any hint here ever takes.
  static const _largeHintLines = 8;

  /// The hint's style when it would not fit on one line: drawn smaller, to
  /// 80% at most, as `OneLineText` draws a text (P-100); `null` when it fits
  /// or at a large font, where it is left to the field. `DropdownMenu` takes
  /// its hint as a string only, so its size is worked out here.
  TextStyle? _fittedHint(BuildContext context, double width, TextStyle text) {
    final hint = this.hint;
    if (hint == null || !width.isFinite) return null;
    final scaler = MediaQuery.textScalerOf(context);
    if (scaler.scale(1) > OneLineText.largestOneLineFont + 0.001) return null;
    final theme = Theme.of(context).inputDecorationTheme;
    final style = text.merge(theme.hintStyle);
    final painter = TextPainter(
      text: TextSpan(text: hint, style: style),
      textScaler: scaler,
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();
    final needed = painter.width;
    painter.dispose();
    // The box's text line: the field's padding on both sides (the theme's
    // 16), the leading icon's place, and the chevron's.
    final room =
        width -
        2 * AppSpacing.md -
        (prefixIcon == null ? 0 : _rowHeight) -
        _rowHeight;
    if (needed <= room) return null;
    final scale = math.max(OneLineText.smallest, room / needed);
    return style.apply(fontSizeFactor: scale);
  }

  @override
  Widget build(BuildContext context) {
    // On the inherited style, as a TextField's text: the theme's font.
    final text = DefaultTextStyle.of(context).style.merge(AppTypography.body);
    final rowStyle = MenuItemButton.styleFrom(
      textStyle: text,
      foregroundColor: AppColors.textStrong,
      // The field's text line: its icon, then the text.
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      minimumSize: const Size.fromHeight(_rowHeight),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: AppTypography.fieldLabel),
        const SizedBox(height: AppSpacing.xs),
        LayoutBuilder(
          builder: (context, box) {
            final hintStyle = _fittedHint(context, box.maxWidth, text);
            // Above 1.3× the font the hint wraps and the box grows; never
            // cut (P-111). The field's own text is one line, so its hint
            // would otherwise be one line too.
            final largeFont =
                MediaQuery.textScalerOf(context).scale(1) >
                OneLineText.largestOneLineFont + 0.001;
            return DropdownMenu<T>(
              key: fieldKey,
              // A new value from outside starts the field again.
              initialSelection: value,
              enabled: onChanged != null,
              onSelected: onChanged,
              // Tap to open; no keyboard, nothing typed.
              requestFocusOnTap: false,
              // The field and its menu fill the column: the menu is the
              // field's width.
              expandedInsets: EdgeInsets.zero,
              hintText: hint,
              errorText: errorText,
              textStyle: text,
              // The app's own field box (the Login field), not Material's.
              // The chevron's button no taller than the text line and its
              // padding, so the box keeps the Login field's height.
              inputDecorationTheme: Theme.of(context).inputDecorationTheme
                  .copyWith(
                    suffixIconConstraints: const BoxConstraints(
                      minWidth: _rowHeight,
                      maxHeight: _iconButton,
                    ),
                    hintStyle: hintStyle,
                    hintMaxLines: largeFont ? _largeHintLines : null,
                  ),
              leadingIcon: prefixIcon == null
                  ? null
                  : Icon(prefixIcon, size: AppIconSize.lg),
              trailingIcon: const Icon(
                LucideIcons.chevronDown,
                size: AppIconSize.lg,
              ),
              selectedTrailingIcon: const Icon(
                LucideIcons.chevronUp,
                size: AppIconSize.lg,
              ),
              // A small gap under the field.
              alignmentOffset: const Offset(0, AppSpacing.xxs),
              menuHeight: items.length > _rows ? _rows * _rowHeight : null,
              menuStyle: const MenuStyle(
                backgroundColor: WidgetStatePropertyAll(AppColors.background),
                surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
                elevation: WidgetStatePropertyAll(4),
                padding: WidgetStatePropertyAll(
                  EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                ),
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: AppRadius.input,
                    side: BorderSide(color: AppColors.border),
                  ),
                ),
              ),
              dropdownMenuEntries: [
                for (final item in items)
                  DropdownMenuEntry<T>(
                    value: item.value,
                    label: item.label,
                    style: rowStyle,
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
