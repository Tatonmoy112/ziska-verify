import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';

/// A search field (final.md §14.1): the Login field's box, text and height
/// with a search icon and the [hint] inside, and no label above (the
/// user's decision of 2026-11-30, §19 N12). A clear button shows while
/// there is text. History, the check picker, and the retail user picker.
class AppSearchField extends StatefulWidget {
  const AppSearchField({
    required this.hint,
    required this.onChanged,
    this.controller,
    this.onClear,
    this.maxLength,
    this.fieldKey,
    super.key,
  });

  final String hint;
  final ValueChanged<String> onChanged;

  /// The search's text, when the screen owns it; otherwise the field keeps
  /// its own.
  final TextEditingController? controller;

  /// Clears the search the screen's way; without it the clear button
  /// empties the field and reports the empty text to [onChanged].
  final VoidCallback? onClear;
  final int? maxLength;

  /// Key of the inner [TextField], for tests.
  final Key? fieldKey;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  TextEditingController? _own;

  TextEditingController get _text =>
      widget.controller ?? (_own ??= TextEditingController());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  void _clear() {
    if (widget.onClear case final clear?) {
      clear();
    } else {
      _text.clear();
      widget.onChanged('');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _text,
      builder: (context, value, _) => TextField(
        key: widget.fieldKey,
        controller: _text,
        maxLength: widget.maxLength,
        onChanged: widget.onChanged,
        textInputAction: TextInputAction.search,
        style: AppTypography.body,
        decoration: InputDecoration(
          hintText: widget.hint,
          prefixIcon: const Icon(LucideIcons.search, size: AppIconSize.lg),
          counterText: '',
          // A long hint wraps instead of ending with "…" (as every field).
          hintMaxLines: 3,
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: l10n.clearSearch,
                  icon: const Icon(LucideIcons.x, size: AppIconSize.md),
                  onPressed: _clear,
                ),
        ),
      ),
    );
  }
}
