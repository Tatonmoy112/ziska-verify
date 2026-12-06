import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/services/scanner/scanner_service.dart';

import '../fakes/roles.dart';
import 'harness.dart';

/// The Check tab opens on the camera: a read QR is the trigger, sent at once
/// as `POST lookups` (app API guide §4.2; final.md §13.1, §13.7).
void main() {
  const qr = 'https://www.ziskaverify.com/q/Q8F2KD91XA7M';

  testWidgets('TC-LOOK-124 a scan on the Check tab is sent at once, with no '
      'tap', (tester) async {
    final app = await startApp(tester);
    final camera = app.scanner.sessions.single;
    expect(find.byKey(const Key('verify.camera')), findsOneWidget);
    expect(camera.running, isTrue);

    app.scanner.scan(qr);
    await tester.pumpAndSettle();
    expect(app.backend.sent('POST', 'lookups').single.data, {
      'way': 'qr',
      'value': 'Q8F2KD91XA7M',
    });
    expect(find.text('Genuine Product'), findsWidgets);
    expect(camera.running, isFalse, reason: 'the result is on top');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('verify.camera')), findsOneWidget);
    expect(camera.running, isTrue, reason: 'back on the tab: scanning again');
  });

  testWidgets('TC-LOOK-125 the camera runs only while the tab is seen', (
    tester,
  ) async {
    final app = await startApp(tester, profile: Roles.supervisor);
    final camera = app.scanner.sessions.single;
    expect(camera.running, isTrue);

    // Another tab.
    await app.tap(tab('History'));
    expect(camera.running, isFalse);
    await app.tap(tab('Check'));
    expect(camera.running, isTrue);

    // A tool on top: scanner mode has its own camera; this one stops.
    await app.tap(find.byKey(const Key('verify.tool.bulk')));
    expect(camera.running, isFalse);
    expect(app.scanner.sessions, hasLength(2));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(camera.running, isTrue);

    // The app in the background, then back.
    Future<void> to(List<AppLifecycleState> steps) async {
      steps.forEach(tester.binding.handleAppLifecycleStateChanged);
      await tester.pump();
    }

    await to(const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    expect(camera.running, isFalse);
    await to(const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    expect(camera.running, isTrue);

    // A stopped camera reads nothing.
    await app.tap(tab('History'));
    app.scanner.scan(qr);
    await tester.pumpAndSettle();
    expect(app.backend.sent('POST', 'lookups'), isEmpty);
  });

  testWidgets('TC-LOOK-126 camera refused: Open settings, and a typed serial '
      'still checks', (tester) async {
    final app = await startApp(tester, showSerialForm: true);
    app.scanner.problem = ScannerProblem.permissionDenied;
    await app.tap(tab('History'));
    await app.tap(tab('Check'));
    expect(find.byKey(const Key('scanner.openSettings')), findsOneWidget);

    await app.typeSerial('1000001');
    expect(app.backend.sent('POST', 'lookups').single.data, {
      'way': 'serial',
      'value': '1000001',
    });
  });

  testWidgets('TC-LOOK-127 without item:lookup there is no camera', (
    tester,
  ) async {
    final app = await startApp(
      tester,
      profile: Roles.only(['incident:report']),
    );
    expect(find.byKey(const Key('verify.camera')), findsNothing);
    expect(app.scanner.sessions, isEmpty);
  });

  // TC-LOOK-129: back from a result, a pack still in front of the camera is
  // not checked again by itself. The guide (§4.3): "Do not send the same QR
  // twice in a row while it stays in front of the camera."
  group('TC-LOOK-129 back from a result', () {
    Future<FlowApp> scanAndComeBack(
      WidgetTester tester, {
      bool showSerialForm = false,
    }) async {
      final app = await startApp(tester, showSerialForm: showSerialForm);
      app.scanner.scan(qr);
      await tester.pumpAndSettle();
      expect(find.text('Genuine Product'), findsWidgets);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('verify.camera')), findsOneWidget);
      return app;
    }

    testWidgets('the same QR read again at once is not sent', (tester) async {
      var now = DateTime(2026, 11, 23, 10);
      await withClock(Clock(() => now), () async {
        final app = await scanAndComeBack(tester);
        now = now.add(const Duration(seconds: 1));
        app.scanner.scan(qr);
        await tester.pumpAndSettle();
        expect(app.backend.sent('POST', 'lookups'), hasLength(1));
        expect(find.byKey(const Key('verify.camera')), findsOneWidget);
      });
    });

    testWidgets('the same QR a few seconds later is sent: a check on purpose', (
      tester,
    ) async {
      var now = DateTime(2026, 11, 23, 10);
      await withClock(Clock(() => now), () async {
        final app = await scanAndComeBack(tester);
        now = now.add(const Duration(seconds: 6));
        app.scanner.scan(qr);
        await tester.pumpAndSettle();
        expect(app.backend.sent('POST', 'lookups'), hasLength(2));
      });
    });

    testWidgets('a different QR right after is sent at once', (tester) async {
      final now = DateTime(2026, 11, 23, 10);
      await withClock(Clock(() => now), () async {
        final app = await scanAndComeBack(tester);
        app.scanner.scan('https://www.ziskaverify.com/q/Q8F2KD91XA7B');
        await tester.pumpAndSettle();
        expect(app.backend.sent('POST', 'lookups'), hasLength(2));
        expect(app.backend.sent('POST', 'lookups').last.data, {
          'way': 'qr',
          'value': 'Q8F2KD91XA7B',
        });
      });
    });

    testWidgets('after a typed serial, a QR read at once is sent', (
      tester,
    ) async {
      var now = DateTime(2026, 11, 23, 10);
      await withClock(Clock(() => now), () async {
        final app = await scanAndComeBack(tester, showSerialForm: true);
        now = now.add(const Duration(seconds: 6));
        await tester.enterText(find.byKey(const Key('verify.input')), '1');
        await app.tap(find.byKey(const Key('verify.submit')));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        app.scanner.scan(qr);
        await tester.pumpAndSettle();
        expect(app.backend.sent('POST', 'lookups'), hasLength(3));
      });
    });
  });

  // TC-LOOK-131 (emulator run, finding F-2): the phone has one camera,
  // shared by the Check tab and Scanner mode. Leaving Scanner mode, its
  // camera is let go before the Check tab starts again; otherwise the Check
  // tab's start is refused and it shows "The camera could not start."
  group('TC-LOOK-131 back from Scanner mode, the Check tab camera runs', () {
    Future<void> expectCheckCamera(FlowApp app, WidgetTester tester) async {
      final camera = app.scanner.sessions.first;
      expect(find.byKey(const Key('verify.camera')), findsOneWidget);
      expect(camera.running, isTrue);
      expect(app.scanner.holder, same(camera));
      expect(camera.refusals, 0, reason: 'no start was refused');
      expect(find.text('The camera could not start.'), findsNothing);

      app.scanner.scan(qr);
      await tester.pumpAndSettle();
      expect(
        app.backend.sent('POST', 'lookups').last.data,
        {'way': 'qr', 'value': 'Q8F2KD91XA7M'},
        reason: 'the Check tab reads QR codes again',
      );
    }

    Future<FlowApp> openScanner(WidgetTester tester) async {
      final app = await startApp(tester, profile: Roles.supervisor);
      await app.tap(find.byKey(const Key('verify.tool.bulk')));
      expect(app.scanner.sessions, hasLength(2));
      expect(app.scanner.holder, same(app.scanner.sessions.last));
      return app;
    }

    testWidgets('by Android Back', (tester) async {
      final app = await openScanner(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await expectCheckCamera(app, tester);
    });

    testWidgets("by the app bar's back arrow", (tester) async {
      final app = await openScanner(tester);
      await app.tap(find.byType(BackButton));
      await expectCheckCamera(app, tester);
    });

    testWidgets('by Done after Finish', (tester) async {
      final app = await openScanner(tester);
      app.scanner.scan(qr);
      await tester.pumpAndSettle();
      await app.tapText('Finish');
      await app.tapText('Done');
      expect(find.byKey(const Key('verify.camera')), findsOneWidget);
      await expectCheckCamera(app, tester);
    });
  });

  // TC-LOOK-133: a QR whose link carries the client's verification page path
  // (backend DEC-430): the value after the last `/q/` is sent.
  testWidgets('TC-LOOK-133 a link with a path, on the Check tab', (
    tester,
  ) async {
    final app = await startApp(tester);
    app.scanner.scan('https://www.ziska.com/verify/q/Q8F2KD91XA7M');
    await tester.pumpAndSettle();
    expect(app.backend.sent('POST', 'lookups').single.data, {
      'way': 'qr',
      'value': 'Q8F2KD91XA7M',
    });
    expect(find.text('Genuine Product'), findsWidgets);
  });

  // TC-LOOK-128: a QR in lower case finds the same item; it is sent as read
  // (guide §4, "Reading a QR"), on the Check tab and in Scanner mode.
  group('TC-LOOK-128 a QR in lower case', () {
    const lower = 'https://www.ziskaverify.com/q/q8f2kd91xa7m';

    testWidgets('on the Check tab: sent as read', (tester) async {
      final app = await startApp(tester);
      app.scanner.scan(lower);
      await tester.pumpAndSettle();
      expect(app.backend.sent('POST', 'lookups').single.data, {
        'way': 'qr',
        'value': 'q8f2kd91xa7m',
      });
      expect(find.text('Genuine Product'), findsWidgets);
    });

    testWidgets('in Scanner mode: sent as read, with the session', (
      tester,
    ) async {
      final app = await startApp(tester, profile: Roles.supervisor);
      await app.tap(find.byKey(const Key('verify.tool.bulk')));
      app.scanner.scan(lower);
      await tester.pumpAndSettle();
      final sent =
          app.backend.sent('POST', 'lookups').single.data
              as Map<String, Object?>;
      expect(sent['way'], 'qr');
      expect(sent['value'], 'q8f2kd91xa7m');
      expect(sent['session_id'], isA<String>());
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    });
  });

  // TC-LOOK-130 (UI audit 2026-11-22, 4.2): a scan whose answer was lost after
  // sending may already be recorded; one that never left the phone was not.
  group('TC-LOOK-130 a scan without an answer', () {
    testWidgets('lost after sending: the check may be recorded', (
      tester,
    ) async {
      final app = await startApp(
        tester,
        overrides: {'POST lookups': timedOut()},
      );
      app.scanner.scan(qr);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'The answer was lost. This check may already be recorded; checking '
          'again counts as another check.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('never sent (no connection): check the connection', (
      tester,
    ) async {
      final app = await startApp(
        tester,
        overrides: {'POST lookups': offline()},
      );
      app.scanner.scan(qr);
      await tester.pumpAndSettle();
      expect(
        find.text('Unable to check. Check the connection and try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('may already be recorded'), findsNothing);
    });
  });
}
