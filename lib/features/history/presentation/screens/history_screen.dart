import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/features/history/domain/entities/check.dart';
import 'package:ziska_verify/features/history/domain/services/history_search.dart';
import 'package:ziska_verify/features/history/presentation/bloc/history_bloc.dart';
import 'package:ziska_verify/features/history/presentation/widgets/check_tile.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/components/buttons/app_button.dart';
import 'package:ziska_verify/shared/design_system/components/chips/count_chip.dart';
import 'package:ziska_verify/shared/design_system/components/inputs/app_date_range_field.dart';
import 'package:ziska_verify/shared/design_system/components/inputs/app_search_field.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/app_card.dart';
import 'package:ziska_verify/shared/widgets/app_dialog.dart';
import 'package:ziska_verify/shared/widgets/app_paginated_list.dart';
import 'package:ziska_verify/shared/widgets/app_pill.dart';
import 'package:ziska_verify/shared/widgets/label_value_row.dart';
import 'package:ziska_verify/shared/widgets/navy_app_bar.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';
import 'package:ziska_verify/shared/widgets/section_label.dart';
import 'package:ziska_verify/shared/widgets/tab_visibility.dart';

/// The History tab (final.md §13.4). A serial search shows the
/// item's tracking log (§13.4).
///
/// With [sessions], a **Checks | Sessions** switch sits under the title and
/// **Sessions** shows that view (the official's own sessions, Section
/// 13.4). Without it (one session's checks), only the checks list shows,
/// under [title].
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    this.sessions,
    this.title,
    this.top,
    this.onSessionsShown,
    this.showsDistributor = false,
    super.key,
  });

  /// A real backend's build: each row names who held the item
  /// (`AppConfig.showDistributor`; never in the mock build, N25).
  final bool showsDistributor;

  /// Called when the tab comes back with the Sessions view open, so the
  /// list is fresh (final.md §13.4).
  final void Function(BuildContext context)? onSessionsShown;

  final Widget? sessions;

  /// Shown above the checks (one session's summary, SRS FR-SCN-16).
  final Widget? top;

  /// The app bar's title; the History tab's name when `null`.
  final String? title;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

enum _HistoryView { checks, sessions }

class _HistoryScreenState extends State<HistoryScreen> with TabVisibility {
  _HistoryView _view = _HistoryView.checks;

  late final TextEditingController _search = TextEditingController(
    text: context.read<HistoryBloc>().state.query.search,
  );

  /// Back on the tab: the list is asked for again (not on the first show,
  /// which loads it anyway).
  @override
  void onTabShown({required bool firstTime}) {
    if (firstTime) return;
    context.read<HistoryBloc>().add(const HistoryRefreshed());
    if (_view == _HistoryView.sessions) widget.onSessionsShown?.call(context);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openFilters(CheckQuery query) async {
    // A dialog over the page (the user's decision of 2026-12-03, N21).
    final picked = await showAppDialog<CheckQuery>(
      context,
      builder: (_) => _FilterDialog(query: query),
    );
    if (picked != null && mounted) {
      context.read<HistoryBloc>().add(HistoryQueryChanged(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final sessions = widget.sessions;
    final body = sessions != null && _view == _HistoryView.sessions
        ? sessions
        : _ChecksView(
            search: _search,
            onFilters: _openFilters,
            showsDistributor: widget.showsDistributor,
          );
    final top = widget.top;
    return Scaffold(
      backgroundColor: AppColors.surfaceMuted,
      appBar: NavyAppBar(title: widget.title ?? l10n.tabHistory),
      body: sessions == null
          ? top == null
                ? body
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screen,
                          AppSpacing.md,
                          AppSpacing.screen,
                          0,
                        ),
                        child: top,
                      ),
                      Expanded(child: body),
                    ],
                  )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // In the body, not the app bar, so it grows with the font
                // size (TC-NFR-014).
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.sm,
                    AppSpacing.screen,
                    0,
                  ),
                  child: SegmentedButton<_HistoryView>(
                    key: const Key('history.view'),
                    segments: [
                      ButtonSegment(
                        value: _HistoryView.checks,
                        label: Text(
                          l10n.historyChecksView,
                          key: const Key('history.view.checks'),
                        ),
                      ),
                      ButtonSegment(
                        value: _HistoryView.sessions,
                        label: Text(
                          l10n.sessionsTitle,
                          key: const Key('history.view.sessions'),
                        ),
                      ),
                    ],
                    selected: {_view},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => setState(() => _view = s.single),
                  ),
                ),
                Expanded(child: body),
              ],
            ),
    );
  }
}

