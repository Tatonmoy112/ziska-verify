import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// A labelled text field: an upper-case label above the input (Figma).
class AppTextField extends StatelessWidget {
  const AppTextField({
    required this.label,
    this.controller,
    this.hint,
    this.prefixIcon,
    this.suffix,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.inputFormatters,
    this.obscureText = false,
    this.secret = false,
    this.enabled = true,
    this.errorText,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
    this.style,
    this.fieldKey,
    this.minLines,
    this.maxLines = 1,
    this.textCapitalization = TextCapitalization.none,
    this.counter,
    this.focusNode,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final IconData? prefixIcon;

  /// A button at the field's end: the password field's eye.
  final Widget? suffix;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;

  /// A password or a code: the keyboard never suggests or learns it,
  /// shown or hidden (production audit P-72).
  final bool secret;
  final bool enabled;
  final String? errorText;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextStyle? style;

  /// Key of the inner [TextField], for tests.
  final Key? fieldKey;

  /// The field's focus, when the screen owns it (the Check tab's serial
  /// field).
  final FocusNode? focusNode;

  /// A note over several lines (Report incident).
  final int? minLines;
  final int? maxLines;
  final TextCapitalization textCapitalization;

  /// A counter of the caller's own, for a limit that is not counted the
  /// way [maxLength] counts. Without it no counter is shown.
  final String? counter;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: AppTypography.fieldLabel),
        const SizedBox(height: AppSpacing.xs),
        TextField(
          key: fieldKey,
          controller: controller,
          focusNode: focusNode,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          inputFormatters: inputFormatters,
          obscureText: obscureText,
          enabled: enabled,
          maxLength: maxLength,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          autocorrect: false,
          // A hidden value or a secret is never suggested, and never
          // learned by the keyboard (Android's no-personalized-learning
          // flag; iOS has none, and relies on secure entry and autocorrect
          // off).
          enableSuggestions: !(obscureText || secret),
          enableIMEPersonalizedLearning: !(obscureText || secret),
          minLines: minLines,
          maxLines: obscureText ? 1 : maxLines,
          textCapitalization: textCapitalization,
          // A disabled field is drawn muted, never like an editable value.
          style: enabled
              ? style ?? AppTypography.body
              : (style ?? AppTypography.body).copyWith(
                  color: AppColors.textMuted,
                ),
          decoration: InputDecoration(
            hint: hint == null
                ? null
                : OneLineText(
                    hint!,
                    style: Theme.of(context).inputDecorationTheme.hintStyle,
                  ),
            prefixIcon: prefixIcon == null
                ? null
                : Icon(prefixIcon, size: AppIconSize.lg),
            suffixIcon: suffix,
            errorText: errorText,
            counterText: counter ?? '',
          ),
        ),
      ],
    );
  }
}
