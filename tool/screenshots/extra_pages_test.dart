import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../test/fakes/roles.dart';
import '../../test/flow/harness.dart';
import '../../test/ui/ui_helpers.dart';

/// The pages and states the screen tests take no shot of, for the full
/// screenshot set (see README.md beside this file). Run only with
/// FULL_SHOTS_DIR set; each test saves one full-length picture.
void main() {
  setUpAll(loadUiFonts);
  hideFlavourRibbon();

  /// Runs [body] at the fixed test time and saves the page as [name].
  void page(String name, Future<void> Function(WidgetTester) body) {
    testWidgets(
      name,
      (tester) => atFixedTime(() async {
        await body(tester);
        await fullShot(tester, name);
      }),
    );
  }

  Future<FlowApp> start(
    WidgetTester tester, {
    bool loggedIn = true,
    Map<String, dynamic>? profile,
    Map<String, Answer> overrides = const {},
  }) async {
    final app = await startApp(
      tester,
      loggedIn: loggedIn,
      profile: profile,
      overrides: overrides,
    );
    await atOneX(tester);
    return app;
  }

  Future<void> scrollTo(WidgetTester tester, Finder target) =>
      tester.scrollUntilVisible(
        target,
        200,
        scrollable: find.byType(Scrollable).first,
      );

  page('page_access_no_roles', (tester) async {
    final app = await start(
      tester,
      loggedIn: false,
      overrides: {'GET roles/requestable': always(ok(<Object?>[]))},
    );
    await app.tapText('Sign Up');
  });

  page('page_auth_language_sheet', (tester) async {
    final app = await start(tester, loggedIn: false);
    await app.tap(find.byKey(const Key('auth.language')));
  });

  page('page_not_available', (tester) async {
    await start(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/nowhere');
    await tester.pumpAndSettle();
  });

  page('page_offline_check', (tester) async {
    final app = await start(tester);
    app.connectivity.set(online: false);
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump();
  });

  page('page_profile_language_sheet', (tester) async {
    final app = await start(tester);
    await app.tapText('Profile');
    await scrollTo(tester, find.byKey(const Key('profile.language')));
    await app.tap(find.byKey(const Key('profile.language')));
  });

  Future<FlowApp> report(WidgetTester tester) async {
    final app = await start(tester, profile: Roles.supervisor);
    await scrollTo(tester, find.byKey(const Key('verify.tool.report')));
    await app.tap(find.byKey(const Key('verify.tool.report')));
    return app;
  }

  page('page_report_check_picker', (tester) async {
    final app = await report(tester);
    await scrollTo(tester, find.byKey(const Key('report.check')));
    await app.tap(find.byKey(const Key('report.check')));
  });

  page('page_report_retail_user_picker', (tester) async {
    final app = await report(tester);
    await scrollTo(tester, find.byKey(const Key('report.retailUser')));
    await app.tap(find.byKey(const Key('report.retailUser')));
  });

  page('page_report_detail', (tester) async {
    final app = await start(tester, profile: Roles.supervisor);
    await scrollTo(tester, find.byKey(const Key('verify.tool.myReports')));
    await app.tap(find.byKey(const Key('verify.tool.myReports')));
    await app.tap(
      find
          .byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('reports.row.'),
          )
          .first,
    );
  });

  page('page_session_checks', (tester) async {
    final app = await start(tester, profile: Roles.supervisor);
    await app.tapText('History');
    await app.tap(find.byKey(const Key('history.view.sessions')));
    await app.tap(
      find
          .byWidgetPredicate((w) => w.runtimeType.toString() == '_SessionCard')
          .first,
    );
  });
}
