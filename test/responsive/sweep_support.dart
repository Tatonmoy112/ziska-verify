import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/app/router/route_paths.dart';
import 'package:ziska_verify/core/services/media/photo_service.dart';

import '../fakes/fake_preferences_service.dart';
import '../fakes/postman_examples.dart';
import '../fakes/roles.dart';
import '../flow/harness.dart';

/// What the responsive sweep and the one-line gate share (production audit
/// step 9): the pages to visit, reached through the app, and how a text's
/// lines and room are measured.

/// How much of its one line [p] has room for: its width over the width it
/// would need on one line (1 or more: it fits).
double fitOf(RenderParagraph p) {
  final room = p.constraints.maxWidth;
  final needed = p.getMaxIntrinsicWidth(double.infinity);
  if (needed <= 0 || room.isInfinite) return 1;
  return room / needed;
}

/// How many lines [p] takes: its height over one line's.
int linesOf(RenderParagraph p) {
  final one = TextPainter(
    text: p.text,
    textDirection: p.textDirection,
    textScaler: p.textScaler,
    maxLines: 1,
  )..layout();
  final n = (p.size.height / one.height).round();
  one.dispose();
  return n < 1 ? 1 : n;
}

/// My Reports' row note: two lines, then "…", on purpose (the user's
/// choice of 2026-12-03): the row opens the whole note in its sheet.
bool isNotePreview(RenderParagraph p) {
  if (p.maxLines != 2) return false;
  var inRow = false;
  (p.debugCreator! as DebugCreator).element.visitAncestorElements((a) {
    final key = a.widget.key;
    inRow = key is ValueKey<String> && key.value.startsWith('reports.row.');
    return !inRow;
  });
  return inRow;
}

/// A full sentence (a message, a note, a hint that reads as one): it ends
/// like one, or has 6 words or more. It may wrap on a small phone
/// (production audit P-106; final.md §19 N19).
bool isSentence(String text) =>
    RegExp(r'[.।。!?！？]$').hasMatch(text.trim()) ||
    text.trim().split(RegExp(r'\s+')).length >= 6;

/// The texts painted on the page on top: not in a tab or a route that is
/// hidden.
Iterable<RenderParagraph> visibleParagraphs(WidgetTester tester) sync* {
  for (final r in tester.allRenderObjects) {
    if (r is! RenderParagraph || !r.attached || !r.hasSize) continue;
    if (r.size.isEmpty) continue;
    final creator = r.debugCreator;
    if (creator is! DebugCreator) continue;
    if (!isShown(creator.element)) continue;
    yield r;
  }
}

Iterable<ScrollableState> visibleScrollables(WidgetTester tester) sync* {
  for (final e in find.byType(Scrollable).evaluate()) {
    if (e is! StatefulElement) continue;
    final state = e.state;
    if (state is ScrollableState && isShown(e)) yield state;
  }
}

/// Not under a hidden tab (`Offstage`), not on a route below the top one
/// (a sheet or a dialog counts as the top).
bool isShown(Element element) {
  var shown = true;
  element.visitAncestorElements((a) {
    final w = a.widget;
    if (w is Offstage && w.offstage) shown = false;
    if (w is Visibility && !w.visible) shown = false;
    return shown;
  });
  if (!shown) return false;
  final route = ModalRoute.of(element);
  return route == null || route.isCurrent;
}

/// The nearest named widgets above [element], for a reader to find it.
String pathOf(Element element) {
  final names = <String>[];
  element.visitAncestorElements((a) {
    final name = a.widget.runtimeType.toString();
    final key = a.widget.key;
    if (key is ValueKey<String>) names.add("$name('${key.value}')");
    if (namedWidgets.contains(name) || name.startsWith('App')) names.add(name);
    return names.length < 4;
  });
  return names.join(' ← ');
}

const namedWidgets = {
  'CountChip',
  'AppPill',
  'ResultBadge',
  'AppButton',
  'NavyAppBar',
  'NavigationBar',
  'SegmentedButton',
  'IconActionTile',
  'SectionLabel',
  'LabelValueRow',
  'TextButton',
  'ListTile',
  'TextField',
  'AlertDialog',
  'CheckTile',
  'ScanResultRow',
  'InfoPanel',
  'Row',
  'Column',
};

