import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// TC-UI-242 (docs/test-cases/15-ui.md): a group of chips that is one row
/// on a large phone is one row on a small one, drawn smaller (to 80% at
/// most); past that, or at a large font, it wraps; nothing cut (final.md
/// §19 N19; production audit P-95 … P-97).
void main() {
  /// Three chips of 100 px with 8 px between: 316 px on one row.
  List<Widget> chips(List<String> tapped) => [
    for (final name in ['a', 'b', 'c'])
      GestureDetector(
        key: Key('chip.$name'),
        behavior: HitTestBehavior.opaque,
        onTap: () => tapped.add(name),
        child: const SizedBox(width: 100, height: 48),
      ),
  ];
  const row = 316.0;

  Future<List<String>> pump(
    WidgetTester tester,
    double width, {
    double scale = 1,
  }) async {
    final tapped = <String>[];
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: OneLineGroup(spacing: 8, children: chips(tapped)),
            ),
          ),
        ),
      ),
    );
    return tapped;
  }

  /// The group's rows, by the chips' tops.
  int rows(WidgetTester tester) => {
    for (final name in ['a', 'b', 'c'])
      tester.getTopLeft(find.byKey(Key('chip.$name'))).dy.round(),
  }.length;

  testWidgets('TC-UI-242 normal: chips that fit are one row, full size', (
    tester,
  ) async {
    await pump(tester, row + 20);
    expect(rows(tester), 1);
    expect(tester.getSize(find.byKey(const Key('chip.c'))).width, 100);
  });

  testWidgets('TC-UI-242 edge: 10% too wide, one row 10% smaller, and a '
      'tap reaches the last chip', (tester) async {
    final tapped = await pump(tester, row * 0.9);
    expect(rows(tester), 1);
    expect(
      tester.getRect(find.byKey(const Key('chip.c'))).width,
      closeTo(90, 1),
    );
    expect(
      tester.getRect(find.byKey(const Key('chip.c'))).right,
      closeTo(row * 0.9, 1),
    );
    await tester.tap(find.byKey(const Key('chip.c')));
    expect(tapped, ['c']);
  });

  testWidgets('TC-UI-242 worst: past 80%, two rows at full size', (
    tester,
  ) async {
    await pump(tester, row * 0.7);
    expect(rows(tester), 2);
    expect(tester.getRect(find.byKey(const Key('chip.c'))).width, 100);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TC-UI-242 worst: at 1.5x it wraps, never shrunk', (
    tester,
  ) async {
    await pump(tester, row * 0.9, scale: 1.5);
    expect(rows(tester), 2);
    expect(tester.getRect(find.byKey(const Key('chip.c'))).width, 100);
  });
}
