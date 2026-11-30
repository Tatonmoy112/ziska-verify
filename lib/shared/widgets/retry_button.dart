import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/components/buttons/app_button.dart';
import 'package:ziska_verify/shared/widgets/retry_countdown.dart';

/// "Try Again" after a failure, the same everywhere (the user's decision
/// of 2026-11-30, final.md §19 N12): a second action, so the outlined
/// button. After a `429` it waits out [retryAt], counting down in its
/// label ("Try Again in 30 s"), then can be pressed.
class RetryButton extends StatelessWidget {
  const RetryButton({
    required this.onPressed,
    this.retryAt,
    this.loading = false,
    super.key,
  });

  final VoidCallback? onPressed;

  /// When a new request may be sent (`Retry-After`); `null`: at once.
  final DateTime? retryAt;

  /// The retry is under way.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return RetryCountdown(
      until: retryAt,
      builder: (context, wait) => AppButton(
        variant: AppButtonVariant.outlined,
        icon: LucideIcons.refreshCw,
        label: wait > 0 ? l10n.retryIn(wait) : l10n.retry,
        loading: loading,
        onPressed: wait > 0 ? null : onPressed,
      ),
    );
  }
}
