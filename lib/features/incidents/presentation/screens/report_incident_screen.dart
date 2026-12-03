import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/errors/app_exception.dart';
import 'package:ziska_verify/core/navigation/route_names.dart';
import 'package:ziska_verify/core/services/media/photo_service.dart';
import 'package:ziska_verify/core/utils/reference_display.dart';
import 'package:ziska_verify/features/incidents/domain/entities/report.dart';
import 'package:ziska_verify/features/incidents/presentation/bloc/report_incident_bloc.dart';
import 'package:ziska_verify/features/incidents/presentation/widgets/photo_preview_dialog.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/components/buttons/app_button.dart';
import 'package:ziska_verify/shared/design_system/components/inputs/app_password_field.dart';
import 'package:ziska_verify/shared/design_system/components/inputs/app_text_field.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_opacity.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/extensions/failure_message.dart';
import 'package:ziska_verify/shared/widgets/app_dialog.dart';
import 'package:ziska_verify/shared/widgets/app_message.dart';
import 'package:ziska_verify/shared/widgets/app_spinner.dart';
import 'package:ziska_verify/shared/widgets/confirm_dialog.dart';
import 'package:ziska_verify/shared/widgets/failure_banner.dart';
import 'package:ziska_verify/shared/widgets/info_panel.dart';
import 'package:ziska_verify/shared/widgets/navy_app_bar.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';
import 'package:ziska_verify/shared/widgets/retry_countdown.dart';
import 'package:ziska_verify/shared/widgets/section_label.dart';

/// Report incident (final.md §13.5).
class ReportIncidentScreen extends StatefulWidget {
  const ReportIncidentScreen({
    required this.pickRetailUser,
    this.pickCheck,
    this.fromMyReports = false,
    super.key,
  });

  /// Opened from My Reports' New Report: Check My Reports goes back to that
  /// list, never a second one on top (production audit P-88).
  final bool fromMyReports;

  /// The query that says so: `?from=reports`.
  static const from = 'from';
  static const fromMyReportsValue = 'reports';

  /// Picks one of the official's own checks; `null` without `history:own`
  /// (the picker reads the history).
  final Future<String?> Function(BuildContext context)? pickCheck;

  /// Opens the retail user picker; wired by the router (§4).
  final Future<({String id, String name})?> Function(BuildContext context)
  pickRetailUser;

  @override
  State<ReportIncidentScreen> createState() => _ReportIncidentScreenState();
}

class _ReportIncidentScreenState extends State<ReportIncidentScreen> {
  final _note = TextEditingController();

  /// The note's characters as the server counts them (guide section 6.1).
  int get _noteLength =>
      CodePointLimit.counted(_note.text, outerSpaceFree: true);

  /// The last [ReportIncidentState.samePhotoCount] already shown.
  int _shownSame = 0;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _addPhoto() async {
    final l10n = AppLocalizations.of(context);
    // A dialog with two tiles (N24, step R2); X, back or a tap outside
    // picks nothing.
    final source = await showAppDialog<PhotoSource>(
      context,
      builder: (context) => AppDialog(
        title: l10n.reportAddPhoto,
        child: _PhotoSources(hint: l10n.reportPhotosHint),
      ),
    );
    if (source != null && mounted) {
      context.read<ReportIncidentBloc>().add(PhotoPickRequested(source));
    }
  }

  /// A photo still to be sent: waiting, sending, or failed and sendable
  /// again (guide 6.2: keep a failed photo and send it again).
  static bool _photosPending(ReportIncidentState state) => state.photos.any(
    (p) =>
        p.status == PhotoStatus.waiting ||
        p.status == PhotoStatus.sending ||
        (p.status == PhotoStatus.failed && p.canRetry),
  );

  /// Something entered on a report not filed yet: a note, photos, a check,
  /// or a retail user. Back would drop it, so it asks first (finding F-5).
  bool _unfiled(ReportIncidentState state) =>
      !state.isFiled &&
      (_note.text.trim().isNotEmpty ||
          state.photos.isNotEmpty ||
          state.checkRef != null ||
          state.retailUser != null);

