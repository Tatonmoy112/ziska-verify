import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/pagination/cursor_page.dart';
import 'package:ziska_verify/core/pagination/merged_pages.dart';

/// TC-HIST-066 (docs/test-cases/06-history.md): History's Invalid list is
/// three of the backend's lists (`warning`, `not_found`, `unassigned`),
/// each newest first with its own cursor, read as one list newest first
/// (the user's decision of 2026-11-29, final.md §13.4).
void main() {
  /// A source of rows `name@hour`, newest first, [pageSize] a page; the
  /// cursor is the next row's index.
  ({Future<CursorPage<String>> Function(String?) fetch, List<String?> asked})
  source(String name, List<int> hours, {int pageSize = 2}) {
    final asked = <String?>[];
    return (
      fetch: (cursor) async {
        asked.add(cursor);
        final from = int.parse(cursor ?? '0');
        final rows = [
          for (final h in hours.skip(from).take(pageSize)) '$name@$h',
        ];
        final next = from + pageSize < hours.length
            ? '${from + pageSize}'
            : null;
        return CursorPage(items: rows, nextCursor: next);
      },
      asked: asked,
    );
  }

  DateTime at(String row) =>
      DateTime.utc(2026, 11, 1, int.parse(row.split('@')[1]));

  test('three lists read as one, newest first, page by page', () async {
    final a = source('w', [23, 20, 11, 2]);
    final b = source('n', [22, 12, 10]);
    final c = source('u', [21, 1]);
    final merged = MergedPages<String>([
      a.fetch,
      b.fetch,
      c.fetch,
    ], sortedBy: at);

    expect(await merged.next(4), ['w@23', 'n@22', 'u@21', 'w@20']);
    expect(merged.hasMore, isTrue);
    expect(await merged.next(4), ['n@12', 'w@11', 'n@10', 'w@2']);
    expect(await merged.next(4), ['u@1']);
    expect(merged.hasMore, isFalse);
    // Each page of each list asked once, by its own cursor.
    expect(a.asked, [null, '2']);
    expect(b.asked, [null, '2']);
    expect(c.asked, [null]);
  });

  test('an empty list, and the same time in two lists', () async {
    final empty = source('w', []);
    final b = source('n', [5, 3]);
    final c = source('u', [5, 3]);
    final merged = MergedPages<String>([
      empty.fetch,
      b.fetch,
      c.fetch,
    ], sortedBy: at);
    final rows = await merged.next(10);
    // Equal times keep the lists' order; nothing lost or doubled.
    expect(rows, ['n@5', 'u@5', 'n@3', 'u@3']);
    expect(merged.hasMore, isFalse);
    expect(await merged.next(10), isEmpty);
  });

  test('a list that fails mid-page loses and doubles nothing', () async {
    final a = source('w', [9, 8, 7, 6], pageSize: 1);
    var fail = true;
    final b = source('n', [4]);
    final merged = MergedPages<String>([
      (cursor) async {
        // The third page of `w` fails once (a 429, no connection).
        if (cursor == '2' && fail) {
          fail = false;
          throw StateError('no connection');
        }
        return a.fetch(cursor);
      },
      b.fetch,
    ], sortedBy: at);
    await expectLater(merged.next(4), throwsStateError);
    // Asked again (the list's Try again): the same rows, in order.
    expect(await merged.next(4), ['w@9', 'w@8', 'w@7', 'w@6']);
    expect(await merged.next(4), ['n@4']);
    expect(merged.hasMore, isFalse);
  });

  test('pages that keep nothing are read through, at most a cap', () async {
    var asked = 0;
    final merged = MergedPages<String>([
      (cursor) async {
        asked++;
        return CursorPage(items: const [], nextCursor: '${asked + 1}');
      },
    ], sortedBy: at);
    expect(await merged.next(5), isEmpty);
    expect(asked, mergedPagesCap);
    // Not at the end: the list can be asked for more.
    expect(merged.hasMore, isTrue);
  });
}
