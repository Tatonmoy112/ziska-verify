import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';

/// A choice among a few values, drawn as the Login field (the user's
/// decision of 2026-11-30, final.md §19 N12): the upper-case label above,
/// the same box, height and text, a leading icon, and a chevron.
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
  final List<DropdownMenuItem<T>> items;

  /// `null` holds the field (while a request runs).
  final ValueChanged<T?>? onChanged;
  final T? value;
  final String? hint;
  final IconData? prefixIcon;
  final String? errorText;

  /// Key of the inner dropdown, for tests.
  final Key? fieldKey;

  /// Flutter's dense dropdown row; the text field's line is the body
  /// style's. The difference comes off the box's padding, so both are one
  /// height.
  static const _denseRow = 24.0;
  static final double _trim =
      (_denseRow - AppTypography.body.fontSize! * AppTypography.body.height!) /
      2;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: AppTypography.fieldLabel),
        const SizedBox(height: AppSpacing.xs),
        DropdownButtonFormField<T>(
          key: fieldKey,
          initialValue: value,
          // Dense (the default): the text field's height, not a menu row's.
          isExpanded: true,
          items: items,
          onChanged: onChanged,
          // On the inherited style, as a TextField's text: the theme's font.
          style: DefaultTextStyle.of(context).style.merge(AppTypography.body),
          icon: const Icon(LucideIcons.chevronDown, size: AppIconSize.lg),
          decoration: InputDecoration(
            contentPadding: EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md - _trim,
            ),
            hintText: hint,
            prefixIcon: prefixIcon == null
                ? null
                : Icon(prefixIcon, size: AppIconSize.lg),
            errorText: errorText,
          ),
        ),
      ],
    );
  }
}