  /// Asks whether to leave; `true` to leave.
  Future<bool> _askLeave(String title, String body) async {
    final l10n = AppLocalizations.of(context);
    // Leaving drops what was written: a destructive action, in red.
    return showConfirmDialog(
      context,
      title: title,
      body: body,
      cancel: l10n.reportStay,
      confirm: l10n.reportLeave,
      destructive: true,
      confirmKey: const Key('report.leave'),
    );
  }

  /// Done, and Back: a report not filed yet with something entered, or a
  /// photo still sending or sendable again, is lost by leaving, so ask
  /// first.
  Future<void> _done(ReportIncidentState state) async {
    final l10n = AppLocalizations.of(context);
    if (_unfiled(state)) {
      final leave = await _askLeave(
        l10n.reportDiscardTitle,
        l10n.reportDiscardBody,
      );
      if (!leave || !mounted) return;
    } else if (_photosPending(state)) {
      final leave = await _askLeave(
        l10n.reportLeaveTitle,
        l10n.reportLeaveBody,
      );
      if (!leave || !mounted) return;
    }
    if (mounted) context.pop();
  }

  Future<void> _chooseCheck() async {
    final ref = await widget.pickCheck!(context);
    if (ref != null && mounted) {
      context.read<ReportIncidentBloc>().add(CheckRefChosen(ref));
    }
  }

  Future<void> _chooseRetailUser() async {
    final user = await widget.pickRetailUser(context);
    if (user != null && mounted) {
      context.read<ReportIncidentBloc>().add(RetailUserChosen(user));
    }
  }

  static ReportPhoto? _lastPhotoFailure(ReportIncidentState state) => state
      .photos
      .where(
        (p) =>
            p.status == PhotoStatus.failed &&
            p.failure != null &&
            p.failure!.exception is! RateLimitedException,
      )
      .lastOrNull;

