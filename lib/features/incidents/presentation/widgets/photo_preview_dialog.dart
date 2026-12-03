import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/errors/app_exception.dart';
import 'package:ziska_verify/features/incidents/presentation/bloc/report_incident_bloc.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/components/buttons/app_button.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/extensions/failure_message.dart';
import 'package:ziska_verify/shared/widgets/app_dialog.dart';
import 'package:ziska_verify/shared/widgets/app_spinner.dart';
import 'package:ziska_verify/shared/widgets/button_pair.dart';
import 'package:ziska_verify/shared/widgets/retry_countdown.dart';

/// Why [photo] was not sent. A 409 shows the server's message when it
/// gives one ("The report has 3 photos already.", guide section 6.2); the
/// app's text otherwise.
String photoFailureMessage(AppLocalizations l10n, ReportPhoto photo) {
  final failure = photo.failure!;
  final e = failure.exception;
  if (photo.canRetry) return failure.message(l10n);
  if (e is ConflictException) {
    final text = e.message?.trim();
    return text == null || text.isEmpty ? l10n.reportPhotoConflict : text;
  }
  return l10n.reportPhotoRefused;
}

/// Opens the photo [localId] large, the [position]th on the page (the
/// user's decision of 2026-12-03, final.md §19 N24): the photo whole, to
/// pinch and zoom, its state, and only the actions it has. It follows the
/// photo while open, and closes when the photo is removed.
Future<void> showPhotoPreview(
  BuildContext context, {
  required int localId,
  required int position,
}) {
  final bloc = context.read<ReportIncidentBloc>();
  return showAppDialog<void>(
    context,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: _PhotoPreview(localId: localId, position: position),
    ),
  );
}

class _PhotoPreview extends StatelessWidget {
  const _PhotoPreview({required this.localId, required this.position});

  final int localId;
  final int position;

  ReportPhoto? _photo(ReportIncidentState state) =>
      state.photos.where((p) => p.localId == localId).firstOrNull;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<ReportIncidentBloc, ReportIncidentState>(
      listenWhen: (a, b) => _photo(a) != null && _photo(b) == null,
      listener: (context, _) => Navigator.of(context).pop(),
      builder: (context, state) {
        final photo = _photo(state);
        return AppDialog(
          // "Photo 1": the photo's place on the page.
          title: l10n.reportPhotoSent(position),
          child: photo == null
              ? const SizedBox.shrink()
              : _Body(photo: photo, filed: state.isFiled),
        );
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.photo, required this.filed});

  final ReportPhoto photo;
  final bool filed;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ReportIncidentBloc>();
    final removable =
        photo.status == PhotoStatus.waiting ||
        photo.status == PhotoStatus.failed;
    return RetryCountdown(
      until: photo.retryAt,
      builder: (context, seconds) {
        final l10n = AppLocalizations.of(context);
        final remove = AppButton(
          key: const Key('photo.remove'),
          label: l10n.removeItem,
          variant: AppButtonVariant.danger,
          onPressed: () => bloc.add(PhotoRemoved(photo.localId)),
        );
        final retry = AppButton(
          key: const Key('photo.retry'),
          label: l10n.reportSendAgain,
          // A 429 counts down first (guide section 1).
          onPressed: seconds > 0
              ? null
              : () => bloc.add(PhotoRetried(photo.localId)),
        );
        return Column(
          key: const Key('photo.preview'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Frame(photo: photo),
            const SizedBox(height: AppSpacing.md),
            _StateLine(photo: photo, filed: filed, seconds: seconds),
            if (removable) ...[
              const SizedBox(height: AppSpacing.lg),
              if (photo.canRetry)
                ButtonPair(
                  first: remove,
                  second: retry,
                  secondFirstWhenStacked: true,
                )
              else
                remove,
            ],
          ],
        );
      },
    );
  }
}

/// The photo whole on a dark frame, at most 55% of the screen's height,
/// decoded at the frame's width (never the 2048 px photo, P-87).
class _Frame extends StatelessWidget {
  const _Frame({required this.photo});

  final ReportPhoto photo;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = box.maxWidth;
      final height = math.min(
        width * 4 / 3,
        MediaQuery.sizeOf(context).height * 0.55,
      );
      return ClipRRect(
        borderRadius: AppRadius.input,
        child: ColoredBox(
          color: AppColors.primaryDark,
          child: SizedBox(
            key: const Key('photo.preview.frame'),
            width: width,
            height: height,
            child: InteractiveViewer(
              maxScale: 4,
              child: Image.memory(
                photo.bytes,
                fit: BoxFit.contain,
                cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                    .round(),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// What happened to the photo: an icon and a sentence in its colour.
class _StateLine extends StatelessWidget {
  const _StateLine({
    required this.photo,
    required this.filed,
    required this.seconds,
  });

  final ReportPhoto photo;
  final bool filed;

  /// Seconds left after a 429.
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (Widget icon, String text, Color color) = switch (photo.status) {
      PhotoStatus.waiting => (
        const Icon(LucideIcons.clock),
        filed ? l10n.reportPhotoQueued : l10n.reportPhotoWaiting,
        AppColors.textMuted,
      ),
      PhotoStatus.sending => (
        const AppSpinner(size: AppSpinnerSize.small),
        l10n.reportPhotoSending,
        AppColors.textMuted,
      ),
      PhotoStatus.sent => (
        const Icon(LucideIcons.circleCheck),
        l10n.reportPhotoSentLine(photo.number ?? 0),
        AppColors.success,
      ),
      PhotoStatus.failed => (
        const Icon(LucideIcons.circleX),
        seconds > 0
            ? l10n.errorRateLimited(seconds)
            : photoFailureMessage(l10n, photo),
        AppColors.danger,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTheme.merge(
            data: IconThemeData(color: color, size: AppIconSize.md),
            child: SizedBox.square(
              dimension: AppIconSize.md,
              child: Center(child: icon),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              text,
              style: AppTypography.body.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
