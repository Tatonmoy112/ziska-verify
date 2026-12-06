import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'harness.dart';

/// TC-SEC-004 (docs/test-cases/11-security.md; final.md §9; production
/// audit P-55): no sensitive value is ever in a screen's location. The
/// only parameters are a session's ID in its path and `check_ref`,
/// `search` and `from` in a query; an email, a password, a code or a pass
/// travels as `extra` or in a BLoC, never in the location, where the
/// router's logs and restoration would keep it.
void main() {
  const secrets = [
    'official@example.com',
    'secret-pass',
    '123456',
    '654321',
    'abcd1234',
    'access-',
    'refresh-',
  ];

  /// Every location the router shows from now on, the current one first.
  Set<String> record(WidgetTester tester) {
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
    // What the router reports for every screen, a pushed one too.
    final info = router.routeInformationProvider;
    final seen = <String>{info.value.uri.toString()};
    void listener() => seen.add(info.value.uri.toString());
    info.addListener(listener);
    addTearDown(() => info.removeListener(listener));
    return seen;
  }

  void expectNoSecret(Set<String> seen) {
    for (final location in seen) {
      for (final secret in secrets) {
        expect(location, isNot(contains(secret)), reason: location);
      }
      final keys = Uri.parse(location).queryParameters.keys.toSet();
      expect(
        keys.difference({'check_ref', 'search', 'from'}),
        isEmpty,
        reason: location,
      );
    }
  }

  group('TC-SEC-004 no sensitive value in routes', () {
    test('the routes: one path parameter, three query keys', () {
      final paths = File('lib/app/router/route_paths.dart').readAsStringSync();
      final params = {
        for (final m in RegExp(':([A-Za-z_]+)').allMatches(paths)) m.group(1)!,
      };
      expect(params, {'id'});

      // Every query a screen is opened with, anywhere in the app.
      final keys = <String>{};
      for (final file in Directory('lib').listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.dart')) continue;
        final text = file.readAsStringSync();
        for (final m in RegExp(
          r'queryParameters:\s*(?:const\s*)?\{([^}]*)\}',
        ).allMatches(text)) {
          for (final k in RegExp(
            r"""(?:'([a-z_]+)'|ReportIncidentScreen\.(\w+))\s*:""",
          ).allMatches(m.group(1)!)) {
            keys.add(k.group(1) ?? k.group(2)!);
          }
        }
      }
      // `from` is written as ReportIncidentScreen.from.
      expect(keys, {
        'check_ref',
        'from',
      });
    });

    testWidgets('a reset, a login, a lookup and its report', (tester) async {
      final app = await startApp(tester, loggedIn: false);
      final seen = record(tester);

      // A password reset: the email and the code travel as `extra`.
      await app.tapText('Forgot Password?');
      await app.enter(const Key('forgot.email'), 'official@example.com');
      await app.tap(find.byKey(const Key('forgot.submit')));
      await app.enter(const Key('reset.code'), '654321');
      await app.enter(const Key('reset.new'), 'abcd1234');
      await app.enter(const Key('reset.repeat'), 'abcd1234');
      await app.tap(find.byKey(const Key('reset.submit')));
      expect(find.text('Login to Track & Trace'), findsOneWidget);

      // A login with a password and an emailed code.
      await logInWithCode(app);
      expect(find.byKey(const Key('verify.input')), findsOneWidget);

      // A lookup, its result (an `extra` entity), and a report of it.
      await app.enter(const Key('verify.input'), '1000001');
      await app.tap(find.byKey(const Key('verify.submit')));
      await app.tap(find.byKey(const Key('result.report')));
      expect(find.byKey(const Key('report.note')), findsOneWidget);

      expect(
        seen,
        containsAll(<Matcher>[
          startsWith('/forgot-password'),
          startsWith('/login/verify-code'),
          startsWith('/home/result'),
          startsWith('/home/reports/new?check_ref='),
        ]),
      );
      expectNoSecret(seen);
    });

    testWidgets("a session's checks", (tester) async {
      final app = await startApp(tester);
      final seen = record(tester);

      await app.tap(tab('History'));
      await app.tap(find.byKey(const Key('history.view.sessions')));
      await app.tap(find.text('Scanner Mode').first);
      expect(find.text('Session Checks'), findsOneWidget);

      expect(seen, contains(startsWith('/history/sessions/')));
      expectNoSecret(seen);
    });
  });
}
