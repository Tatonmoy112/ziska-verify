import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ziska_verify/core/errors/app_exception.dart';
import 'package:ziska_verify/core/errors/result.dart';
import 'package:ziska_verify/features/verification/domain/entities/checked_input.dart';
import 'package:ziska_verify/features/verification/domain/entities/failure_reasons.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/domain/entities/serial_stack.dart';
import 'package:ziska_verify/features/verification/presentation/bloc/serial_stack_cubit.dart';
import 'package:ziska_verify/features/verification/presentation/models/result_view.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/serial_stack_results.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/components/buttons/app_button.dart';
import 'package:ziska_verify/shared/design_system/components/inputs/app_text_field.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/extensions/failure_message.dart';
import 'package:ziska_verify/shared/widgets/app_spinner.dart';
import 'package:ziska_verify/shared/widgets/confirm_dialog.dart';
import 'package:ziska_verify/shared/widgets/failure_banner.dart';
import 'package:ziska_verify/shared/widgets/navy_app_bar.dart';
import 'package:ziska_verify/shared/widgets/retry_countdown.dart';

class SerialStackScreen extends StatefulWidget {
  const SerialStackScreen({
    this.onOpenSession,
    super.key,
  });
  final void Function(String id)? onOpenSession;
  @override
  State<SerialStackScreen> createState() => _SerialStackScreenState();
}

class _SerialStackScreenState extends State<SerialStackScreen>
    with WidgetsBindingObserver {
  final _input = TextEditingController();
  late SerialStackCubit _cubit;
  @override
  void initState() {
    super.initState();
    _input.addListener(() => _cubit.edit(_input.text));
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cubit = context.read<SerialStackCubit>();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _cubit.resume();
    } else {
      _cubit.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _input.dispose();
    super.dispose();
  }

  /// The answer was lost: the stack may already be recorded (a session of
  /// kind `serial`, guide §4.7), and sending it again checks every serial
  /// again. Sent only once the official says so (UI audit 2026-11-22, 6.2).
  Future<void> _resend() async {
    final l = AppLocalizations.of(context);
    final send = await showConfirmDialog(
      context,
      title: l.serialStackResendTitle,
      body: l.serialStackResendBody,
      cancel: l.cancel,
      confirm: l.serialStackResendConfirm,
      confirmKey: const Key('serials.resend'),
    );
    if (send && mounted) unawaited(_cubit.submit());
  }

  /// The box emptied and the stack forgotten: Clear and New Stack.
  void _startOver() {
    _input.clear();
    _cubit.reset();
  }

  /// One row's full result; nothing is retried by itself while it is open.
  Future<void> _openRow(SerialStackRow row, InputFormats? formats) async {
    _cubit.pause();
    await openResult(
      context,
      ResultView(
        result: row.result,
        input: CheckedInput(way: LookupWay.serial, shown: row.serial),
        origin: ResultOrigin.manyItems,
        formats: formats,
      ),
    );
    if (mounted) _cubit.resume();
  }

  /// Send: the formats first if they could not be read; after a lost
  /// answer, only once the official says so; otherwise the box's stack.
  void _send(SerialStackState state) {
    if (state.formats == null) {
      unawaited(_cubit.load());
    } else if (state.uncertain) {
      unawaited(_resend());
    } else {
      unawaited(_cubit.submitText(_input.text));
    }
  }

  /// What the banner says (production audit P-85).
  String _failureText(
    AppLocalizations l,
    SerialStackState state,
    Failure failure,
  ) {
    if (state.recorded) return l.serialStackRecorded;
    if (state.uncertain) return l.serialStackUncertain;
    return switch ((failure.exception, state.badSerial)) {
      (AppException(reason: VerificationReason.serialStackSize), _) =>
        l.serialStackLimit,
      (AppException(reason: VerificationReason.serialInput), final bad?) =>
        l.serialStackBadSerial(
          bad.position,
          bad.value,
          state.formats!.serialMaxDigits,
        ),
      (NetworkException(), _) => l.serialStackNotSent,
      _ => failure.message(l),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final busy = context.select<SerialStackCubit, bool>((c) => c.state.busy);
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        // Grey like every pushed screen (§19 N12).
        backgroundColor: AppColors.surfaceMuted,
        appBar: NavyAppBar(title: l.serialStackTitle),
        body: BlocBuilder<SerialStackCubit, SerialStackState>(
          builder: (_, state) {
            if (state.result case final result?) {
              return SerialStackResults(
                result: result,
                onOpenRow: (row) => unawaited(_openRow(row, state.formats)),
                onOpenSession: switch (widget.onOpenSession) {
                  final open? => () => open(result.session.id),
                  null => null,
                },
                onStartOver: _startOver,
              );
            }
            if (state.formats == null && state.failure == null) {
              return const AppSpinner.page();
            }
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                Text(l.serialStackHint, style: AppTypography.body),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: l.serialStackTitle,
                  fieldKey: const Key('serials.input'),
                  controller: _input,
                  hint: l.serialStackFieldHint,
                  minLines: 4,
                  maxLines: 8,
                  enabled: !state.busy && !state.submitted,
                ),
                // How many go, before sending (SRS FR-STK-01: 1 to 50),
                // counted by the cubit as the stack is sent: each value
                // prepared, so "1000-001" and "1000001" are one serial.
                // It follows the box itself, so Clear takes it away too
                // (finding F-3).
                if (state.draft case final parsed?)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      parsed.repeats > 0
                          ? l.serialStackCountRepeats(
                              parsed.counted,
                              parsed.repeats,
                            )
                          : l.serialStackCount(parsed.counted),
                      key: const Key('serials.count'),
                      style: AppTypography.caption.copyWith(
                        color: parsed.tooMany
                            ? AppColors.danger
                            : AppColors.textBody,
                      ),
                    ),
                  ),
                if (state.failure case final failure?) ...[
                  const SizedBox(height: AppSpacing.md),
                  FailureBanner(
                    failure: failure,
                    message: _failureText(l, state, failure),
                    retryAt: state.retryAt,
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                if (state.recorded)
                  AppButton(
                    key: const Key('serials.new'),
                    label: l.serialStackNew,
                    onPressed: _startOver,
                  )
                else
                  // Only the button counts down a wait; the banner has its
                  // own countdown, and the box is never rebuilt each second
                  // (production audit P-85).
                  RetryCountdown(
                    until: state.retryAt,
                    builder: (_, seconds) => AppButton(
                      key: const Key('serials.submit'),
                      label: state.uncertain
                          ? l.serialStackRetry
                          : l.serialStackSubmit,
                      loading: state.busy,
                      onPressed: seconds > 0 || state.busy
                          ? null
                          : () => _send(state),
                    ),
                  ),
                // A second action: the outlined button, as Clear on the
                // Check tab (final.md §19 N12).
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  variant: AppButtonVariant.outlined,
                  label: l.clear,
                  onPressed: state.busy ? null : _startOver,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
