import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/services/media/photo_service.dart';

import 'harness.dart';

/// TC-REP-082, -083 (docs/test-cases/07-reports.md; spec gap 11): the
/// camera or the photos refused while adding a report photo. The message
/// says so, like the scanner's, with **Open Settings**; no photo is added
/// and the report can still be filed (the user's decision of 2026-12-06).
void main() {
  Future<FlowApp> openReport(WidgetTester tester) async {
    final app = await startApp(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('verify.tool.report')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await app.tap(find.byKey(const Key('verify.tool.report')));
    return app;
  }

  /// The action on the message, tapped while it shows (`app.tap` would
  /// dismiss the message first).
  Finder settingsAction() => find.descendant(
    of: find.byType(SnackBar),
    matching: find.text('Open Settings'),
  );

  for (final (id, problem, choice, text) in [
    (
      '082',
      PhotoProblem.cameraDenied,
      'Take a Photo',
      'Camera access is off. Allow it in Settings to take a photo.',
    ),
    (
      '083',
      PhotoProblem.galleryDenied,
      'Choose from Gallery',
      'Photo access is off. Allow it in Settings to add a photo.',
    ),
  ]) {
    testWidgets('TC-REP-$id ${problem.name}: the message, Open Settings', (
      tester,
    ) async {
      final app = await openReport(tester);
      app.photos.problem = problem;
      await app.tap(find.byKey(const Key('report.addPhoto')));
      await app.tapText(choice);

      expect(find.text(text), findsOneWidget);
      expect(settingsAction(), findsOneWidget);
      await tester.tap(settingsAction());
      await tester.pumpAndSettle();
      expect(app.permission.opened, 1);

      // No photo was added, and the report still files without one.
      app.photos.problem = null;
      await app.enter(const Key('report.note'), 'Torn seal');
      await app.tap(find.byKey(const Key('report.submit')));
      expect(app.backend.sent('POST', 'incidents'), hasLength(1));
      expect(
        app.backend.requests.where((r) => r.path.endsWith('/photos')),
        isEmpty,
      );
    });
  }

  testWidgets('TC-REP-082 a photo that cannot be read has no Open Settings', (
    tester,
  ) async {
    final app = await openReport(tester);
    app.photos.problem = PhotoProblem.unreadable;
    await app.tap(find.byKey(const Key('report.addPhoto')));
    await app.tapText('Choose from Gallery');
    expect(
      find.text('This photo could not be read. Try another.'),
      findsOneWidget,
    );
    expect(settingsAction(), findsNothing);
  });
}
