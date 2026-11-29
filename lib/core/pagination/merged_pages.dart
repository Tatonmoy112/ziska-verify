import 'package:ziska_verify/core/pagination/cursor_page.dart';

/// A safety cap on pages read in one [MergedPages.next] that give no row.
const mergedPagesCap = 50;

/// Several lists, each newest first with its own cursor, read as one list
/// newest first (History's Invalid: the backend's `warning`, `not_found`
/// and `unassigned`, as its filter takes one result a request; the user's
/// decision of 2026-11-29, final.md §13.4).
///
/// Each list's page is read once, by its own cursor; the rows not given
/// yet wait here until a newer row of every other list is known. A list
/// that fails leaves nothing taken: asked again, the same rows come, in
/// order, none lost or doubled. Equal times keep the lists' order.
class MergedPages<T> {
  MergedPages(
    List<Future<CursorPage<T>> Function(String? cursor)> sources, {
    required DateTime Function(T row) sortedBy,
  }) : _sources = [for (final s in sources) _Source(s)],
       _sortedBy = sortedBy;

  final List<_Source<T>> _sources;
  final DateTime Function(T row) _sortedBy;

  /// Whether a row can still come.
  bool get hasMore => _sources.any((s) => s.rows.isNotEmpty || !s.done);

  /// The next [limit] rows, newest first.
  Future<List<T>> next(int limit) async {
    final taken = <(_Source<T>, T)>[];
    var reads = 0;
    try {
      while (taken.length < limit) {
        // Every list that can still give a row must have one in hand, so
        // the newest is known.
        var waiting = false;
        for (final source in _sources) {
          if (source.rows.isEmpty && !source.done) {
            if (reads == mergedPagesCap) {
              waiting = true;
              break;
            }
            reads++;
            await source.read();
            if (source.rows.isEmpty && !source.done) waiting = true;
          }
        }
        if (waiting) {
          if (reads == mergedPagesCap) break;
          continue;
        }
        _Source<T>? newest;
        for (final source in _sources) {
          if (source.rows.isEmpty) continue;
          if (newest == null ||
              _sortedBy(
                source.rows.first,
              ).isAfter(_sortedBy(newest.rows.first))) {
            newest = source;
          }
        }
        if (newest == null) break;
        taken.add((newest, newest.rows.removeAt(0)));
      }
    } on Object {
      // Nothing taken is lost: back in front of its list, in order.
      for (final (source, row) in taken.reversed) {
        source.rows.insert(0, row);
      }
      rethrow;
    }
    return [for (final (_, row) in taken) row];
  }
}

class _Source<T> {
  _Source(this._fetch);

  final Future<CursorPage<T>> Function(String? cursor) _fetch;
  final List<T> rows = [];
  String? _cursor;
  bool done = false;

  /// The next page of this list; on a failure nothing changes.
  Future<void> read() async {
    final page = await _fetch(_cursor);
    rows.addAll(page.items);
    _cursor = page.nextCursor;
    done = page.nextCursor == null;
  }
}
