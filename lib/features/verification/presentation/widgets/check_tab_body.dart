import 'package:flutter/material.dart';
import 'package:ziska_verify/core/errors/result.dart';
import 'package:ziska_verify/features/verification/presentation/bloc/lookup_bloc.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/tools_section.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/extensions/failure_message.dart';
import 'package:ziska_verify/shared/widgets/app_spinner.dart';
import 'package:ziska_verify/shared/widgets/error_banner.dart';
import 'package:ziska_verify/shared/widgets/retry_button.dart';

/// The Check tab's page under its header: the camera, the formats' spinner
/// or Try again while they are missing, and the tools (final.md §13.1,
/// §13.7). Items are checked by QR code only (the user's decision of
/// 2026-12-06): there is no field to type in.
class CheckTabBody extends StatelessWidget {
  const CheckTabBody({
    required this.state,
    required this.camera,
    required this.onRetryFormats,
    required this.tools,
    super.key,
    this.header,
  });

  /// Scrolls with the page at a large font.
  final Widget? header;
  final LookupState state;
  final Widget camera;

  /// Asks for the formats again after they failed.
  final VoidCallback onRetryFormats;
  final List<Widget> tools;

  @override
  Widget build(BuildContext context) {
    final formats = state.formats;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        ?header,
        camera,
        Padding(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (formats == null)
                _FormsUnavailable(
                  failure: state.formatsFailure,
                  retryAt: state.formatsRetryAt,
                  onRetry: onRetryFormats,
                ),
              if (tools.isNotEmpty) ...[
                // Space only below the formats' spinner or retry.
                if (formats == null) const SizedBox(height: AppSpacing.xl),
                ToolsSection(tools: tools),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Without the formats a scan waits: the tools need no formats, so they
/// stay (final.md §13.7). A spinner while they load; what went wrong and
/// Try again when they failed.
class _FormsUnavailable extends StatelessWidget {
  const _FormsUnavailable({
    required this.failure,
    required this.retryAt,
    required this.onRetry,
  });

  final Failure? failure;
  final DateTime? retryAt;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final formatsFailure = failure;
    if (formatsFailure == null) {
      return const AppSpinner.page(spinnerKey: Key('verify.formatsLoading'));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ErrorBanner(
          message:
              '${l10n.formatsFailed} '
              '${formatsFailure.message(l10n)}',
          requestId: formatsFailure.requestId,
        ),
        const SizedBox(height: AppSpacing.md),
        RetryButton(
          key: const Key('verify.formatsRetry'),
          retryAt: retryAt,
          onPressed: onRetry,
        ),
      ],
    );
  }
}
