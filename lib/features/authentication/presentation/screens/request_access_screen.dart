import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/errors/app_exception.dart';
import 'package:ziska_verify/features/authentication/domain/entities/access_request.dart';
import 'package:ziska_verify/features/authentication/domain/entities/failure_reasons.dart';
import 'package:ziska_verify/features/authentication/domain/services/password_policy.dart';
import 'package:ziska_verify/features/authentication/domain/usecases/access_request_usecases.dart';
import 'package:ziska_verify/features/authentication/presentation/bloc/request_access_cubit.dart';
import 'package:ziska_verify/features/authentication/presentation/widgets/auth_page.dart';
import 'package:ziska_verify/features/authentication/presentation/widgets/password_rules.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/components/buttons/app_button.dart';
import 'package:ziska_verify/shared/design_system/components/inputs/app_dropdown_field.dart';
import 'package:ziska_verify/shared/design_system/components/inputs/app_otp_field.dart';
import 'package:ziska_verify/shared/design_system/components/inputs/app_password_field.dart';
import 'package:ziska_verify/shared/design_system/components/inputs/app_text_field.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/extensions/failure_message.dart';
import 'package:ziska_verify/shared/widgets/app_empty_state.dart';
import 'package:ziska_verify/shared/widgets/app_spinner.dart';
import 'package:ziska_verify/shared/widgets/failure_banner.dart';
import 'package:ziska_verify/shared/widgets/retry_button.dart';
import 'package:ziska_verify/shared/widgets/retry_countdown.dart';

/// Sign up: the access request of the app API guide §3.9 under the name
/// users see, no login needed (app API guide §3.9, final.md
/// §13.8): the name, the role, the password and the email first; then the
/// emailed code; then the request. Laid out like Login ([AuthPage], final.md
/// §19 N13).
class RequestAccessScreen extends StatefulWidget {
  const RequestAccessScreen({
    required this.onContactOffice,
    this.versionInfo,
    super.key,
  });
  final VoidCallback? onContactOffice;

  /// The installed app's version for the footer; none, no version line.
  final Future<({String version, String build})>? versionInfo;
  @override
  State<RequestAccessScreen> createState() => _RequestAccessScreenState();
}

class _RequestAccessScreenState extends State<RequestAccessScreen> {
  /// Asked once: a rebuild never starts the footer's version again.
  late final Future<({String version, String build})>? _versionInfo =
      widget.versionInfo;
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  int? _role;
  int _codeVersion = 0;

  @override
  void dispose() {
    for (final controller in [_name, _email, _password, _code]) {
      controller.dispose();
    }
    super.dispose();
  }

  bool get _valid => SubmitAccessRequest.formReady(
    name: _name.text,
    email: _email.text,
    password: _password.text,
    roleId: _role,
  );