/// The checks: the search, the filters and the paged list.
class _ChecksView extends StatelessWidget {
  const _ChecksView({
    required this.search,
    required this.onFilters,
    required this.showsDistributor,
  });

  final bool showsDistributor;

  final TextEditingController search;

  /// Opens the filter dialog on the current filters.
  final Future<void> Function(CheckQuery query) onFilters;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<HistoryBloc, HistoryState>(
      builder: (context, state) {
        final bloc = context.read<HistoryBloc>();
        final tracking = _trackedSerial(state.query);
        // A tracking log numbers the checks, newest first.
        final places = Map<CheckRecord, int>.identity();
        if (tracking != null) {
          for (final (i, c) in state.list.items.indexed) {
            places[c] = i + 1;
          }
        }
        return AppPaginatedList<CheckRecord>(
          state: state.list,
          placeholderItem: _placeholder,
          itemBuilder: (context, check) => CheckTile(
            check: check,
            number: places[check],
            showsDistributor: showsDistributor,
          ),
          onNextPage: () => bloc.add(const HistoryNextPageRequested()),
          onRetry: () => bloc.add(const HistoryRetried()),
          onRefresh: () async {
            // A 429 wait: nothing is asked for, so nothing to wait for.
            if (bloc.state.list.isWaiting) return;
            final done = Completer<void>();
            bloc.add(HistoryRefreshed(done: done));
            await done.future;
          },
          // No check at all yet, or none for these filters (§14.2); or a
          // search that is not a serial or a reference number, not sent (F-4).
          emptyTitle: state.searchRefused
              ? l10n.historySearchRefusedTitle
              : l10n.historyEmptyTitle,
          emptyBody: state.searchRefused
              ? l10n.historySearchRefusedBody
              : state.query.hasFilters ||
                    (state.query.search?.trim().isNotEmpty ?? false)
              ? l10n.historyEmptyBody
              : l10n.historyNoChecksYet,
          header: _Header(
            search: search,
            state: state,
            tracking: tracking,
            onSearch: (text) => bloc.add(HistorySearchTyped(text)),
            onResult: (look) => bloc.add(HistoryResultPicked(look)),
            onClearSearch: () {
              search.clear();
              bloc.add(const HistorySearchTyped(''));
            },
            onFilters: () => unawaited(onFilters(state.query)),
            // The chip's result stays: only the sheet's filters go.
            onClearFilters: () => bloc.add(
              HistoryQueryChanged(state.query.withoutSheetFilters),
            ),
          ),
        );
      },
    );
  }
}

/// The serial a digits-only search tracks (§13.4); `null` for no
/// search or a reference number.
String? _trackedSerial(CheckQuery query) =>
    HistorySearch.read(query.search ?? '').serial;

final _placeholder = CheckRecord(
  ref: 'MA-2026-000000',
  at: DateTime.utc(2026),
  way: CheckWay.qr,
  result: CheckResult.valid,
  reasons: const [],
  official: 'Official name',
  serial: '1000000',
  product: 'Product name',
  batch: 'B-0000',
);

class _Header extends StatelessWidget {
  const _Header({
    required this.search,
    required this.state,
    required this.tracking,
    required this.onSearch,
    required this.onResult,
    required this.onClearSearch,
    required this.onFilters,
    required this.onClearFilters,
  });

  final TextEditingController search;
  final HistoryState state;