// ---------------------------------------------------------------- scenes --

typedef Scene = ({String name, Future<void> Function(SceneCtx c) open});

/// Leaves the page a scene opened when it keeps timers running (Scanner
/// Mode's), so they end with the page and the test.
Future<void> closeScene(WidgetTester tester, String name) async {
  if (!name.startsWith('scanner')) return;
  for (var i = 0; i < 3; i++) {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }
}

class SceneCtx {
  SceneCtx(this.tester, this.lang);

  final WidgetTester tester;
  final String lang;
  late FlowApp app;

  Future<FlowApp> start({
    Map<String, dynamic>? profile,
    bool loggedIn = true,
    Map<String, Answer> overrides = const {},
  }) async => app = await startApp(
    tester,
    profile: profile ?? Roles.supervisor,
    loggedIn: loggedIn,
    overrides: overrides,
    preferences: FakePreferencesService(language: lang == 'en' ? null : lang),
  );

  Future<void> push(String path) async {
    final context = tester.element(find.byType(Scaffold).last);
    unawaited(GoRouter.of(context).push(path));
    await tester.pumpAndSettle();
  }

  Future<void> tool(String key) async {
    final tile = find.byKey(Key(key));
    await tester.scrollUntilVisible(
      tile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await app.tap(tile);
  }

  Future<void> tab(IconData icon) => app.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.byIcon(icon),
    ),
  );

  Future<void> lookUp(String value) async {
    await app.enter(const Key('verify.input'), value);
    await app.tap(find.byKey(const Key('verify.submit')));
  }

  Future<void> wait([int ms = 600]) async {
    await tester.pump(Duration(milliseconds: ms));
    await tester.pumpAndSettle();
  }
}

Map<String, dynamic> lookupBody(
  String example, [
  void Function(Map<String, dynamic> data)? change,
]) {
  final body = postmanExample(request: 'Look up one item', example: example);
  change?.call(body['data'] as Map<String, dynamic>);
  return body;
}

const qrLink = 'https://www.ziskaverify.com/q/Q8F2KD91XA7M';

