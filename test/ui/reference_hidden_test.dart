import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/utils/reference_display.dart';

import '../responsive/sweep_support.dart';

/// TC-UI-246 (docs/test-cases/15-ui.md): the check's reference number
/// (`MA-2026-…`) is shown on no screen while `ReferenceDisplay.shown` is
/// off (the user's decision of 2026-12-03, final.md §19 N20). It is still
/// kept and sent: the support email carries it, and a report filed from a
/// result still links the check. Each expectation follows the switch, so
/// turning it back on keeps this test true.
void main() {
  final reference = RegExp(r'MA-\d{4}-\d+');

  /// Every text on the page, on screen or scrolled away, that holds a
  /// reference number.
  Finder references() => find.byWidgetPredicate(
    (w) => switch (w) {
      Text(:final data?) => reference.hasMatch(data),
      Text(:final textSpan?) => reference.hasMatch(textSpan.toPlainText()),
      SelectableText(:final data?) => reference.hasMatch(data),
      RichText(:final text) => reference.hasMatch(text.toPlainText()),
      _ => false,
    },
    skipOffstage: false,
  );

  const pages = {
    'result-genuine',
    'result-genuine-checked',
    'result-invalid',
    'result-not-found-serial',
    'result-not-found-qr',
    'result-bottom',
    'scanner',
    'scanner-summary',
    'stack-results',
    'check-picker',
    'my-reports',
    'my-reports-detail',
    'history',
    'history-tracking',
    'session-checks',
  };

  for (final scene in scenes.where((s) => pages.contains(s.name))) {
    testWidgets('TC-UI-246 ${scene.name}: no reference number on screen', (
      tester,
    ) async {
      await scene.open(SceneCtx(tester, 'en'));
      if (ReferenceDisplay.shown) {
        // Shown again: nothing to prove here beyond the page opening.
        expect(tester.takeException(), isNull);
      } else {
        expect(references(), findsNothing, reason: scene.name);
        expect(find.text('Reference Number'), findsNothing);
        expect(find.text('REFERENCE NUMBER'), findsNothing);
        expect(find.byTooltip('Copy Reference Number'), findsNothing);
      }
      await closeScene(tester, scene.name);
    });
  }

  testWidgets('TC-UI-246 a result keeps its time, city and hidden code; '
      'support still gets the reference', (tester) async {
    final c = SceneCtx(tester, 'en');
    await scenes.firstWhere((s) => s.name == 'result-genuine').open(c);
    expect(find.byKey(const Key('result.checkedAt')), findsOneWidget);
    expect(find.byKey(const Key('result.checkedPlace')), findsOneWidget);
    expect(find.textContaining('Hidden Code'), findsWidgets);

    await scenes.firstWhere((s) => s.name == 'result-invalid').open(c);
    final contact = find.byKey(const Key('result.contactSupport'));
    await tester.scrollUntilVisible(
      contact,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await c.app.tap(contact);
    final mail = c.app.launcher.emails.single;
    expect(mail.subject, matches(reference));
    expect(mail.body, matches(reference));
  });

  testWidgets('TC-UI-246 a report from a result says its check is linked', (
    tester,
  ) async {
    final c = SceneCtx(tester, 'en');
    await scenes.firstWhere((s) => s.name == 'result-invalid').open(c);
    final report = find.byKey(const Key('result.report'));
    await tester.scrollUntilVisible(
      report,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await c.app.tap(report);
    expect(find.byKey(const Key('report.note')), findsOneWidget);
    expect(
      find.text('Linked to this report'),
      ReferenceDisplay.shown ? findsNothing : findsOneWidget,
    );
    expect(references(), ReferenceDisplay.shown ? findsWidgets : findsNothing);
  });
}
