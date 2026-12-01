import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/locale/app_languages.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/app_bottom_sheet.dart';

/// The language sheet of Profile and of the language button (final.md §16,
/// §19 N17): every language of `AppLanguages`, named in its own language,
/// the current one marked. Returns the picked language's code, or `null`.
Future<String?> showLanguageSheet(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  final current = Localizations.localeOf(context).languageCode;
  return AppBottomSheet.show<String>(
    context,
    builder: (context) => AppBottomSheet(
      title: l10n.languageTitle,
      padded: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final language in AppLanguages.all)
            ListTile(
              key: Key('language.${language.code}'),
              selected: language.code == current,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screen,
              ),
              title: Text(language.name, style: AppTypography.bodyStrong),
              trailing: language.code == current
                  ? const Icon(LucideIcons.check, color: AppColors.primary)
                  : null,
              onTap: () => Navigator.of(context).pop(language.code),
            ),
        ],
      ),
    ),
  );
}
