import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/features/history/presentation/screens/history_screen.dart';
import 'package:ziska_verify/features/profile/domain/entities/profile.dart';
import 'package:ziska_verify/features/profile/presentation/screens/profile_screen.dart';
import 'package:ziska_verify/features/verification/presentation/screens/scan_session_screen.dart';
import 'package:ziska_verify/features/verification/presentation/screens/verify_screen.dart';

import '../fakes/roles.dart';
import 'harness.dart';

/// Flow tests: profile edge cases (docs/test-cases/09-profile.md,
/// TC-PROF-007 and later).
void main() {
  Future<FlowApp> openProfile(
    WidgetTester tester,
    Map<String, dynamic> profile, {
    Map<String, Answer> overrides = const {},
  }) async {
    final app = await startApp(tester, profile: profile, overrides: overrides);
    await app.tap(tab('Profile'));
    return app;
  }

  Map<String, dynamic> withName(String name) => {
    ...Roles.fieldInspector,
    'name': name,
  };

  for (final (id, name, initials) in [
    ('007', 'Karim', 'K'),
    // Whole graphemes: "রা" is one character (consonant + vowel sign).
    ('008', 'আশা রাও', 'আরা'),
    ('010', '  Asha   Rao ', 'AR'),
  ]) {
    testWidgets('TC-PROF-$id initials of "$name"', (tester) async {
      await openProfile(tester, withName(name));
      expect(find.text(initials), findsOneWidget);
    });
  }

  testWidgets('TC-PROF-009 a very long name fits Profile and Verify', (
    tester,
  ) async {
    final app = await openProfile(tester, withName('Asha ' * 20));
    expect(tester.takeException(), isNull);
    await app.tap(tab('Check'));
    expect(tester.takeException(), isNull);
  });

  // Test-server integration, step 3 (2026-11-22): text the server sends
  // empty or as spaces counts as not set, never as a blank row.
  for (final blank in ['', '   ']) {
    testWidgets('TC-PROF-042 an organisation of "$blank" is none', (
      tester,
    ) async {
      final app = await openProfile(tester, {
        ...Roles.fieldInspector,
        'organisation': blank,
      });
      // The organisation's value is the only dash on Profile.
      expect(find.text('Organization'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      await app.tap(tab('Check'));
      expect(find.text('Track & Trace'), findsOneWidget);
    });

    testWidgets('TC-PROF-043 support of "$blank" is not set', (tester) async {
      final app = await openProfile(tester, {
        ...Roles.fieldInspector,
        'support': {'email': blank, 'phone': blank},
      });
      expect(find.text('Not set by your office'), findsOneWidget);
      expect(find.byKey(const Key('profile.supportEmail')), findsNothing);
      expect(find.byKey(const Key('profile.supportPhone')), findsNothing);
      await app.tapText('Support Contact');
      expect(app.launcher.emails, isEmpty);
      expect(app.launcher.calls, isEmpty);
    });

    testWidgets('TC-PROF-044 a name of "$blank": the email stands in', (
      tester,
    ) async {
      final app = await openProfile(tester, {
        ...Roles.fieldInspector,
        'name': blank,
        'email': 'official@example.com',
      });
      expect(tester.takeException(), isNull);
      expect(find.text('official@example.com'), findsWidgets);
      expect(find.text('O'), findsOneWidget, reason: 'the initial');
      await app.tap(tab('Check'));
      expect(find.text('official@example.com'), findsWidgets);
    });
  }

  testWidgets('TC-PROF-045 no support object at all is not set', (
    tester,
  ) async {
    final profile = {...Roles.fieldInspector}..remove('support');
    await openProfile(tester, profile);
    expect(find.text('Not set by your office'), findsOneWidget);
  });

  testWidgets('TC-PROF-011 no organisation', (tester) async {
    final app = await openProfile(tester, {
      ...Roles.fieldInspector,
      'organisation': null,
    });
    expect(find.textContaining('null'), findsNothing);
    await app.tap(tab('Check'));
    expect(find.textContaining('null'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TC-PROF-012 support with an email only opens mail', (
    tester,
  ) async {
    final app = await openProfile(tester, {
      ...Roles.fieldInspector,
      'support': {'email': 'help@ziska.example', 'phone': null},
    });
    await app.tapText('Support Contact');
    expect(app.launcher.emails.single.to, 'help@ziska.example');
    expect(app.launcher.calls, isEmpty);
  });

  testWidgets('TC-PROF-013 support with a phone only opens the dialler', (
    tester,
  ) async {
    final app = await openProfile(tester, {
      ...Roles.fieldInspector,
      'support': {'email': null, 'phone': '+91 80 0000 0000'},
    });
    await app.tapText('Support Contact');
    expect(app.launcher.calls.single, '+91 80 0000 0000');
    expect(app.launcher.emails, isEmpty);
  });

  testWidgets('TC-PROF-014 a voluntary change returns to Profile', (
    tester,
  ) async {
    final app = await openProfile(tester, Roles.fieldInspector);
    await app.tapText('Change Password');
    expect(
      find.text('Choose a new password. Your other phones will be logged out.'),
      findsOneWidget,
    );
    await app.enter(const Key('change.old'), 'old-pass-1');
    await app.enter(const Key('change.new'), 'abcd1234');
    await app.enter(const Key('change.repeat'), 'abcd1234');
    await app.tap(find.byKey(const Key('change.submit')));

    expect(find.text('Your password was changed.'), findsOneWidget);
    expect(find.byKey(const Key('profile.logout')), findsOneWidget);
    expect(find.byKey(const Key('change.submit')), findsNothing);
  });

  testWidgets('TC-PROF-015 back from a voluntary change', (tester) async {
    final app = await openProfile(tester, Roles.fieldInspector);
    await app.tapText('Change Password');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile.logout')), findsOneWidget);
  });

  testWidgets('TC-PROF-016 Profile shows the role after a reload', (
    tester,
  ) async {
    final app = await startApp(
      tester,
      overrides: {'GET checks': always(apiError(403, 'forbidden'))},
    );
    app.backend.profile = {...Roles.fieldInspector, 'role': 'Senior inspector'};
    await app.tap(tab('History'));
    await app.tap(tab('Profile'));
    expect(find.text('Senior inspector'), findsWidgets);
    expect(find.text('Field inspector'), findsNothing);
  });

  testWidgets('TC-PROF-017 the log out confirm text', (tester) async {
    final app = await openProfile(tester, Roles.fieldInspector);
    await app.tap(find.byKey(const Key('profile.logout')));
    expect(find.text('Log Out?'), findsOneWidget);
    expect(
      find.text(
        'This phone stays trusted, so the next login needs no emailed code.',
      ),
      findsOneWidget,
    );
  });

  // SRS v1.2 FR-ACC-15: the profile shows the official's permissions.
  group('TC-PROF-041 what the role allows', () {
    Future<Finder> permissions(FlowApp app) async {
      final card = find.byKey(const Key('profile.permissions'));
      await app.tester.scrollUntilVisible(
        card,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      return card;
    }

    String row(String key) => 'profile.permission.$key';

    testWidgets('all four, by their names', (tester) async {
      final app = await openProfile(tester, Roles.supervisor);
      final card = await permissions(app);
      for (final (key, title) in [
        ('item:lookup', 'Check One Item'),
        ('item:bulk_lookup', 'Check Many Items'),
        ('history:own', 'Own History'),
        ('incident:report', 'Report Incidents'),
      ]) {
        expect(find.byKey(Key(row(key))), findsOneWidget, reason: key);
        expect(
          find.descendant(of: card, matching: find.text(title)),
          findsOneWidget,
        );
      }
      // Every permission the app knows has its row: a new one cannot be
      // granted and left off this card (production audit P-91).
      for (final permission in Permission.values) {
        expect(
          find.byKey(Key(row(permission.key))),
          findsOneWidget,
          reason: permission.key,
        );
      }
    });

    testWidgets('only what the role has; unknown keys are not shown', (
      tester,
    ) async {
      final app = await openProfile(
        tester,
        Roles.only(['item:bulk_lookup', 'retail_user:add']),
      );
      await permissions(app);
      expect(find.byKey(Key(row('item:bulk_lookup'))), findsOneWidget);
      expect(find.byKey(Key(row('item:lookup'))), findsNothing);
      expect(find.byKey(Key(row('retail_user:add'))), findsNothing);
      expect(find.text('None. Ask your office.'), findsNothing);
    });

    // TC-PROF-055 (the user's decision of 2026-12-03): each row opens what
    // it names; Check One Item is the Check tab, never Scanner Mode.
    Future<void> open(FlowApp app, String key) async {
      await permissions(app);
      await app.tap(find.byKey(Key(row(key))));
    }

    /// Back, as often as it takes (Scanner Mode ends its session), to
    /// Profile.
    Future<void> backToProfile(WidgetTester tester) async {
      for (
        var i = 0;
        i < 3 && find.byType(ProfileScreen).hitTestable().evaluate().isEmpty;
        i++
      ) {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      expect(find.byType(ProfileScreen).hitTestable(), findsOneWidget);
    }

    testWidgets('TC-PROF-055 normal: Check One Item opens the Check tab, '
        'Own History the History tab', (tester) async {
      final app = await openProfile(tester, Roles.supervisor);
      await open(app, 'item:lookup');
      expect(find.byType(VerifyScreen).hitTestable(), findsOneWidget);
      expect(find.byType(ScanSessionScreen), findsNothing);

      await app.tap(tab('Profile'));
      await open(app, 'history:own');
      expect(find.byType(HistoryScreen).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TC-PROF-055 edge: Check Many Items opens Scanner Mode, '
        'Report Incidents a new report; Back returns to Profile', (
      tester,
    ) async {
      final app = await openProfile(tester, Roles.supervisor);
      await open(app, 'item:bulk_lookup');
      expect(find.byType(ScanSessionScreen), findsOneWidget);
      await backToProfile(tester);

      await open(app, 'incident:report');
      expect(find.byKey(const Key('report.note')), findsOneWidget);
      await backToProfile(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TC-PROF-055 worst: every row can be tapped; "None" '
        'cannot', (tester) async {
      var app = await openProfile(tester, Roles.supervisor);
      for (final permission in Permission.values) {
        expect(
          find.descendant(
            of: find.byKey(Key(row(permission.key))),
            matching: find.byIcon(LucideIcons.chevronRight),
          ),
          findsOneWidget,
          reason: permission.key,
        );
      }
      app = await openProfile(tester, Roles.only([]));
      final card = await permissions(app);
      expect(
        find.descendant(
          of: card,
          matching: find.byIcon(LucideIcons.chevronRight),
        ),
        findsNothing,
      );
      await app.tap(find.text('None. Ask your office.'));
      expect(find.byType(ProfileScreen).hitTestable(), findsOneWidget);
    });

    testWidgets('none: "None. Ask your office."', (tester) async {
      final app = await openProfile(tester, Roles.only([]));
      final card = await permissions(app);
      expect(
        find.descendant(
          of: card,
          matching: find.text('None. Ask your office.'),
        ),
        findsOneWidget,
      );
    });
  });
}
