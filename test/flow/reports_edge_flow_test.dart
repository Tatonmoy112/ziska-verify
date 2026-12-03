import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/services/media/photo_service.dart';
import 'package:ziska_verify/features/incidents/presentation/screens/my_reports_screen.dart';
import 'package:ziska_verify/shared/widgets/app_dialog.dart';

import '../fakes/scripted_adapter.dart';
import 'harness.dart';

/// Flow tests: report and photo edge, worst, and failure cases
/// (docs/test-cases/07-reports.md, TC-REP-018 and later). The 1 MB rule is
/// a unit test in `photo_limit_test.dart`.
void main() {
  const general = 'Something went wrong. Try again.';
  const photosPath = 'incidents/1042/photos';

  Future<FlowApp> openReport(
    WidgetTester tester, {
    Map<String, Answer> overrides = const {},
  }) async {
    final app = await startApp(tester, overrides: overrides);
    await tester.scrollUntilVisible(
      find.byKey(const Key('verify.tool.report')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await app.tap(find.byKey(const Key('verify.tool.report')));
    return app;
  }

  /// The report screen's own list (not the Verify list under it), found
  /// while the note field is still built.
  Finder reportList(WidgetTester tester) {
    final list = find
        .ancestor(
          of: find.byKey(const Key('report.note')),
          matching: find.byType(Scrollable),
        )
        .last
        .evaluate()
        .single;
    return find.byElementPredicate((e) => identical(e, list));
  }

  /// The report screen is a lazy list: the button is built once in view.
  Future<void> submit(FlowApp app, Finder list) async {
    final button = find.byKey(const Key('report.submit'));
    // Moved by its own position: a drag could land on the (scrolling)
    // note field instead of the list.
    for (var i = 0; i < 10 && button.evaluate().isEmpty; i++) {
      final position = app.tester.state<ScrollableState>(list).position;
      position.jumpTo(position.maxScrollExtent);
      await app.tester.pumpAndSettle();
    }
    await app.tap(button);
  }

  Future<void> file(FlowApp app, String note) async {
    final list = reportList(app.tester);
    await app.enter(const Key('report.note'), note);
    await submit(app, list);
  }

  Future<void> addPhoto(FlowApp app) async {
    await app.tap(find.byKey(const Key('report.addPhoto')));
    await app.tapText('Choose from Gallery');
  }

  Map<String, dynamic> filed(FlowApp app) =>
      app.backend.sent('POST', 'incidents').last.data as Map<String, dynamic>;

  ScriptedAnswer photoN(int n) => ok({'n': n}, status: 201);

  // TC-REP-079 (production audit P-87): a photo tile decodes its photo at
  // about its own size, never the 2048 px photo in full.
  testWidgets('TC-REP-079 a photo tile decodes its photo small', (
    tester,
  ) async {
    final app = await openReport(tester);
    await addPhoto(app);
    final image = find.descendant(
      of: find.byKey(const Key('report.photo.0')),
      matching: find.byType(Image),
    );
    expect(image, findsOneWidget);
    final provider = tester.widget<Image>(image).image;
    expect(provider, isA<ResizeImage>());
    final dpr = tester.view.devicePixelRatio;
    // Twice the tile's side, the tile at most 104 px (in the photos card).
    final side = tester.getSize(image).width;
    expect(side, lessThanOrEqualTo(104));
    expect(tester.getSize(image).height, side);
    expect((provider as ResizeImage).width, (2 * side * dpr).round());
    expect(provider.height, isNull);
  });

  group('Note', () {
    for (final (id, note) in [
      ('018', 'x'),
      ('019', 'n' * 1000),
      ('022', 'লেবেল ঝাপসা 😟'),
      ('023', 'line one\nline two\nline three'),
    ]) {
      testWidgets('TC-REP-$id the note is sent unchanged '
          '(${note.length} characters)', (tester) async {
        final app = await openReport(tester);
        await file(app, note);
        expect(filed(app)['note'], note);
      });
    }

    testWidgets('TC-REP-020 never more than 1 000 characters', (
      tester,
    ) async {
      final app = await openReport(tester);
      await file(app, 'n' * 1001);
      expect(app.fieldText(const Key('report.note')), hasLength(1000));
      expect((filed(app)['note'] as String).length, 1000);
    });

    testWidgets('TC-REP-055 the 1 000 are code points: a flag (one '
        'character on screen, two code points) counts as two', (tester) async {
      final app = await openReport(tester);
      // 998 letters and two flags of two code points each: 1 002 in all.
      await file(app, '${'n' * 998}🇧🇩🇧🇩');
      final sent = filed(app)['note'] as String;
      expect(sent.runes.length, 1000);
      expect(sent, '${'n' * 998}🇧🇩');
      expect(find.text('1000/1000'), findsOneWidget);
    });

    // TC-REP-061, -062 (test-server integration, step 8): "Spaces around
    // it are removed" before the 1 to 1,000 characters are counted (guide
    // section 6.1).
    testWidgets('TC-REP-061 the note goes without the spaces and lines '
        'around it', (tester) async {
      final app = await openReport(tester);
      await file(app, '  \n Seal cut.\nLabel blurred. \n ');
      expect(filed(app)['note'], 'Seal cut.\nLabel blurred.');
    });

    testWidgets('TC-REP-062 spaces around a note of 1 000 do not count: '
        'nothing of it is cut', (tester) async {
      final app = await openReport(tester);
      final note = '${'n' * 999}e';
      await app.enter(const Key('report.note'), '  $note\n');
      expect(app.fieldText(const Key('report.note')), '  $note\n');
      expect(find.text('1000/1000'), findsOneWidget);
      await file(app, '  $note\n');
      expect(filed(app)['note'], note);
    });

    testWidgets('TC-REP-062 over 1 000 without the spaces is still cut to '
        '1 000', (tester) async {
      final app = await openReport(tester);
      await app.enter(const Key('report.note'), ' ${'n' * 1001}');
      expect(app.fieldText(const Key('report.note')), ' ${'n' * 1000}');
      expect(find.text('1000/1000'), findsOneWidget);
    });

    testWidgets('TC-REP-021 a note of spaces only cannot be filed', (
      tester,
    ) async {
      final app = await openReport(tester);
      await app.enter(const Key('report.note'), '    ');
      expect(app.enabled(const Key('report.submit')), isFalse);
      expect(app.backend.sent('POST', 'incidents'), isEmpty);
    });
  });

  group('Filing', () {
    testWidgets('TC-REP-024 a report about nothing linked', (tester) async {
      final app = await openReport(tester);
      await file(app, 'Shop selling outside its area');
      expect(filed(app)['check_ref'], isNull);
      expect(filed(app)['retail_user_id'], isNull);
    });

    for (final (message, text) in [
      ('Check not found.', 'The check was not found. Remove it and try again.'),
      (
        'Retail user not found.',
        'This retail user can no longer be named. Choose another, or file '
            'without one.',
      ),
      (null, 'Not available.'),
    ]) {
      testWidgets('TC-REP-025 filing answered 404 "$message"', (tester) async {
        final app = await openReport(
          tester,
          overrides: {
            'POST incidents': always(
              apiError(404, 'not_found', message: message),
            ),
          },
        );
        await file(app, 'Torn seal');
        expect(find.text(text), findsOneWidget);
      });
    }

    testWidgets('TC-REP-026 filing rate limited counts down and waits', (
      tester,
    ) async {
      final app = await openReport(
        tester,
        overrides: {
          'POST incidents': always(
            apiError(429, 'rate_limited', retryAfter: 60),
          ),
        },
      );
      await file(app, 'Torn seal');
      expect(
        find.text('Too many attempts. Try again in 60 s.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.text('Too many attempts. Try again in 59 s.'),
        findsOneWidget,
      );
      await submit(app, reportList(tester));
      expect(app.backend.sent('POST', 'incidents'), hasLength(1));
    });

    for (final (status, code, text) in [
      (500, 'internal_error', general),
      (503, 'service_unavailable', 'The service is busy. Try again shortly.'),
    ]) {
      testWidgets('TC-REP-027 filing answered $status: never filed again by '
          'itself', (tester) async {
        final app = await openReport(
          tester,
          overrides: {'POST incidents': always(apiError(status, code))},
        );
        await file(app, 'Torn seal');
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.text(text), findsOneWidget);
        expect(find.textContaining('req-1'), findsOneWidget);
        expect(app.backend.sent('POST', 'incidents'), hasLength(1));
      });
    }

    for (final (name, answer) in [
      ('an id that is not a number', ok({'id': 'x'}, status: 201)),
      ('a page that is not JSON', const ScriptedAnswer.raw(201, '<html>')),
    ]) {
      testWidgets('TC-REP-056 filing answered 201 with $name: it may be '
          'filed, so it is never filed again', (tester) async {
        final app = await openReport(
          tester,
          overrides: {'POST incidents': always(answer)},
        );
        await file(app, 'Torn seal');
        expect(
          find.textContaining('its answer could not be read'),
          findsOneWidget,
        );
        final look = find.byKey(const Key('report.checkMyReports'));
        final list = reportList(tester);
        for (var i = 0; i < 10 && look.evaluate().isEmpty; i++) {
          final position = tester.state<ScrollableState>(list).position;
          position.jumpTo(position.maxScrollExtent);
          await tester.pumpAndSettle();
        }
        expect(look, findsOneWidget);
        expect(find.byKey(const Key('report.submit')), findsNothing);
        expect(app.backend.sent('POST', 'incidents'), hasLength(1));
      });
    }

    // TC-REP-080 (production audit P-88): Check My Reports goes to one My
    // Reports: back to the list a report came from, never a second copy.
    group('TC-REP-080 Check My Reports', () {
      final unconfirmed = {
        'POST incidents': always(ok({'id': 'x'}, status: 201)),
      };
      final reports = find.byType(MyReportsScreen, skipOffstage: false);

      Future<void> checkMyReports(FlowApp app) async {
        final look = find.byKey(const Key('report.checkMyReports'));
        final list = reportList(app.tester);
        for (var i = 0; i < 10 && look.evaluate().isEmpty; i++) {
          final position = app.tester.state<ScrollableState>(list).position;
          position.jumpTo(position.maxScrollExtent);
          await app.tester.pumpAndSettle();
        }
        await app.tap(look);
      }

      testWidgets('normal: from the Check tab, My Reports; Back, the tab', (
        tester,
      ) async {
        final app = await openReport(tester, overrides: unconfirmed);
        await file(app, 'Torn seal');
        await checkMyReports(app);
        expect(reports, findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(reports, findsNothing);
        expect(find.byKey(const Key('verify.tool.report')), findsWidgets);
      });

      testWidgets('worst: from My Reports, back to that list, never a '
          'second', (tester) async {
        final app = await startApp(tester, overrides: unconfirmed);
        final tool = find.byKey(const Key('verify.tool.myReports'));
        await tester.scrollUntilVisible(
          tool,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await app.tap(tool);
        await app.tap(find.byKey(const Key('reports.new')));
        await file(app, 'Torn seal');
        final asked = app.backend.sent('GET', 'incidents').length;
        await checkMyReports(app);
        expect(reports, findsOneWidget);
        expect(
          app.backend.sent('GET', 'incidents').length,
          greaterThan(asked),
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(reports, findsNothing);
      });
    });

    testWidgets('TC-REP-041 a report from a not-found result', (
      tester,
    ) async {
      final app = await startApp(
        tester,
        overrides: {
          'POST lookups': always(
            ok({
              'ref': 'MA-2026-000888',
              'result': 'not_found',
              'at': '2026-11-25T03:14:09Z',
              'city': 'Dhaka',
            }),
          ),
        },
      );
      await app.enter(const Key('verify.input'), '1000001');
      await app.tap(find.byKey(const Key('verify.submit')));
      await app.tap(find.byKey(const Key('result.report')));
      expect(
        find.textContaining('MA-2026-000888'),
        whileReferenceShown(findsWidgets),
      );
      await file(app, 'Not in the system');
      expect(filed(app)['check_ref'], 'MA-2026-000888');
    });
  });

  group('Photos', () {
    for (final (id, problem, text) in [
      (
        '029',
        PhotoProblem.tooLarge,
        'This photo is too large even after shrinking.',
      ),
      (
        '031',
        PhotoProblem.unreadable,
        'This photo could not be read. Try another.',
      ),
    ]) {
      testWidgets('TC-REP-$id a photo that cannot be prepared is not added', (
        tester,
      ) async {
        final app = await openReport(tester);
        app.photos.problem = problem;
        await addPhoto(app);
        expect(find.text(text), findsOneWidget);
        await file(app, 'Torn seal');
        expect(
          app.backend.requests.where((r) => r.path == photosPath),
          isEmpty,
        );
      });
    }

    // A 409 says why (3 photos, or the hour is over); a 404 is refused.
    // Under the photos, the server's message for a 409 and the reference
    // (TC-REP-059, guide sections 1 and 6.2).
    for (final (id, status, code, message, tile, banner) in [
      (
        '034',
        409,
        'conflict',
        'The report has 3 photos already.',
        'No more photos: the report has 3, or its hour is over.',
        'The report has 3 photos already.',
      ),
      (
        '035',
        404,
        'not_found',
        'Report not found.',
        'This photo was refused.',
        'This photo was refused.',
      ),
    ]) {
      testWidgets('TC-REP-$id a refused photo ($status) is not offered '
          'again', (tester) async {
        final app = await openReport(
          tester,
          overrides: {
            'POST $photosPath': always(
              apiError(status, code, message: message, requestId: 'req-ph'),
            ),
          },
        );
        await addPhoto(app);
        await file(app, 'Torn seal');
        final failure = find.byKey(const Key('report.photoFailure'));
        expect(
          find.descendant(of: failure, matching: find.text(banner)),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: failure,
            matching: find.text('Reference: req-ph'),
          ),
          findsOneWidget,
        );
        expect(find.text(tile), findsWidgets);
        expect(find.text('Not sent.'), findsNothing);
        await app.tap(find.text(tile).first);
        expect(app.backend.sent('POST', photosPath), hasLength(1));
      });
    }

    // TC-REP-052 (guide 6.2): Done asks before leaving a photo that can be
    // sent again; Stay keeps the screen.
    testWidgets('TC-REP-052 Done asks while a photo is not sent', (
      tester,
    ) async {
      final app = await openReport(
        tester,
        overrides: {
          'POST $photosPath': always(apiError(500, 'internal_error')),
        },
      );
      await addPhoto(app);
      await file(app, 'Torn seal');
      expect(find.text('Not sent.'), findsOneWidget);
      await app.tap(find.byKey(const Key('report.done')));
      expect(find.text('Photos Not Sent'), findsOneWidget);
      await app.tapText('Stay');
      expect(find.byKey(const Key('report.done')), findsOneWidget);
      await app.tap(find.byKey(const Key('report.done')));
      await app.tap(find.byKey(const Key('report.leave')));
      expect(find.byKey(const Key('report.done')), findsNothing);
    });

    for (final (status, code, wait) in [
      (429, 'rate_limited', 30),
      (429, 'rate_limited', null),
      (500, 'internal_error', null),
    ]) {
      testWidgets('TC-REP-036 a photo answered $status '
          '(Retry-After: $wait) is sent again to the same report', (
        tester,
      ) async {
        var calls = 0;
        final app = await openReport(
          tester,
          overrides: {
            'POST $photosPath': (_) => calls++ == 0
                ? apiError(status, code, retryAfter: wait)
                : photoN(1),
          },
        );
        await addPhoto(app);
        await file(app, 'Torn seal');
        if (wait != null) {
          // TC-REP-054 (guide 1): a 429 counts down its Retry-After; a tap
          // before the end sends nothing. Without the header there is no
          // wait: the app never makes one up.
          expect(
            find.text('Too many attempts. Try again in 30 s.'),
            findsOneWidget,
          );
          await app.tap(find.byIcon(LucideIcons.refreshCw));
          expect(app.backend.sent('POST', photosPath), hasLength(1));
          await tester.pump(Duration(seconds: wait + 1));
          await tester.pumpAndSettle();
        }
        expect(find.text('Not sent.'), findsOneWidget);

        // The failed photo itself is tapped (TC-REP-006).
        await app.tap(find.byIcon(LucideIcons.refreshCw));
        expect(app.backend.sent('POST', photosPath), hasLength(2));
        expect(find.text('Photo 1'), findsOneWidget);
        expect(app.backend.sent('POST', 'incidents'), hasLength(1));
      });
    }

    testWidgets('TC-REP-057 the same photo twice takes one place', (
      tester,
    ) async {
      final app = await openReport(
        tester,
        // The same file again answers its n again (guide section 6.2).
        overrides: {'POST $photosPath': always(photoN(1))},
      );
      await addPhoto(app);
      await addPhoto(app);
      await file(app, 'Torn seal');
      await app.tester.pumpAndSettle();
      expect(app.backend.sent('POST', photosPath), hasLength(2));
      expect(find.text('Photo 1'), findsOneWidget);
      expect(find.text('That photo is already on the report.'), findsOneWidget);
      expect(find.byKey(const Key('report.addPhoto')), findsOneWidget);
    });

    testWidgets('TC-REP-038 a photo added after filing is sent at once', (
      tester,
    ) async {
      var n = 0;
      final app = await openReport(
        tester,
        overrides: {'POST $photosPath': (_) => photoN(++n)},
      );
      await addPhoto(app);
      await file(app, 'Torn seal');
      expect(find.text('Photo 1'), findsOneWidget);

      await addPhoto(app);
      expect(app.backend.sent('POST', photosPath), hasLength(2));
      expect(find.text('Photo 2'), findsOneWidget);
      expect(app.backend.sent('POST', 'incidents'), hasLength(1));
    });

    testWidgets('TC-REP-039 a cancelled picker adds nothing', (tester) async {
      final app = await openReport(tester);
      app.photos.cancel = true;
      await addPhoto(app);
      await file(app, 'Torn seal');
      expect(app.backend.sent('POST', photosPath), isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  group('My Reports', () {
    Map<String, Object?> report(
      int id, {
      String note = 'Seal is cut',
      int photos = 2,
      String? checkRef = 'MA-2026-000123',
      bool retailUser = true,
    }) => {
      'id': id,
      'at': '2026-10-28T10:04:37.512+00:00',
      'note': note,
      'photos': photos,
      'check_ref': checkRef,
      'retail_user': retailUser ? {'id': '9d2e', 'name': 'Rahim Store'} : null,
    };

    ScriptedAnswer reports(List<Map<String, Object?>> list, {String? next}) =>
        ok({'reports': list, 'next_cursor': next});

    Future<FlowApp> openMyReports(
      WidgetTester tester,
      Answer answer,
    ) async {
      final app = await startApp(tester, overrides: {'GET incidents': answer});
      await tester.scrollUntilVisible(
        find.byKey(const Key('verify.tool.myReports')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await app.tap(find.byKey(const Key('verify.tool.myReports')));
      return app;
    }

    testWidgets('TC-REP-042 the next page; TC-REP-046 only limit and '
        'cursor', (tester) async {
      final app = await openMyReports(
        tester,
        (r) => r.queryParameters['cursor'] == null
            ? reports([report(1042)], next: 'c1')
            : reports([report(1041)]),
      );
      final sent = app.backend.sent('GET', 'incidents');
      expect(sent, hasLength(2));
      expect(sent.first.queryParameters.keys.toSet(), {'limit'});
      expect(sent.last.queryParameters, {'limit': 50, 'cursor': 'c1'});
      expect(find.textContaining('1042'), findsWidgets);
      expect(find.textContaining('1041'), findsWidgets);
    });

    testWidgets('TC-REP-043 no reports yet', (tester) async {
      await openMyReports(tester, always(reports([])));
      expect(find.text('You have not filed any report yet.'), findsOneWidget);
    });

    testWidgets('TC-REP-044 a first-page error, then Try again', (
      tester,
    ) async {
      var calls = 0;
      final app = await openMyReports(
        tester,
        (_) => calls++ == 0
            ? apiError(500, 'internal_error', requestId: 'req-m')
            : reports([report(1042)]),
      );
      expect(find.text(general), findsOneWidget);
      expect(find.textContaining('req-m'), findsOneWidget);
      await app.tapText('Try Again');
      expect(find.textContaining('1042'), findsWidgets);
    });

    testWidgets('TC-REP-045 a report with nothing linked', (tester) async {
      await openMyReports(
        tester,
        always(
          reports([report(1043, photos: 0, checkRef: null, retailUser: false)]),
        ),
      );
      expect(find.text('No photos'), findsOneWidget);
      expect(find.textContaining('Rahim Store'), findsNothing);
      expect(find.textContaining('null'), findsNothing);
    });

    testWidgets('TC-REP-047 a 1 000-character note fits', (tester) async {
      await openMyReports(
        tester,
        always(reports([report(1044, note: 'Torn seal ' * 100)])),
      );
      expect(tester.takeException(), isNull);
      expect(find.textContaining('1044'), findsWidgets);
    });
  });

  // TC-REP-064, TC-REP-065 (UI audit 2026-11-22, 8.1; guide §6.2: "keep it and
  // send it again"): Back asks what Done asks, and the screen cannot be left
  // while the report is filing, so a filed report always goes on to its photos.
  group('Back on Report incident', () {
    Future<void> scrollToSubmit(FlowApp app) async {
      final list = reportList(app.tester);
      final button = find.byKey(const Key('report.submit'));
      for (var i = 0; i < 10 && button.evaluate().isEmpty; i++) {
        final position = app.tester.state<ScrollableState>(list).position;
        position.jumpTo(position.maxScrollExtent);
        await app.tester.pumpAndSettle();
      }
    }

    testWidgets('TC-REP-064 Back while filing does nothing; the report is '
        'filed and its photo sent', (tester) async {
      final app = await openReport(
        tester,
        overrides: {
          'POST incidents': slow(
            (_) async => FakeBackend.example(201, 'File a report', '201 Filed'),
          ),
          'POST $photosPath': always(photoN(1)),
        },
      );
      await addPhoto(app);
      await app.enter(const Key('report.note'), 'Torn seal');
      await scrollToSubmit(app);
      await tester.tap(find.byKey(const Key('report.submit')));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('report.note')), findsOneWidget);

      await tester.pumpAndSettle();
      expect(app.backend.sent('POST', 'incidents'), hasLength(1));
      expect(app.backend.sent('POST', photosPath), hasLength(1));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('report.done')), findsOneWidget);
    });

    testWidgets('TC-REP-065 Back asks while a photo is not sent, as Done '
        'does', (tester) async {
      final app = await openReport(
        tester,
        overrides: {
          'POST $photosPath': always(apiError(500, 'internal_error')),
        },
      );
      await addPhoto(app);
      await file(app, 'Torn seal');
      expect(find.text('Not sent.'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Photos Not Sent'), findsOneWidget);
      await app.tapText('Stay');
      expect(find.byKey(const Key('report.done')), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await app.tap(find.byKey(const Key('report.leave')));
      expect(find.byKey(const Key('report.done')), findsNothing);
    });

    testWidgets('TC-REP-065 Back with nothing waiting leaves at once', (
      tester,
    ) async {
      final app = await openReport(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('report.note')), findsNothing);
      expect(find.text('Photos Not Sent'), findsNothing);
      expect(app.backend.sent('POST', 'incidents'), isEmpty);
    });

    // TC-REP-069 (emulator run, finding F-5): Back on a report not filed
    // yet, with something entered, asks before dropping it; Stay keeps it
    // all, Leave leaves. Nothing is ever sent by Back.
    group('TC-REP-069 Back on a report not filed asks first', () {
      const title = 'Leave This Report?';

      testWidgets('a note: Stay keeps it, Leave leaves', (tester) async {
        final app = await openReport(tester);
        await app.enter(const Key('report.note'), 'Torn seal');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text(title), findsOneWidget);
        expect(
          find.text(
            'What you entered here is not kept: the note, photos, and '
            'choices.',
          ),
          findsOneWidget,
        );
        await app.tapText('Stay');
        expect(find.text(title), findsNothing);
        expect(find.text('Torn seal'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await app.tap(find.byKey(const Key('report.leave')));
        expect(find.byKey(const Key('report.note')), findsNothing);
        expect(app.backend.sent('POST', 'incidents'), isEmpty);
      });

      testWidgets("the app bar's back arrow asks too", (tester) async {
        final app = await openReport(tester);
        await app.enter(const Key('report.note'), 'Torn seal');
        await app.tap(find.byType(BackButton));
        expect(find.text(title), findsOneWidget);
      });

      testWidgets('spaces only: nothing entered, leaves at once', (
        tester,
      ) async {
        final app = await openReport(tester);
        await app.enter(const Key('report.note'), '   ');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text(title), findsNothing);
        expect(find.byKey(const Key('report.note')), findsNothing);
      });

      testWidgets('a photo only, not filed: this question, not the photo '
          'one', (tester) async {
        final app = await openReport(tester);
        await addPhoto(app);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text(title), findsOneWidget);
        expect(find.text('Photos Not Sent'), findsNothing);
        expect(app.backend.sent('POST', photosPath), isEmpty);
      });

      testWidgets('filed, its photo sent: Back leaves at once', (
        tester,
      ) async {
        final app = await openReport(
          tester,
          overrides: {'POST $photosPath': always(photoN(1))},
        );
        await addPhoto(app);
        await file(app, 'Torn seal');
        expect(find.byKey(const Key('report.done')), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text(title), findsNothing);
        expect(find.byKey(const Key('report.done')), findsNothing);
      });
    });
  });

  // TC-UI-257: a tap on a photo opens it large in a dialog, with its state
  // and only the actions it has (the user's decision of 2026-12-03,
  // final.md §19 N24, step R1).
  group('TC-UI-257 the photo preview', () {
    final preview = find.byKey(const Key('photo.preview'));
    final retry = find.byKey(const Key('photo.retry'));
    final remove = find.byKey(const Key('photo.remove'));

    /// Opens the first photo: a tap at its corner, away from the tile's
    /// own button in the middle.
    Future<void> open(FlowApp app) async {
      final tile = find.byKey(const Key('report.photo.0'));
      await app.tester.ensureVisible(tile);
      await app.tester.pumpAndSettle();
      await app.tester.tapAt(
        app.tester.getTopLeft(tile) + const Offset(12, 12),
      );
      await app.tester.pumpAndSettle();
      expect(preview, findsOneWidget);
    }

    void expectFrame(WidgetTester tester, String state) {
      expect(
        find.ancestor(of: preview, matching: find.byType(AppDialog)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(AppDialog),
          matching: find.text('Photo 1'),
        ),
        findsOneWidget,
      );
      final image = find.descendant(
        of: preview,
        matching: find.byType(Image),
      );
      expect(image, findsOneWidget);
      expect(tester.widget<Image>(image).fit, BoxFit.contain);
      // Decoded at the frame's width, never the 2048 px photo (P-87).
      final provider = tester.widget<Image>(image).image;
      expect(provider, isA<ResizeImage>());
      final frame = tester.getSize(
        find.byKey(const Key('photo.preview.frame')),
      );
      expect(
        (provider as ResizeImage).width,
        (frame.width * tester.view.devicePixelRatio).round(),
      );
      expect(
        frame.height,
        lessThanOrEqualTo(
          0.6 * tester.view.physicalSize.height / tester.view.devicePixelRatio,
        ),
      );
      expect(
        find.descendant(of: preview, matching: find.byType(InteractiveViewer)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: preview, matching: find.text(state)),
        findsOneWidget,
      );
    }

    testWidgets('waiting: the photo, "sent when filed", Remove', (
      tester,
    ) async {
      final app = await openReport(tester);
      await addPhoto(app);
      await open(app);
      expectFrame(tester, 'Sent when the report is filed.');
      expect(retry, findsNothing);
      await app.tap(remove);
      expect(preview, findsNothing);
      expect(find.byKey(const Key('report.photo.0')), findsNothing);
    });

    testWidgets('sent: its number on the report, no action', (tester) async {
      final app = await openReport(
        tester,
        overrides: {'POST $photosPath': always(photoN(1))},
      );
      await addPhoto(app);
      await file(app, 'Torn seal');
      await open(app);
      expectFrame(tester, 'Sent as photo 1 of the report.');
      expect(retry, findsNothing);
      expect(remove, findsNothing);
      await app.tap(find.byKey(const Key('dialog.close')));
      expect(preview, findsNothing);
      expect(find.byKey(const Key('report.photo.0')), findsOneWidget);
    });

    testWidgets('not sent: why, Remove and Send Again', (tester) async {
      final app = await openReport(
        tester,
        overrides: {
          'POST $photosPath': always(apiError(500, 'internal_error')),
        },
      );
      await addPhoto(app);
      await file(app, 'Torn seal');
      await open(app);
      expectFrame(tester, general);
      expect(remove, findsOneWidget);
      await app.tap(retry);
      // Sent again from the dialog, which stays open with the answer.
      expect(app.backend.sent('POST', photosPath), hasLength(2));
      expect(preview, findsOneWidget);
      expect(
        find.descendant(of: preview, matching: find.text(general)),
        findsOneWidget,
      );
    });

    testWidgets('refused: the reason, Remove only', (tester) async {
      final app = await openReport(
        tester,
        overrides: {
          'POST $photosPath': always(
            apiError(
              409,
              'conflict',
              message:
                  'The report has 3 photos '
                  'already.',
            ),
          ),
        },
      );
      await addPhoto(app);
      await file(app, 'Torn seal');
      await open(app);
      expectFrame(tester, 'The report has 3 photos already.');
      expect(retry, findsNothing);
      expect(remove, findsOneWidget);
    });
  });
}