  /// The serial whose tracking log is shown, if any.
  final String? tracking;
  final ValueChanged<String> onSearch;
  final ValueChanged<CheckLook?> onResult;
  final VoidCallback onClearSearch;
  final VoidCallback onFilters;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final query = state.query;
    final counts = state.chipTotals;
    final filtered = query.sheetFiltered;
    // All, Genuine and Invalid (the user's decision of 2026-11-29): Invalid
    // counts warnings, not found and not in a batch together.
    final chips = [
      (null, l10n.historyAll, counts?.total),
      (CheckLook.genuine, l10n.sessionGenuine, counts?.valid),
      (
        CheckLook.invalid,
        l10n.sessionInvalid,
        counts == null
            ? null
            : counts.warning + counts.notFound + counts.unassigned,
      ),
    ];
    final picked = query.look;
    final first = state.list.items.firstOrNull;
    final tracking = this.tracking;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            // The filters are inside the box, at its end, so its hint has
            // the room for one line on every phone (P-94).
            child: AppSearchField(
              fieldKey: const Key('history.search'),
              controller: search,
              hint: l10n.historySearchHint,
              onChanged: onSearch,
              onClear: onClearSearch,
              action: Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
                // A navy icon on a small white button with a navy border
                // (the user's requests of 2026-12-03); its touch area
                // stays 48 px. Centred, so the field's 48 px slot does not
                // stretch it.
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: IconButton(
                    key: const Key('history.filters'),
                    tooltip: l10n.historyFilters,
                    onPressed: onFilters,
                    iconSize: AppIconSize.lg,
                    style: const ButtonStyle(
                      fixedSize: WidgetStatePropertyAll(Size.square(36)),
                      minimumSize: WidgetStatePropertyAll(Size.square(36)),
                      padding: WidgetStatePropertyAll(EdgeInsets.zero),
                      backgroundColor: WidgetStatePropertyAll(
                        AppColors.background,
                      ),
                      foregroundColor: WidgetStatePropertyAll(
                        AppColors.primary,
                      ),
                      side: WidgetStatePropertyAll(
                        BorderSide(color: AppColors.primary),
                      ),
                    ),
                    icon: Badge(
                      isLabelVisible: filtered,
                      child: const Icon(LucideIcons.slidersHorizontal),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // The result chips: one row on every phone, drawn smaller where
          // they must (to 80%), on two rows past that; never cut at the
          // edge (the user's choice of 2026-12-02, P-95).
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: OneLineGroup(
              key: const Key('history.chips'),
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final (value, label, count) in chips)
                  CountChip(
                    key: Key('history.chip.${value?.name ?? 'all'}'),
                    label: label,
                    count: count,
                    selected: picked == value,
                    onTap: () => onResult(value),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              0,
              AppSpacing.screen,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (filtered)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: onClearFilters,
                      icon: const Icon(LucideIcons.x, size: AppIconSize.sm),
                      label: Text(l10n.historyReset),
                    ),
                  )
                else
                  const SizedBox(height: AppSpacing.sm),
                if (tracking != null) ...[
                  if (first != null && first.serial == tracking) ...[
                    _ItemCard(
                      check: first,
                      count: counts?.total,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  Semantics(
                    header: true,
                    label: l10n.historyTracking(tracking),
                    child: ExcludeSemantics(
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.historyTrackingLog.toUpperCase(),
                              key: const Key('history.trackingLog'),
                              style: AppTypography.sectionTitle,
                            ),
                          ),
                          if (counts != null)
                            Text(
                              l10n
                                  .historyCheckCount(counts.total)
                                  .toUpperCase(),
                              style: AppTypography.fieldLabel,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The item above its tracking log (the Figma "batch details by id"): the
/// fields a check carries, and how many checks it has.
class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.check, required this.count});

  final CheckRecord check;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = this.count;
    return AppCard(
      key: const Key('history.itemCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.historyItemTitle.toUpperCase(),
                  style: AppTypography.sectionTitle,
                ),
              ),
              if (count != null)
                AppPill(
                  label: l10n.historyCheckCount(count),
                  tone: PillTone.primary,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (check.product case final product?)
            LabelValueRow(label: l10n.productLabel, value: product),
          if (check.batch case final batch?)
            LabelValueRow(label: l10n.batchLabel, value: batch, number: true),
          if (check.serial case final serial?)
            LabelValueRow(
              label: l10n.waySerial,
              value: serial,
              number: true,
            ),
        ],
      ),
    );
  }
}

class _FilterDialog extends StatefulWidget {
  const _FilterDialog({required this.query});

  final CheckQuery query;

  @override
  State<_FilterDialog> createState() => _FilterDialogState();
}

class _FilterDialogState extends State<_FilterDialog> {
  late CheckQuery _query = widget.query;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ways = [
      (null, l10n.historyAny),
      (CheckWay.qr, l10n.wayQr),
      (CheckWay.serial, l10n.waySerial),
      (CheckWay.hiddenCode, l10n.wayHiddenCode),
    ];

    return AppDialog(
      title: l10n.historyFilters,
      // The result is picked with the chips on the screen.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(l10n.historyWay),
          const SizedBox(height: AppSpacing.xs),
          // The same chip as the result chips on the screen (one style).
          // One row on every phone (P-95).
          OneLineGroup(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final (value, label) in ways)
                CountChip(
                  key: Key('history.way.${value?.name ?? 'any'}'),
                  label: label,
                  selected: _query.way == value,
                  onTap: () =>
                      setState(() => _query = _query.copyWith(way: value)),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppDateRangeField(
            fieldKey: const Key('history.dates'),
            label: l10n.historyDates,
            placeholder: l10n.historyPickDates,
            range: _query.from != null && _query.to != null
                ? DateTimeRange(start: _query.from!, end: _query.to!)
                : null,
            onChanged: (days) => setState(
              () => _query = _query.copyWith(from: days?.start, to: days?.end),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: l10n.historyApply,
            onPressed: () => Navigator.of(context).pop(_query),
          ),
        ],
      ),
    );
  }
}