  String _filingError(AppLocalizations l10n, ReportIncidentState state) =>
      switch (state.failure!.exception) {
        NotFoundException() => switch (state.missing) {
          MissingLink.check => l10n.reportCheckGone,
          MissingLink.retailUser => l10n.reportRetailUserGone,
          MissingLink.route || null => l10n.errorNotAvailable,
        },
        NetworkException(:final wasNotSent) =>
          wasNotSent ? l10n.errorNetwork : l10n.reportUnconfirmed,
        _ when state.filing == FilingStatus.unconfirmed =>
          l10n.reportUnreadable,
        _ => state.failure!.message(l10n),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<ReportIncidentBloc, ReportIncidentState>(
      listenWhen: (a, b) =>
          a.photoProblemCount != b.photoProblemCount ||
          a.samePhotoCount != b.samePhotoCount,
      listener: (context, state) {
        final previous = _shownSame;
        _shownSame = state.samePhotoCount;
        showAppMessage(
          context,
          state.samePhotoCount != previous
              ? l10n.reportPhotoSame
              : state.photoProblem == PhotoProblem.tooLarge
              ? l10n.reportPhotoTooLarge
              : l10n.reportPhotoUnreadable,
        );
      },
      builder: (context, state) {
        final bloc = context.read<ReportIncidentBloc>();
        final editable = state.canEdit;
        final filing = state.filing == FilingStatus.filing;
        // Back (the app bar's and the phone's) asks what Done asks; while
        // the report is filing it waits, so a filed report always goes on
        // to its photos (UI audit 2026-11-22, 8.1). A report not filed yet
        // with something entered asks before dropping it (F-5).
        return PopScope(
          canPop: !filing && !_photosPending(state) && !_unfiled(state),
          onPopInvokedWithResult: (didPop, _) {
            if (didPop || filing) return;
            unawaited(_done(state));
          },
          child: Scaffold(
            backgroundColor: AppColors.surfaceMuted,
            appBar: NavyAppBar(title: l10n.reportTitle),
            body: ListView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                if (state.isFiled)
                  _Filed(id: state.reportId!)
                else
                  _Note(text: l10n.reportWhenNotNeeded),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  fieldKey: const Key('report.note'),
                  label: l10n.reportNoteLabel,
                  hint: l10n.reportNoteHint,
                  controller: _note,
                  enabled: editable,
                  minLines: 4,
                  maxLines: 8,
                  // The server counts characters as code points (guide
                  // sections 3.6, 6.1), so an emoji of two counts as two,
                  // after removing the spaces around the note.
                  inputFormatters: const [
                    CodePointLimit(
                      ReportRules.noteMaxLength,
                      outerSpaceFree: true,
                    ),
                  ],
                  counter: '$_noteLength/${ReportRules.noteMaxLength}',
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() {}),
                ),
                if (state.checkRef != null)
                  _LinkRow(
                    icon: LucideIcons.fileCheck,
                    label: l10n.reportCheckLabel,
                    // "Linked to this report" while the reference is
                    // hidden (N20).
                    value: ReferenceDisplay.shown
                        ? state.checkRef!
                        : l10n.reportCheckLinked,
                    onClear: editable
                        ? () => bloc.add(const CheckRefCleared())
                        : null,
                  )
                else if (editable && widget.pickCheck != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('report.check'),
                      onPressed: () => unawaited(_chooseCheck()),
                      icon: const Icon(
                        LucideIcons.fileCheck,
                        size: AppIconSize.md,
                      ),
                      label: _OptionalLink(l10n.reportChooseCheck),
                    ),
                  ),
                if (state.retailUser != null)
                  _LinkRow(
                    icon: LucideIcons.store,
                    label: l10n.reportRetailUserLabel,
                    value: state.retailUser!.name,
                    onClear: editable
                        ? () => bloc.add(const RetailUserChosen(null))
                        : null,
                  )
                else if (editable)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('report.retailUser'),
                      onPressed: () => unawaited(_chooseRetailUser()),
                      icon: const Icon(LucideIcons.store, size: AppIconSize.md),
                      label: _OptionalLink(l10n.reportChooseRetailUser),
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                SectionLabel(l10n.reportPhotosLabel),
                Text(l10n.reportPhotosHint, style: AppTypography.caption),
                const SizedBox(height: AppSpacing.sm),
                // Three tiles in one row on every phone: a tile is 104 px,
                // or smaller where three would not fit (P-112). Not drawn
                // smaller as a whole, so a photo's remove button keeps its
                // size.
                LayoutBuilder(
                  builder: (context, box) {
                    final side = math.min(
                      _PhotoTile.side,
                      (box.maxWidth - 2 * AppSpacing.sm) / 3,
                    );
                    return Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final (i, photo) in state.photos.indexed)
                          _PhotoTile(
                            key: Key('report.photo.$i'),
                            photo: photo,
                            tileSide: side,
                            onOpen: () => unawaited(
                              showPhotoPreview(
                                context,
                                localId: photo.localId,
                                position: i + 1,
                              ),
                            ),
                            onRetry: () =>
                                bloc.add(PhotoRetried(photo.localId)),
                            onRemove: () =>
                                bloc.add(PhotoRemoved(photo.localId)),
                          ),
                        if (state.canAddPhoto &&
                            state.filing != FilingStatus.filing)
                          _AddPhotoTile(
                            label: l10n.reportAddPhoto,
                            side: side,
                            onTap: () => unawaited(_addPhoto()),
                          ),
                      ],
                    );
                  },
                ),
                // The last refused or failed photo, with its reference (guide
                // section 1); a 429 counts down on its own tile.
                if (_lastPhotoFailure(state) case final failed?) ...[
                  const SizedBox(height: AppSpacing.sm),
                  FailureBanner(
                    key: const Key('report.photoFailure'),
                    failure: failed.failure!,
                    message: photoFailureMessage(l10n, failed),
                  ),
                ],
                // The hour is over: a photo still waiting or failed is not
                // sent.
                if (state.photoHourOver &&
                    state.photos.any(
                      (p) => p.canRetry || p.status == PhotoStatus.waiting,
                    )) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.reportPhotoWindowOver,
                    style: AppTypography.caption,
                  ),
                ],
                if (state.filing == FilingStatus.failed ||
                    state.filing == FilingStatus.unconfirmed) ...[
                  const SizedBox(height: AppSpacing.md),
                  FailureBanner(
                    failure: state.failure!,
                    retryAt: state.retryAt,
                    message: _filingError(l10n, state),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                if (state.isFiled)
                  AppButton(
                    key: const Key('report.done'),
                    label: l10n.reportDone,
                    onPressed: () => unawaited(_done(state)),
                  )
                else if (state.filing == FilingStatus.unconfirmed)
                  // The report may be filed: look, never file again here.
                  AppButton(
                    key: const Key('report.checkMyReports'),
                    label: l10n.reportCheckMyReports,
                    onPressed: () => widget.fromMyReports
                        ? context.pop()
                        : context.pushReplacementNamed(RouteNames.myReports),
                  )
                else
                  AppButton(
                    key: const Key('report.submit'),
                    label: l10n.reportFile,
                    loading: state.filing == FilingStatus.filing,
                    onPressed: _note.text.trim().isEmpty
                        ? null
                        : () => bloc.add(ReportSubmitted(_note.text)),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => InfoPanel(
    child: Text(text, style: AppTypography.body),
  );
}

class _Filed extends StatelessWidget {
  const _Filed({required this.id});

  final int id;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return InfoPanel(
      tone: PanelTone.success,
      child: Text(l10n.reportFiled(id), style: AppTypography.bodyStrong),
    );
  }
}

/// A link to something a report may carry: its text on one line, and
/// "(optional)" on a small grey line under it, so the link keeps its one
/// line on a small phone (the user's choice of 2026-12-03, P-108).
class _OptionalLink extends StatelessWidget {
  const _OptionalLink(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      OneLineText(text),
      Text(
        AppLocalizations.of(context).optionalNote,
        style: AppTypography.caption.copyWith(color: AppColors.textMuted),
      ),
    ],
  );
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onClear,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon, color: AppColors.primary),
    title: Text(label, style: AppTypography.caption),
    subtitle: Text(value, style: AppTypography.bodyStrong),
    trailing: onClear == null
        ? null
        : IconButton(
            tooltip: AppLocalizations.of(context).removeItem,
            icon: const Icon(LucideIcons.x),
            onPressed: onClear,
          ),
  );
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.photo,
    required this.tileSide,
    required this.onOpen,
    required this.onRetry,
    required this.onRemove,
    super.key,
  });

  /// A photo tile's side, and the add-photo tile's, at most.
  static const double side = 104;

  /// This tile's side: [side], or less on a narrow phone.
  final double tileSide;

  final ReportPhoto photo;

  /// Opens the photo large (N24).
  final VoidCallback onOpen;
  final VoidCallback onRetry;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (Widget? overlay, String? hint) = switch (photo.status) {
      PhotoStatus.waiting => (null, null),
      PhotoStatus.sending => (
        const AppSpinner(color: AppColors.onPrimary),
        null,
      ),
      PhotoStatus.sent => (
        const Icon(LucideIcons.circleCheck, color: AppColors.onPrimary),
        l10n.reportPhotoSent(photo.number ?? 0),
      ),
      PhotoStatus.failed => (
        // Send Again in one tap; the rest of the tile opens the photo.
        photo.canRetry
            ? IconButton(
                tooltip: l10n.reportSendAgain,
                onPressed: onRetry,
                icon: const Icon(
                  LucideIcons.refreshCw,
                  color: AppColors.onPrimary,
                ),
              )
            : const Icon(LucideIcons.circleX, color: AppColors.onPrimary),
        photo.canRetry
            ? l10n.reportPhotoFailedRetry
            // 409: three photos already, or the hour is over (guide 6.2).
            : photo.failure?.exception is ConflictException
            ? l10n.reportPhotoConflict
            : l10n.reportPhotoRefused,
      ),
    };
    final removable =
        photo.status == PhotoStatus.waiting ||
        (photo.status == PhotoStatus.failed && !photo.canRetry);
    return SizedBox(
      width: tileSide,
      child: Column(
        children: [
          Stack(
            children: [
              GestureDetector(
                onTap: onOpen,
                child: ClipRRect(
                  borderRadius: AppRadius.input,
                  child: SizedBox.square(
                    dimension: tileSide,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(
                          photo.bytes,
                          fit: BoxFit.cover,
                          // Decoded at twice the tile's width: enough to
                          // fill the square for a photo up to 2:1, never the
                          // 2048 px photo in full, 12 MB a tile (production
                          // audit P-87).
                          cacheWidth:
                              (2 *
                                      tileSide *
                                      MediaQuery.devicePixelRatioOf(context))
                                  .round(),
                        ),
                        if (overlay != null)
                          ColoredBox(
                            color: AppColors.scrim.withValues(
                              alpha: AppOpacity.disabled,
                            ),
                            child: Center(child: overlay),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (removable)
                Positioned(
                  top: 2,
                  right: 2,
                  child: IconButton.filledTonal(
                    tooltip: AppLocalizations.of(context).removeItem,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(LucideIcons.x, size: AppIconSize.sm),
                    onPressed: onRemove,
                  ),
                ),
            ],
          ),
          if (hint != null)
            // A 429 counts down before the photo can be sent again.
            RetryCountdown(
              until: photo.retryAt,
              builder: (context, seconds) => Text(
                seconds > 0 ? l10n.errorRateLimited(seconds) : hint,
                style: AppTypography.caption,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }
}

class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile({
    required this.label,
    required this.side,
    required this.onTap,
  });

  /// The tile's side, as the photos'.
  final double side;

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    key: const Key('report.addPhoto'),
    onTap: onTap,
    borderRadius: AppRadius.input,
    child: Container(
      width: side,
      height: side,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.input,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(LucideIcons.imagePlus, color: AppColors.primary),
          const SizedBox(height: AppSpacing.xxs),
          OneLineText(label, style: AppTypography.caption),
        ],
      ),
    ),
  );
}

/// Add Photo's two choices, Take a Photo and Choose from Gallery: two
/// full-width rows, one above the other, so each label keeps its line on
/// every phone (N19). Each pops the dialog with its source.
class _PhotoSources extends StatelessWidget {
  const _PhotoSources({required this.hint});

  final String hint;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SourceTile(
          key: const Key('photo.source.camera'),
          source: PhotoSource.camera,
          icon: LucideIcons.camera,
          label: l10n.reportCamera,
        ),
        const SizedBox(height: AppSpacing.sm),
        _SourceTile(
          key: const Key('photo.source.gallery'),
          source: PhotoSource.gallery,
          icon: LucideIcons.image,
          label: l10n.reportGallery,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          hint,
          style: AppTypography.caption.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.source,
    required this.icon,
    required this.label,
    super.key,
  });

  final PhotoSource source;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: AppRadius.input,
      side: BorderSide(color: AppColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => Navigator.of(context).pop(source),
      child: ConstrainedBox(
        // The app's one input height (N12).
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Icon(icon, size: AppIconSize.lg, color: AppColors.primary),
              const SizedBox(width: AppSpacing.sm),
              // One line, drawn smaller where it must; above 1.3× the font
              // it wraps, never cut (N19).
              Expanded(
                child: OneLineText(label, style: AppTypography.bodyStrong),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
