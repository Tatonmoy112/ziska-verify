import 'package:flutter/material.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';

/// The upper-case label above a group (final.md §14.1, §19 N12): "MORE",
/// "WHAT YOU CAN DO", "WAY", "PHOTOS". The text is written in Title Case
/// and made upper case here, once.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(text.toUpperCase(), style: AppTypography.fieldLabel),
  );
}
