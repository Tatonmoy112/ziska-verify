import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/navigation/route_names.dart';
import 'package:ziska_verify/core/pagination/paginated_state.dart';
import 'package:ziska_verify/core/utils/display_time.dart';
import 'package:ziska_verify/core/utils/reference_display.dart';
import 'package:ziska_verify/features/incidents/domain/entities/report.dart';
import 'package:ziska_verify/features/incidents/presentation/bloc/my_reports_bloc.dart';
import 'package:ziska_verify/features/incidents/presentation/screens/report_incident_screen.dart';
import 'package:ziska_verify/features/incidents/presentation/widgets/photo_slots.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/app_card.dart';
import 'package:ziska_verify/shared/widgets/app_dialog.dart';
import 'package:ziska_verify/shared/widgets/app_paginated_list.dart';
import 'package:ziska_verify/shared/widgets/label_value_row.dart';
import 'package:ziska_verify/shared/widgets/navy_app_bar.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';
import 'package:ziska_verify/shared/widgets/section_label.dart';

/// My reports (final.md §13.5): the official's own reports, newest
/// first, with their photo counts. Photos cannot be downloaded.
class MyReportsScreen extends StatelessWidget {
  const MyReportsScreen({super.key});

  static final _placeholder = Report(
    id: 0,
    at: DateTime.utc(2026),
    note: 'A report note that takes two lines in the list.',
    photos: 2,
    checkRef: 'MA-2026-000000',
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<MyReportsBloc>();
    return Scaffold(
      backgroundColor: AppColors.surfaceMuted,
      appBar: NavyAppBar(title: l10n.myReportsTitle),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('reports.new'),
        onPressed: () async {
          await context.pushNamed(
            RouteNames.reportIncident,
            queryParameters: const {
              ReportIncidentScreen.from:
                  ReportIncidentScreen.fromMyReportsValue,
            },
          );
          // A new report appears at the top.
          bloc.add(const MyReportsStarted(keepItems: true));
        },
        icon: const Icon(LucideIcons.plus),
        label: Text(l10n.newReport),
      ),
      body: BlocBuilder<MyReportsBloc, PaginatedState<Report>>(
        builder: (context, state) => AppPaginatedList<Report>(
          state: state,
          placeholderItem: _placeholder,
          itemBuilder: (context, report) => _ReportTile(report: report),
          onNextPage: () => bloc.add(const MyReportsNextPageRequested()),
          onRetry: () => bloc.add(const MyReportsRetried()),
          onRefresh: () async {
            if (bloc.state.isWaiting) return;
            final done = Completer<void>();
            bloc.add(MyReportsStarted(keepItems: true, done: done));
            await done.future;
          },
          emptyTitle: l10n.myReportsEmpty,
          emptyBody: l10n.myReportsEmptyBody,
          header: const SizedBox(height: AppSpacing.md),
        ),
      ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        0,
        AppSpacing.screen,
        AppCard.gap,
      ),
      // A report opens in full: the list cuts the note at two lines.
      child: AppCard(
        // No key on the skeleton's repeated placeholder (id 0).
        key: report.id == 0 ? null : Key('reports.row.${report.id}'),
        onTap: () => unawaited(_showReport(context, report)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The title, and its date under it: side by side, a long date
            // would not fit a small phone at a large font (N24, step M1).
            OneLineText(
              l10n.myReportsReportTitle(report.id),
              style: AppTypography.bodyStrong,
            ),
            OneLineText(
              DisplayTime.dateTime(report.at, locale),
              style: AppTypography.caption.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              report.note,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.body,
            ),
            // The note above the line; its photos and links under it (N24,
            // step M1).
            const SizedBox(height: AppSpacing.sm),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: AppSpacing.sm),
            _ReportMeta(report: report, runSpacing: AppSpacing.xxs),
          ],
        ),
      ),
    );
  }
}

/// One report in full, in a dialog (the user's decision of 2026-12-03,
/// final.md §19 N24, step M2): its time, the whole note, its photos as
/// slots, and what it links (SRS UC-09). Photos are not downloadable in
/// the app (FR-INC-06).
Future<void> _showReport(BuildContext context, Report report) =>
    showAppDialog<void>(
      context,
      builder: (_) => AppDialog(
        key: const Key('reports.detail'),
        title: AppLocalizations.of(context).myReportsReportTitle(report.id),
        child: _ReportDetail(report: report),
      ),
    );

class _ReportDetail extends StatelessWidget {
  const _ReportDetail({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final checkRef = report.checkRef;
    final retailUser = report.retailUserName;
    const line = Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Divider(height: 1, color: AppColors.border),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          DisplayTime.dateTime(report.at, locale),
          style: AppTypography.caption.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.sm),
        SelectableText(report.note, style: AppTypography.body),
        line,
        SectionLabel(l10n.reportPhotosLabel),
        const SizedBox(height: AppSpacing.xs),
        // The slots, then the count under them: beside 56 px slots it
        // would not fit a 320 dp phone.
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: PhotoSlots(count: report.photos, size: PhotoSlots.large),
        ),
        const SizedBox(height: AppSpacing.xs),
        OneLineText(
          l10n.myReportsPhotos(report.photos),
          style: AppTypography.caption,
        ),
        Text(
          l10n.myReportsPhotosClosed,
          style: AppTypography.caption.copyWith(color: AppColors.textMuted),
        ),
        if (checkRef != null || retailUser != null) ...[
          line,
          // The reference, or "Linked to this report" while it is hidden
          // (N20).
          if (checkRef != null)
            LabelValueRow(
              key: const Key('reports.detail.check'),
              label: l10n.reportCheckLabel,
              value: ReferenceDisplay.shown ? checkRef : l10n.reportCheckLinked,
            ),
          if (retailUser != null)
            LabelValueRow(
              key: const Key('reports.detail.retailUser'),
              label: l10n.reportRetailUserLabel,
              value: retailUser,
            ),
        ],
      ],
    );
  }
}

/// A report's photo slots, check and retail user on its row (production
/// audit P-89).
class _ReportMeta extends StatelessWidget {
  const _ReportMeta({required this.report, required this.runSpacing});

  final Report report;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // One row on every phone, drawn smaller where it must (P-97).
    return OneLineGroup(
      spacing: AppSpacing.md,
      runSpacing: runSpacing,
      children: [
        // Three slots, one filled for each photo, and the count (N24).
        _PhotoMeta(count: report.photos),
        // The reference, or "Check Linked" while it is hidden (N20).
        if (report.checkRef case final ref?)
          _Meta(
            icon: LucideIcons.fileCheck,
            text: ReferenceDisplay.shown ? ref : l10n.myReportsCheckLinked,
          ),
        if (report.retailUserName case final name?)
          _Meta(icon: LucideIcons.store, text: name),
      ],
    );
  }
}

/// A report's photos: [PhotoSlots] and the count's text beside them.
class _PhotoMeta extends StatelessWidget {
  const _PhotoMeta({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      PhotoSlots(count: count),
      const SizedBox(width: AppSpacing.xs),
      Flexible(
        child: OneLineText(
          AppLocalizations.of(context).myReportsPhotos(count),
          style: AppTypography.caption,
        ),
      ),
    ],
  );
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: AppIconSize.xs, color: AppColors.textMuted),
      const SizedBox(width: AppSpacing.xxs),
      // One line, drawn smaller where it must; above 1.3× the font it
      // wraps, never cut (P-111).
      Flexible(
        child: OneLineText(text, style: AppTypography.caption),
      ),
    ],
  );
}
