import 'package:ziska_verify/core/errors/result.dart';
import 'package:ziska_verify/core/pagination/cursor_page.dart';
import 'package:ziska_verify/core/pagination/local_day_pages.dart';
import 'package:ziska_verify/core/pagination/merged_pages.dart';
import 'package:ziska_verify/core/pagination/page_request.dart';
import 'package:ziska_verify/features/history/data/mappers/check_mappers.dart';
import 'package:ziska_verify/features/history/data/services/history_api_service.dart';
import 'package:ziska_verify/features/history/domain/entities/check.dart';
import 'package:ziska_verify/features/history/domain/repositories/history_repository.dart';

class HistoryRepositoryImpl implements HistoryRepository {
  HistoryRepositoryImpl(this._api);

  final HistoryApiService _api;

  /// The Invalid list being read, by the handle its pages carry as their
  /// cursor: the three lists' rows wait here between pages.
  final _merged = <String, MergedPages<CheckRecord>>{};
  var _handles = 0;

  /// History's Invalid (the user's decision of 2026-11-29, final.md
  /// §13.4): the backend's filter takes one result, so `warning`,
  /// `not_found` and `unassigned` are read each by its own cursor and
  /// merged newest first. A first page starts a new reading; a handle
  /// that is gone (an old list) ends the list. No totals: History counts
  /// its chips without the result.
  static const List<CheckResult> _invalid = [
    CheckResult.warning,
    CheckResult.notFound,
    CheckResult.unassigned,
  ];

  @override
  Future<Result<CheckPage>> getChecks(CheckQuery query, PageRequest page) =>
      guard(() async {
        if (!query.invalid) return _one(query, page);
        final cursor = page.cursor;
        final MergedPages<CheckRecord>? merged;
        final String handle;
        if (cursor == null) {
          handle = 'invalid-${++_handles}';
          _merged
            ..clear()
            ..[handle] = MergedPages([
              for (final result in _invalid)
                (cursor) async => (await _one(
                  query.copyWith(result: result, invalid: false),
                  PageRequest(limit: page.limit, cursor: cursor),
                )).page,
            ], sortedBy: (c) => c.at);
          merged = _merged[handle];
        } else {
          handle = cursor;
          merged = _merged[cursor];
        }
        if (merged == null) {
          return const CheckPage(page: CursorPage(items: []));
        }
        final rows = await merged.next(page.limit);
        return CheckPage(
          page: CursorPage(
            items: rows,
            nextCursor: merged.hasMore ? handle : null,
          ),
        );
      });

  /// One result's page, or every result's.
  Future<CheckPage> _one(CheckQuery query, PageRequest page) async {
    if (query.from == null && query.to == null) {
      return (await _api.getChecks(query, page)).toEntity();
    }
    // The phone's days on the backend's UTC days (guide §5). The totals
    // count the UTC days asked, so none are given.
    final kept = await readLocalDayPages<CheckRecord>(
      from: query.from,
      to: query.to,
      page: page,
      fetch: (from, to, page) async => (await _api.getChecks(
        query.copyWith(from: from, to: to),
        page,
      )).toEntity().page,
      keptBy: (c) => c.at,
      sortedBy: (c) => c.at,
    );
    return CheckPage(page: kept);
  }
}
