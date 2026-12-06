import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

/// TC-AUTH-025, TC-AUTH-084 (docs/test-cases/01-auth.md; production audit
/// P-55): Sign Up with no role to ask for offers **Contact the Office**,
/// by email when the build has the office's email, otherwise by phone
/// (final.md §13.8). A phone without the app for it says where to write or
/// whom to call, every time, and never the other message.
void main() {
  Future<FlowApp> openContactOffice(
    WidgetTester tester, {
    String? officeEmail,
  }) async {
    final app = await startApp(
      tester,
      loggedIn: false,
      officeEmail: officeEmail,
      overrides: {'GET roles/requestable': always(ok(<Object?>[]))},
    );
    await app.tapText('Sign Up');
    expect(find.text('Ask the office for an account.'), findsOneWidget);
    return app;
  }

  testWidgets('TC-AUTH-025 no mail app: where to write, each time', (
    tester,
  ) async {
    final app = await openContactOffice(tester);
    app.launcher.hasMailApp = false;
    const message = 'No email app found. Write to office@example.com.';

    for (var i = 1; i <= 2; i++) {
      await app.tapText('Contact the Office');
      expect(find.text(message), findsOneWidget, reason: 'tap $i');
      expect(app.launcher.emails, hasLength(i));
    }
    expect(app.launcher.calls, isEmpty);
  });

  testWidgets('TC-AUTH-084 no phone app: whom to call; no email message', (
    tester,
  ) async {
    // The build has the office's phone only.
    final app = await openContactOffice(tester, officeEmail: '');
    app.launcher.hasDialler = false;

    await app.tapText('Contact the Office');
    expect(
      find.text('No phone app found. Call +8800000000000.'),
      findsOneWidget,
    );
    expect(find.textContaining('No email app found'), findsNothing);
    expect(app.launcher.calls, ['+8800000000000']);
    expect(app.launcher.emails, isEmpty);
  });
}
