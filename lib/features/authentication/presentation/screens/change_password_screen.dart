import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/errors/app_exception.dart';
import 'package:ziska_verify/core/navigation/route_names.dart';
import 'package:ziska_verify/features/authentication/presentation/bloc/password_cubits.dart';
import 'package:ziska_verify/features/authentication/presentation/bloc/submit_state.dart';
import 'package:ziska_verify/features/authentication/presentation/widgets/auth_page.dart';
import 'package:ziska_verify/features/authentication/presentation/widgets/new_password_fields.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/components/buttons/app_button.dart';
import 'package:ziska_verify/shared/design_system/components/inputs/app_password_field.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/extensions/failure_message.dart';
import 'package:ziska_verify/shared/widgets/app_card.dart';
import 'package:ziska_verify/shared/widgets/app_message.dart';
import 'package:ziska_verify/shared/widgets/failure_banner.dart';
import 'package:ziska_verify/shared/widgets/info_panel.dart';
import 'package:ziska_verify/shared/widgets/navy_app_bar.dart';
import 'package:ziska_verify/shared/widgets/retry_countdown.dart';

/// `me/password` (final.md §6). When [forced], it is the only
/// screen allowed and back is blocked; Log out is the only other way out.
/// There is no "Not now" (backend D65, guide §3.2).
///
/// A pushed screen like the others (final.md §19 N23): the navy app bar on
/// the grey page, a note, the current password in one card and the new one
/// in another, and Save pinned at the bottom, above the keyboard.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({required this.forced, super.key});

  final bool forced;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _repeat = TextEditingController();

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _repeat.dispose();
    super.dispose();
  }

  bool get _ready =>
      _old.text.isNotEmpty && NewPasswordFields.ready(_new.text, _repeat.text);

  String _errorText(AppLocalizations l10n, SubmitState state) =>
      switch (state.failure!.exception) {
        UnauthenticatedException() => l10n.currentPasswordWrong,
        PolicyDeniedException() => l10n.passwordRuleBroken,
        _ => state.failure!.message(l10n),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final screen = BlocConsumer<ChangePasswordCubit, SubmitState>(
      listener: (context, state) {
        if (state.status != SubmitStatus.success) return;
        if (widget.forced) {
          // Continues to Home; the guard shows Splash until the profile has
          // loaded (final.md §9).
          context.goNamed(RouteNames.home);
        } else {
          showAppMessage(context, l10n.passwordChanged);
          // `true`: Profile reloads, so its reminder goes.
          unawaited(Navigator.of(context).maybePop(true));
        }
      },
      // The form: it reads the fields as typed (`setState`).
      builder: (context, state) {
        final busy = state.isSubmitting;
        final failed = state.status == SubmitStatus.failure ? state : null;
        final save = RetryCountdown(
          until: state.retryAt,
          builder: (context, seconds) => AppButton(
            key: const Key('change.submit'),
            label: l10n.changePasswordButton,
            loading: state.isSubmitting,
            onPressed: _ready && !busy && seconds == 0
                ? () => context.read<ChangePasswordCubit>().submit(
                    oldPassword: _old.text,
                    newPassword: _new.text,
                  )
                : null,
          ),
        );
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.screen),
                children: [
                  if (widget.forced)
                    InfoPanel(
                      key: const Key('change.note'),
                      icon: LucideIcons.shieldCheck,
                      child: Text(
                        l10n.changePasswordForcedSubtitle,
                        style: AppTypography.body,
                      ),
                    )
                  else
                    _Note(l10n.changePasswordSubtitle),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    key: const Key('change.card.current'),
                    child: AppPasswordField(
                      fieldKey: const Key('change.old'),
                      label: l10n.currentPasswordLabel,
                      showLabel: l10n.showPassword,
                      hideLabel: l10n.hidePassword,
                      controller: _old,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    key: const Key('change.card.new'),
                    child: NewPasswordFields(
                      password: _new,
                      repeat: _repeat,
                      passwordKey: const Key('change.new'),
                      repeatKey: const Key('change.repeat'),
                      onChanged: () => setState(() {}),
                    ),
                  ),
                  if (failed != null) ...[
                    const SizedBox(height: AuthSpacing.bannerAbove),
                    FailureBanner(
                      failure: failed.failure!,
                      retryAt: failed.retryAt,
                      message: _errorText(l10n, failed),
                    ),
                  ],
                  if (widget.forced) ...[
                    const SizedBox(height: AppSpacing.lg),
                    AppButton(
                      key: const Key('change.logout'),
                      label: l10n.logout,
                      // Log Out looks the same wherever it is (Profile).
                      variant: AppButtonVariant.danger,
                      onPressed: busy
                          ? null
                          : () => context.read<ChangePasswordCubit>().logout(),
                    ),
                  ],
                ],
              ),
            ),
            _SaveBar(child: save),
          ],
        );
      },
    );
    return PopScope(
      canPop: !widget.forced,
      child: Scaffold(
        backgroundColor: AppColors.surfaceMuted,
        appBar: NavyAppBar(
          title: widget.forced
              ? l10n.changePasswordTitle
              : l10n.changePasswordRow,
          back: !widget.forced,
        ),
        body: screen,
      ),
    );
  }
}

/// What changing the password does, quietly above the cards.
class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    key: const Key('change.note'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Padding(
        padding: EdgeInsets.only(top: AppSpacing.xxs),
        child: Icon(
          LucideIcons.info,
          size: AppIconSize.md,
          color: AppColors.textMuted,
        ),
      ),
      const SizedBox(width: AppSpacing.xs),
      Expanded(
        child: Text(
          text,
          style: AppTypography.body.copyWith(color: AppColors.textMuted),
        ),
      ),
    ],
  );
}

/// Save, pinned under the form: white with a thin line above it, like the
/// scan session's bar. In the body, so it rides above the keyboard.
class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    key: const Key('change.bar'),
    decoration: const BoxDecoration(
      color: AppColors.background,
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.sm,
          AppSpacing.screen,
          AppSpacing.sm,
        ),
        child: child,
      ),
    ),
  );
}
