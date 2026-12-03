import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/features/verification/presentation/screens/lookup_result_screen.dart';

import 'harness.dart';

/// TC-SEC-045 (docs/test-cases/11-security.md): the password and code
/// screens are hidden from screenshots and the recent apps; every other
/// screen, a result included, is not (production audit P-66, the user's
/// decision of 2026-12-01).
void main() {
  /// The phone's back, as the auth flows press it.
  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  /// Protect and release alternate: never the same call twice in a row.
  void expectAlternating(FlowApp app) {
    for (var i = 1; i < app.privacy.calls.length; i++) {
      expect(
        app.privacy.calls[i],
        isNot(app.privacy.calls[i - 1]),
        reason: app.privacy.calls.join(', '),
      );
    }
  }

  group('TC-SEC-045 normal: the logged-out screens are protected', () {
    testWidgets('Login, Forgot and Reset password, Sign Up; then the Check '
        'tab is not', (tester) async {
      final app = await startApp(tester, loggedIn: false);
      expect(find.text('Login to Track & Trace'), findsOneWidget);
      expect(app.privacy.protected, isTrue, reason: 'Login');

      await app.tapText('Forgot Password?');
      expect(app.privacy.protected, isTrue, reason: 'Forgot password');
      await app.enter(const Key('forgot.email'), 'official@example.com');
      await app.tap(find.byKey(const Key('forgot.submit')));
      expect(find.byKey(const Key('reset.code')), findsOneWidget);
      expect(app.privacy.protected, isTrue, reason: 'Reset password');
      await back(tester);
      await back(tester);

      await app.tapText('Sign Up');
      expect(app.privacy.protected, isTrue, reason: 'Request access');
      await back(tester);

      await logInWithCode(app);
      expect(find.text('Welcome back,'), findsOneWidget);
      expect(app.privacy.protected, isFalse, reason: 'Check tab');
      expectAlternating(app);
    });
  });

  group('TC-SEC-045 edge: only those screens', () {
    testWidgets('Change password is protected; Profile and a result are '
        'not', (tester) async {
      final app = await startApp(tester);
      expect(app.privacy.protected, isFalse, reason: 'Check tab');

      await app.tapText('Profile');
      expect(app.privacy.protected, isFalse, reason: 'Profile');
      await app.tapText('Change Password');
      expect(app.privacy.protected, isTrue, reason: 'Change password');
      await back(tester);
      expect(app.privacy.protected, isFalse, reason: 'back on Profile');

      await app.tapText('Check');
      await app.enter(const Key('verify.input'), '1000999');
      await app.tap(find.byKey(const Key('verify.submit')));
      expect(find.byType(LookupResultScreen), findsOneWidget);
      expect(app.privacy.protected, isFalse, reason: 'a result');
      expectAlternating(app);
    });

    testWidgets('the language dialog on Login keeps it protected', (
      tester,
    ) async {
      final app = await startApp(tester, loggedIn: false);
      await app.tap(find.byKey(const Key('auth.language')));
      expect(find.byKey(const Key('language.en')), findsOneWidget);
      expect(app.privacy.protected, isTrue);
    });
  });

  group('TC-SEC-045 worst: logging out', () {
    testWidgets('a logout lands on Login, protected again', (tester) async {
      final app = await startApp(tester);
      expect(app.privacy.protected, isFalse);

      await app.tapText('Profile');
      await app.tap(find.byKey(const Key('profile.logout')));
      await app.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Log Out'),
        ),
      );

      expect(find.text('Login to Track & Trace'), findsOneWidget);
      expect(app.privacy.protected, isTrue);
      expectAlternating(app);
    });
  });
}
