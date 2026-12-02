import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// TC-UI-240 (docs/test-cases/15-ui.md): a text that is one line on a
/// large phone stays one line on a small one, drawn smaller (to 80% at
/// most); past that, or at a large font, it wraps; never cut (final.md
/// §19 N19; production audit step 9).
void main() {
  const style = TextStyle(fontSize: 20, height: 1.2);
  const text = 'Serial or reference number';

  Future<void> pump(
    WidgetTester tester,
    double width, {
    double scale = 1,
    TextAlign? align,
  }) async {
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: OneLineText(text, style: style, textAlign: align),
            ),
          ),
        ),
      ),
    );
  }

  /// The text's one-line width at [scale], as the app draws it.
  Future<double> natural(WidgetTester tester, [double scale = 1]) async {
    await pump(tester, 5000, scale: scale);
    return tester.getRect(find.text(text)).width;
  }

  RenderParagraph paragraph(WidgetTester tester) =>
      tester.renderObject<RenderParagraph>(find.text(text));

  /// The lines the text takes, by its laid-out height.
  int lines(WidgetTester tester, double scale) =>
      (paragraph(tester).size.height / (20 * 1.2 * scale)).round();

  testWidgets('TC-UI-240 normal: a text that fits is drawn as it is', (
    tester,
  ) async {
    final one = await natural(tester);
    await pump(tester, one + 40);
    final drawn = tester.getRect(find.text(text));
    expect(drawn.width, closeTo(one, 1));
    expect(drawn.height, closeTo(24, 1));
    expect(lines(tester, 1), 1);
  });

  testWidgets('TC-UI-240 edge: 10% too wide, it is drawn 10% smaller, on '
      'one line', (tester) async {
    final room = await natural(tester) * 0.9;
    await pump(tester, room);
    final drawn = tester.getRect(find.text(text));
    expect(drawn.width, closeTo(room, 1));
    expect(drawn.height, closeTo(24 * 0.9, 1));
    expect(lines(tester, 1), 1);
    expect(paragraph(tester).didExceedMaxLines, isFalse);
    expect(tester.getSize(find.byType(OneLineText)).height, closeTo(21.6, 1));
  });

  testWidgets('TC-UI-240 edge: centred, it stays centred', (tester) async {
    await pump(
      tester,
      await natural(tester) + 100,
      align: TextAlign.center,
    );
    final drawn = tester.getRect(find.text(text));
    expect(drawn.left, closeTo(50, 1));
  });

  testWidgets('TC-UI-240 worst: past 80%, it wraps at full size, never cut', (
    tester,
  ) async {
    final room = await natural(tester) * 0.6;
    await pump(tester, room);
    expect(lines(tester, 1), greaterThanOrEqualTo(2));
    expect(paragraph(tester).didExceedMaxLines, isFalse);
    expect(
      tester.getRect(find.text(text)).width,
      lessThanOrEqualTo(room + 0.5),
    );
    // At its full size: a line as tall as unscaled.
    expect(tester.getRect(find.text(text)).height, greaterThan(40));
  });

  testWidgets('TC-UI-240 worst: at 1.5x it wraps and is never shrunk', (
    tester,
  ) async {
    await pump(tester, await natural(tester, 1.5) * 0.9, scale: 1.5);
    expect(lines(tester, 1.5), 2);
    expect(paragraph(tester).didExceedMaxLines, isFalse);
  });

  testWidgets('TC-UI-240 worst: a screen reader hears the whole text', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, await natural(tester) * 0.9);
    expect(find.bySemanticsLabel(text), findsOneWidget);
    handle.dispose();
  });
}
