import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/features/authentication/domain/services/password_policy.dart';
import 'package:ziska_verify/features/authentication/presentation/widgets/password_rules.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/components/inputs/app_password_field.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';

/// A new password, its rules as typed, and the same again: the one form
/// Reset and Change password share (production audit P-78). [ready] is the
/// one place that decides when it may be sent (guide §3.6). "Passwords
/// match" shows once both are typed the same (final.md §19 N23).
class NewPasswordFields extends StatelessWidget {
  const NewPasswordFields({
    required this.password,
    required this.repeat,
    required this.passwordKey,
    required this.repeatKey,
    required this.onChanged,
    super.key,
  });

  final TextEditingController password;
  final TextEditingController repeat;

  /// The fields' keys, kept per screen (`reset.new`, `change.repeat`…).
  final Key passwordKey;
  final Key repeatKey;

  /// Called on every edit, so the screen can enable its button.
  final VoidCallback onChanged;

  static const _policy = PasswordPolicy();

  /// The password keeps the rule and was typed the same twice.
  static bool ready(String password, String repeat) =>
      _policy.check(password).isValid && password == repeat;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final differs = repeat.text.isNotEmpty && password.text != repeat.text;
    final matches = repeat.text.isNotEmpty && password.text == repeat.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppPasswordField(
          fieldKey: passwordKey,
          label: l10n.newPasswordLabel,
          showLabel: l10n.showPassword,
          hideLabel: l10n.hidePassword,
          controller: password,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.newPassword],
          onChanged: (_) => onChanged(),
        ),
        PasswordRules(check: _policy.check(password.text)),
        const SizedBox(height: AppSpacing.md),
        AppPasswordField(
          fieldKey: repeatKey,
          label: l10n.confirmPasswordLabel,
          showLabel: l10n.showPassword,
          hideLabel: l10n.hidePassword,
          controller: repeat,
          autofillHints: const [AutofillHints.newPassword],
          errorText: differs ? l10n.passwordsDoNotMatch : null,
          onChanged: (_) => onChanged(),
        ),
        if (matches)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.circleCheck,
                    size: AppIconSize.md,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      l10n.passwordsMatch,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