final List<Scene> scenes = [
  // Logged out.
  (name: 'login', open: (c) => c.start(loggedIn: false)),
  (
    name: 'login-failed',
    open: (c) async {
      await c.start(
        loggedIn: false,
        overrides: {
          'POST auth/login': always(apiError(401, 'invalid_credentials')),
        },
      );
      await logInToCode(c.app);
    },
  ),
  (
    name: 'fields-errors',
    open: (c) async {
      await c.start(loggedIn: false);
      await c.app.tap(find.byKey(const Key('login.submit')));
    },
  ),
  (
    name: 'language-dialog',
    open: (c) async {
      await c.start(loggedIn: false);
      await c.app.tap(find.byKey(const Key('auth.language')));
    },
  ),
  (
    name: 'verify-code',
    open: (c) async {
      await c.start(loggedIn: false);
      await logInToCode(c.app);
    },
  ),
  (
    name: 'forgot',
    open: (c) async {
      await c.start(loggedIn: false);
      await c.push(RoutePaths.forgotPassword);
    },
  ),
  (
    name: 'reset',
    open: (c) async {
      await c.start(loggedIn: false);
      await c.push(RoutePaths.forgotPassword);
      await c.app.enter(const Key('forgot.email'), 'official@example.com');
      await c.app.tap(find.byKey(const Key('forgot.submit')));
    },
  ),
  (
    name: 'sign-up',
    open: (c) async {
      await c.start(loggedIn: false);
      await c.push(RoutePaths.requestAccess);
    },
  ),
  (
    name: 'sign-up-code',
    open: (c) async {
      await c.start(loggedIn: false);
      await c.push(RoutePaths.requestAccess);
      await c.app.enter(const Key('access.name'), 'Rahim Store');
      await c.app.enter(const Key('access.password'), 'chosen-pass-1');
      await c.app.enter(const Key('access.email'), 'person@example.com');
      await c.app.tap(find.byKey(const Key('access.sendCode')));
    },
  ),
  // The Check tab.
  (name: 'check', open: (c) => c.start()),
  (
    name: 'check-tools',
    open: (c) async {
      await c.start();
      await c.tester.drag(
        find.byType(Scrollable).first,
        const Offset(0, -3000),
      );
      await c.tester.pumpAndSettle();
    },
  ),
  (
    name: 'check-refused',
    open: (c) async {
      await c.start();
      await c.lookUp('12ab');
    },
  ),
  (name: 'check-trainee', open: (c) => c.start(profile: Roles.trainee)),
  (
    name: 'check-offline',
    open: (c) async {
      await c.start();
      c.app.connectivity.set(online: false);
      await c.wait(1200);
    },
  ),
  // Results.
  (
    name: 'result-genuine',
    open: (c) async {
      await c.start();
      await c.lookUp('1000001');
    },
  ),
  (
    name: 'result-genuine-checked',
    open: (c) async {
      await c.start(
        overrides: {
          'POST lookups': always(
            ok(
              lookupBody('200 valid: genuine', (d) {
                d['consumer'] = {'checked': true};
              })['data'],
            ),
          ),
        },
      );
      await c.lookUp('1000001');
    },
  ),
  (
    name: 'result-invalid',
    open: (c) async {
      await c.start(
        overrides: {
          'POST lookups': always(
            ok(lookupBody('200 warning: expired')['data']),
          ),
        },
      );
      await c.lookUp('1000001');
    },
  ),
  (
    // An Invalid result with a distributor (N25): WeChat only, every part
    // long but real (the longest of all are in TC-UI-225).
    name: 'result-invalid-distributor',
    open: (c) async {
      await c.start(
        overrides: {
          'POST lookups': always(
            ok(
              lookupBody('200 warning: expired', (d) {
                d['distributor'] = {
                  'name': 'Guangzhou Pharmaceutical Ltd',
                  'phone': '+861380013800012',
                  'email': 'regional.orders@guangzhou-pharma.example',
                  'whatsapp': null,
                  'wechat': 'guangzhou_pharma_01',
                  'region': 'Guangdong Province',
                  'contact_person': 'Chen Xiaoming',
                };
              })['data'],
            ),
          ),
        },
      );
      await c.lookUp('1000001');
    },
  ),
  (
    name: 'result-not-found-serial',
    open: (c) async {
      await c.start(
        overrides: {
          'POST lookups': always(ok(lookupBody('200 not_found')['data'])),
        },
      );
      await c.lookUp('1000999');
    },
  ),
  (
    name: 'result-not-found-qr',
    open: (c) async {
      await c.start(
        overrides: {
          'POST lookups': always(ok(lookupBody('200 not_found')['data'])),
        },
      );
      c.app.scanner.scan(qrLink);
      await c.wait();
    },
  ),
  (
    name: 'result-bottom',
    open: (c) async {
      await c.start();
      await c.lookUp('1000001');
      await c.tester.drag(find.byType(Scrollable).last, const Offset(0, -4000));
      await c.tester.pumpAndSettle();
    },
  ),
  // Scanner Mode.
  (
    name: 'scanner',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.bulk');
    },
  ),
  (
    name: 'scanner-live',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.bulk');
      c.app.scanner.scan(qrLink);
      await c.wait();
    },
  ),
  (
    name: 'scanner-wrong-qr',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.bulk');
      c.app.scanner.scan('https://www.google.com');
      await c.wait();
    },
  ),
  (
    name: 'scanner-summary',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.bulk');
      c.app.scanner.scan(qrLink);
      await c.wait();
      await c.app.tap(find.byKey(const Key('session.finish')));
    },
  ),
  // Serial Stack.
  (
    name: 'stack-form',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.serials');
      await c.app.enter(
        const Key('serials.input'),
        '1000001 1000002 1000003 1000002',
      );
    },
  ),
  (
    name: 'stack-results',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.serials');
      await c.app.enter(
        const Key('serials.input'),
        '1000001 1000002 1000003',
      );
      await c.app.tap(find.byKey(const Key('serials.submit')));
    },
  ),
  // Reports.
  (
    name: 'report',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.report');
    },
  ),
  (
    name: 'report-photo-dialog',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.report');
      await c.app.tap(find.byKey(const Key('report.addPhoto')));
    },
  ),
  (
    // The camera refused (spec gap 11): the message and Open Settings.
    name: 'report-camera-denied',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.report');
      c.app.photos.problem = PhotoProblem.cameraDenied;
      await c.app.tap(find.byKey(const Key('report.addPhoto')));
      await c.app.tap(find.byIcon(LucideIcons.camera).last);
    },
  ),
  (
    name: 'report-photos',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.report');
      for (var i = 0; i < 2; i++) {
        await c.app.tap(find.byKey(const Key('report.addPhoto')));
        await c.app.tap(find.byIcon(LucideIcons.image).last);
      }
    },
  ),
  (
    name: 'report-photo-preview',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.report');
      await c.app.tap(find.byKey(const Key('report.addPhoto')));
      await c.app.tap(find.byIcon(LucideIcons.image).last);
      await c.app.tap(find.byKey(const Key('report.photo.0')));
    },
  ),
  (
    name: 'retail-picker',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.report');
      await c.app.tap(find.byKey(const Key('report.retailUser')));
    },
  ),
  (
    name: 'check-picker',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.report');
      await c.app.tap(find.byKey(const Key('report.check')));
    },
  ),
  (
    name: 'my-reports',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.myReports');
    },
  ),
  (
    name: 'my-reports-detail',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.myReports');
      final row = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('reports.row.'),
      );
      await c.app.tap(row.first);
    },
  ),
  // History.
  (
    name: 'history',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.clock);
    },
  ),
  (
    // A row naming its distributor (N25): a long but real name.
    name: 'history-distributor',
    open: (c) async {
      final body = postmanExample(
        request: 'History of checks',
        example: '200 First page',
      );
      // One page: the list asks for no other.
      final data = (body['data'] as Map<String, dynamic>)
        ..['next_cursor'] = null;
      ((data['checks'] as List).single as Map<String, dynamic>)['distributor'] =
          'Guangzhou Pharmaceutical Ltd';
      await c.start(overrides: {'GET checks': always(ok(data))});
      await c.tab(LucideIcons.clock);
    },
  ),
  (
    name: 'history-filters',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.clock);
      await c.app.tap(find.byKey(const Key('history.filters')));
    },
  ),
  (
    name: 'history-tracking',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.clock);
      await c.app.enter(const Key('history.search'), '1000001');
      await c.wait();
    },
  ),
  (
    name: 'history-refused',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.clock);
      await c.app.enter(const Key('history.search'), 'abc');
      await c.wait();
    },
  ),
  (
    name: 'sessions',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.clock);
      await c.app.tap(find.byKey(const Key('history.view.sessions')));
    },
  ),
  (
    name: 'session-checks',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.clock);
      await c.app.tap(find.byKey(const Key('history.view.sessions')));
      await c.app.tap(
        find
            .descendant(
              of: find.byKey(const Key('sessions.list')),
              matching: find.byType(InkWell),
            )
            .first,
      );
    },
  ),
  // Profile.
  (
    name: 'profile',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.user);
    },
  ),
  (
    name: 'profile-bottom',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.user);
      await c.tester.drag(find.byType(Scrollable).last, const Offset(0, -3000));
      await c.tester.pumpAndSettle();
    },
  ),
  (
    name: 'profile-logout-dialog',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.user);
      final logout = find.byKey(const Key('profile.logout'));
      await c.tester.scrollUntilVisible(
        logout,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await c.app.tap(logout);
    },
  ),
  (
    name: 'change-password',
    open: (c) async {
      await c.start();
      await c.push(RoutePaths.changePassword);
    },
  ),
  (
    name: 'not-available',
    open: (c) async {
      await c.start();
      await c.push('/no-such-page');
    },
  ),
];