  /// What a failure says on this form (guide §3.9).
  String _failureText(AppLocalizations l, RequestAccessState state) =>
      switch (state.failure?.exception) {
        UnauthenticatedException() => l.accessWrongCode,
        // The chosen password breaks the rule (guide section 3.9).
        PolicyDeniedException() => l.passwordRuleBroken,
        ConflictException() => l.accessTryLater,
        // "Role not found." on sending (guide §3.9); any other 404 is the
        // app not being available (guide §1).
        NotFoundException(reason: AuthReason.roleGone) when state.rolesLoaded =>
          l.accessRoleUnavailable,
        _ => state.failure?.message(l) ?? '',
      };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cubit = context.read<RequestAccessCubit>();
    AuthPage page(List<Widget> children) => AuthPage(
      title: l.requestAccessTitle,
      subtitle: l.requestAccessSubtitle,
      onBack: () => context.pop(),
      versionInfo: _versionInfo,
      children: children,
    );
    return BlocConsumer<RequestAccessCubit, RequestAccessState>(
      listener: (_, state) {
        if (_codeVersion != state.codeVersion) {
          _code.clear();
          _codeVersion = state.codeVersion;
        }
        if (state.stage == AccessStage.pending) {
          _password.clear();
          _code.clear();
        }
        if (_role != null && !state.roles.any((r) => r.id == _role)) {
          setState(() => _role = null);
        }
      },
      listenWhen: (a, b) =>
          a.stage != b.stage ||
          a.roles != b.roles ||
          a.codeVersion != b.codeVersion,
      // Built once per state: only the banner and the buttons count down a
      // 429 (production audit P-79).
      builder: (_, state) => switch (state.stage) {
        AccessStage.loading => page(const [AppSpinner.page()]),
        AccessStage.pending => page(const [_PendingView()]),
        AccessStage.form || AccessStage.code => page([
          if (state.failure case final failure?) ...[
            FailureBanner(
              failure: failure,
              message: _failureText(l, state),
              retryAt: state.retryAt,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (!state.rolesLoaded)
            // The load failed (the banner above says why): only Try
            // again, never "Ask the office" (audit H4).
            RetryButton(
              key: const Key('access.retryRoles'),
              retryAt: state.retryAt,
              onPressed: () => unawaited(cubit.load()),
            )
          else if (state.roles.isEmpty)
            _NoRolesView(
              retryAt: state.retryAt,
              onContactOffice: widget.onContactOffice,
              onRetry: () => unawaited(cubit.load()),
            )
          else
            ..._form(l, state, cubit),
        ]),
      },
    );
  }

  /// The name, the role, the password and the email; then the code and the
  /// request.
  List<Widget> _form(
    AppLocalizations l,
    RequestAccessState state,
    RequestAccessCubit cubit,
  ) => [
    AppTextField(
      label: l.accessName,
      fieldKey: const Key('access.name'),
      controller: _name,
      enabled: !state.busy,
      hint: l.accessNameHint,
      prefixIcon: LucideIcons.user,
      // UTF-16 units, as the server counts a name (B5).
      inputFormatters: const [Utf16Limit(AccessRequest.nameMaxLength)],
      onChanged: (_) => setState(() {}),
    ),
    const SizedBox(height: AppSpacing.md),
    AppDropdownField<int>(
      // A new list of roles starts the field again.
      key: ValueKey((_role, state.roles.map((r) => r.id).join(','))),
      fieldKey: const Key('access.role'),
      label: l.accessRole,
      value: state.roles.any((r) => r.id == _role) ? _role : null,
      hint: l.accessRoleHint,
      prefixIcon: LucideIcons.briefcase,
      items: [
        for (final role in state.roles) (value: role.id, label: role.name),
      ],
      onChanged: state.busy ? null : (role) => setState(() => _role = role),
    ),
    const SizedBox(height: AppSpacing.md),
    AppPasswordField(
      label: l.accessPassword,
      showLabel: l.accessShowPassword,
      hideLabel: l.accessHidePassword,
      fieldKey: const Key('access.password'),
      controller: _password,
      enabled: !state.busy,
      autofillHints: const [AutofillHints.newPassword],
      onChanged: (_) => setState(() {}),
    ),
    PasswordRules(check: const PasswordPolicy().check(_password.text)),
    const SizedBox(height: AppSpacing.md),
    AppTextField(
      label: l.accessEmail,
      fieldKey: const Key('access.email'),
      controller: _email,
      enabled: !state.busy,
      hint: l.emailHint,
      prefixIcon: LucideIcons.mail,
      autofillHints: const [AutofillHints.email],
      keyboardType: TextInputType.emailAddress,
      onChanged: (_) {
        cubit.emailEdited();
        _code.clear();
        setState(() {});
      },
    ),
    const SizedBox(height: AppSpacing.md),
    // Each request waits out its own 429 (guide 1: codes and requests are
    // counted apart).
    RetryCountdown(
      until: state.codeRetryAt,
      builder: (_, wait) => AppButton(
        label: state.stage == AccessStage.code
            ? l.accessResend
            : l.accessSendCode,
        key: const Key('access.sendCode'),
        loading: state.busy && !state.submitting,
        onPressed: !_valid || state.busy || wait > 0
            ? null
            : () => unawaited(cubit.sendCode(_email.text)),
      ),
    ),
    if (state.stage == AccessStage.code) ...[
      const SizedBox(height: AppSpacing.md),
      Text(l.accessCodeSent, style: AppTypography.body),
      const SizedBox(height: AppSpacing.sm),
      AppOtpField(
        key: ValueKey(state.codeVersion),
        label: l.accessCode,
        fieldKey: const Key('access.code'),
        controller: _code,
        enabled: !state.busy,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: AppSpacing.md),
      RetryCountdown(
        until: state.submitRetryAt,
        builder: (_, wait) => AppButton(
          label: l.accessSubmit,
          key: const Key('access.submit'),
          loading: state.busy && state.submitting,
          onPressed:
              !_valid ||
                  _code.text.length != AppOtpField.length ||
                  state.busy ||
                  wait > 0
              ? null
              : () => unawaited(
                  cubit.submit(
                    AccessRequest(
                      email: _email.text.trim(),
                      code: _code.text,
                      name: _name.text,
                      roleId: _role!,
                      password: _password.text,
                    ),
                  ),
                ),
        ),
      ),
    ],
  ];
}

/// The request was sent: the office answers by email.
class _PendingView extends StatelessWidget {
  const _PendingView();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AppEmptyState(
      icon: LucideIcons.mailCheck,
      iconColor: AppColors.success,
      title: l.accessPending,
      titleKey: const Key('access.pending'),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      action: AppButton(label: l.backToLogin, onPressed: () => context.pop()),
    );
  }
}

/// No role can be asked for: ask the office, or try again.
class _NoRolesView extends StatelessWidget {
  const _NoRolesView({
    required this.retryAt,
    required this.onContactOffice,
    required this.onRetry,
  });

  final DateTime? retryAt;
  final VoidCallback? onContactOffice;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AppEmptyState(
      icon: LucideIcons.userX,
      title: l.accessNoRoles,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      action: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (onContactOffice != null) ...[
            AppButton(label: l.accessContactOffice, onPressed: onContactOffice),
            const SizedBox(height: AppSpacing.sm),
          ],
          RetryButton(retryAt: retryAt, onPressed: onRetry),
        ],
      ),
    );
  }
}
