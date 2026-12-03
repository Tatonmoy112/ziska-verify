import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/locale/app_languages.dart';
import 'package:ziska_verify/core/locale/locale_cubit.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/language_dialog.dart';

/// The language button at the top right of every logged-out screen
/// (final.md §16, §19 N17): the current language's short name; a tap opens
/// the language dialog, and a choice switches the app at once and is kept.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = AppLanguages.of(
      Localizations.localeOf(context).languageCode,
    );
    return Semantics(
      button: true,
      label: '${l10n.languageRow}: ${current.name}',
      excludeSemantics: true,
      // A selector chip, not one of the three buttons (N12): a thin
      // border, the icon and the short name, at least 48 px to tap.
      child: Material(
        key: const Key('auth.language'),
        color: AppColors.background,
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: AppColors.border),
          borderRadius: AppRadius.input,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            final locales = context.read<LocaleCubit>();
            final picked = await showLanguageDialog(context);
            if (picked != null) unawaited(locales.choose(Locale(picked)));
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    LucideIcons.languages,
                    size: AppIconSize.md,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    current.short,
                    // On the inherited style: a bare token would lose the
                    // font.
                    style: DefaultTextStyle.of(context).style.merge(
                      AppTypography.caption.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
