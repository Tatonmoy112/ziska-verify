import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/features/history/presentation/widgets/check_tile.dart';

import '../fakes/roles.dart';
import '../fakes/scripted_adapter.dart';
import 'harness.dart';

/// Flow tests: History edge, worst, and failure cases
/// (docs/test-cases/06-history.md, TC-HIST-015 and later). Query building
/// and paging races are unit and BLoC tests.
void main() {
  const general = 'Something went wrong. Try again.';
  const refusedTitle = 'Not a Serial or a Reference Number';
  const refusedBody =
      'Type a whole serial (digits only) or a whole reference number, such '
      'as MA-2026-000123.';

  Map<String, Object?> check(
    String ref, {
    String result = 'valid',
    List<String> reasons = const [],
    String? serial = '1000001',
    String? product = 'Paracetamol 500',
    String? batch = 'B-1042',
    String official = 'Asha Rao',
  }) => {
    'ref': ref,
    'at': '2026-10-28T10:02:11Z',
    'way': 'qr',
    'result': result,
    'reasons': reasons,
    'serial': serial,
    'product': product,
    'batch': batch,
    'official': official,
  };

  ScriptedAnswer page(
    List<Map<String, Object?>> checks, {
    Map<String, Object?>? totals,
    String? next,
  }) => ok({'checks': checks, 'totals': totals, 'next_cursor': next});

  const totals = {
    'total': 120,
    'valid': 80,
    'warning': 30,
    'not_found': 9,
    'unassigned': 1,
  };

  Future<FlowApp> openHistory(
    WidgetTester tester, {
    Map<String, dynamic>? profile,
    Map<String, Answer> overrides = const {},
  }) async {
    final app = await startApp(tester, profile: profile, overrides: overrides);
    await app.tap(tab('History'));
    return app;
  }

  List<Map<String, dynamic>> checksSent(FlowApp app) => [
    for (final r in app.backend.sent('GET', 'checks')) r.queryParameters,
  ];

  /// Opens Filters → Choose dates, types [start] and [end] (MM/DD/YYYY),
  /// and confirms. Returns whether the picker closed.
  Future<bool> pickDates(
    FlowApp app,
    WidgetTester tester,
    String start,
    String end,
  ) async {
    // The test font draws every glyph a full square: Flutter's own picker
    // header needs a wider screen here than on a phone.
    tester.view.devicePixelRatio = 1;
    await tester.pumpAndSettle();
    await app.tap(find.byKey(const Key('history.filters')));
    await app.tapText('Choose Dates');
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    final fields = find.descendant(
      of: find.byType(DateRangePickerDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), start);
    await tester.enterText(fields.at(1), end);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    return find.byType(DateRangePickerDialog).evaluate().isEmpty;
  }

  group('Dates (Dhaka calendar)', () {
    // 2026-11-10 06:00 in Dhaka.
    final now = DateTime.utc(2026, 11, 10);

    testWidgets('TC-HIST-015 a range ending before it starts is refused', (
      tester,
    ) async {
      await withClock(Clock.fixed(now), () async {
        final app = await openHistory(tester);
        final closed = await pickDates(app, tester, '10/28/2026', '10/01/2026');
        expect(closed, isFalse);
        expect(find.text('Invalid range.'), findsOneWidget);
        for (final q in checksSent(app)) {
          expect(q.containsKey('from'), isFalse);
        }
      });
    });

    testWidgets('TC-HIST-016 a one-day range; TC-HIST-017 YYYY-MM-DD', (
      tester,
    ) async {
      await withClock(Clock.fixed(now), () async {
        var app = await openHistory(tester);
        expect(
          await pickDates(app, tester, '10/28/2026', '10/28/2026'),
          isTrue,
        );
        await app.tapText('Apply');
        // Whole UTC days (guide §5): the Dhaka 28th starts at 18:00
        // UTC on the 27th, so the 27th and 28th are asked (TC-HIST-051).
        expect(checksSent(app).last['from'], '2026-10-27');
        expect(checksSent(app).last['to'], '2026-10-28');

        app = await openHistory(tester);
        expect(
          await pickDates(app, tester, '10/01/2026', '10/28/2026'),
          isTrue,
        );
        await app.tapText('Apply');
        expect(checksSent(app).last['from'], '2026-09-30');
        expect(checksSent(app).last['to'], '2026-10-28');
      });
    });

    testWidgets('TC-HIST-018 "today" is the Dhaka date', (tester) async {
      // 20:00 UTC on 9 Nov is already 02:00 on 10 Nov in Dhaka.
      await withClock(Clock.fixed(DateTime.utc(2026, 11, 9, 20)), () async {
        final app = await openHistory(tester);
        expect(
          await pickDates(app, tester, '11/10/2026', '11/10/2026'),
          isTrue,
        );
        await app.tapText('Apply');
        expect(checksSent(app).last['to'], '2026-11-10');
      });
    });
  });

  testWidgets('TC-HIST-023 no match for the filters', (tester) async {
    final app = await openHistory(
      tester,
      overrides: {
        // Invalid's three lists, each empty.
        'GET checks': (r) => r.queryParameters['result'] != null
            ? page([])
            : FakeBackend.example(200, 'History of checks', '200 First page'),
      },
    );
    await app.tap(find.byKey(const Key('history.chip.invalid')));
    expect(find.text('No Checks'), findsOneWidget);
    expect(find.text('No check matches these filters.'), findsOneWidget);
  });

  // Audit (§14.2): a new official has no checks; there is no filter to blame.
  testWidgets('TC-HIST-049 no checks yet, without filters', (tester) async {
    await openHistory(tester, overrides: {'GET checks': (r) => page([])});
    expect(find.text('No Checks'), findsOneWidget);
    expect(
      find.text('Your checks appear here after your first check.'),
      findsOneWidget,
    );
    expect(find.text('No check matches these filters.'), findsNothing);
  });

  testWidgets('TC-HIST-025 a 1-character search waits, then sends once', (
    tester,
  ) async {
    final app = await openHistory(tester);
    final before = app.backend.sent('GET', 'checks').length;
    await tester.enterText(find.byKey(const Key('history.search')), '1');
    await tester.pump(const Duration(milliseconds: 300));
    expect(app.backend.sent('GET', 'checks'), hasLength(before));
    await app.settleAfter(const Duration(milliseconds: 200));
    final searched = checksSent(
      app,
    ).where((q) => q['search'] == '1' && q['cursor'] == null);
    expect(searched, hasLength(1));
  });

  // TC-HIST-026: a serial is up to 64 characters (guide §4, "Reading a
  // serial"); a longer one is not sent (finding F-4). A search the server
  // still answers 400 shows the general error with its reference.
  testWidgets('TC-HIST-026 a very long search: not sent; a 400 still shown', (
    tester,
  ) async {
    final app = await openHistory(
      tester,
      overrides: {
        'GET checks': (r) => r.queryParameters['search'] != null
            ? apiError(400, 'validation_failed', requestId: 'req-long')
            : FakeBackend.example(200, 'History of checks', '200 First page'),
      },
    );
    await app.enter(const Key('history.search'), '9' * 200);
    await app.settleAfter(const Duration(milliseconds: 500));
    expect(checksSent(app).where((q) => q['search'] != null), isEmpty);
    expect(find.text(refusedTitle), findsOneWidget);

    await app.enter(const Key('history.search'), '9' * 64);
    await app.settleAfter(const Duration(milliseconds: 500));
    expect(checksSent(app).last['search'], '9' * 64);
    expect(find.text(general), findsOneWidget);
    expect(find.textContaining('req-long'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // TC-HIST-057 (emulator run, finding F-4): the search is "a serial or a
  // reference number" (guide §5); anything else answers 400. It is not
  // sent: the list says what to type, and the whole value then works.
  group('TC-HIST-057 a search that is not a serial or a reference', () {
    testWidgets('part of a reference: not sent; the list says what to type', (
      tester,
    ) async {
      final app = await openHistory(tester);
      final before = checksSent(app).length;
      await app.enter(const Key('history.search'), 'MA-2026');
      await app.settleAfter(const Duration(milliseconds: 500));
      expect(checksSent(app), hasLength(before));
      expect(find.text(refusedTitle), findsOneWidget);
      expect(find.text(refusedBody), findsOneWidget);
      expect(find.text(general), findsNothing);

      await app.enter(const Key('history.search'), 'ma-2026-000124');
      await app.settleAfter(const Duration(milliseconds: 500));
      expect(checksSent(app).last['search'], 'MA-2026-000124');
      expect(find.text(refusedTitle), findsNothing);
    });

    testWidgets('a filter or a refresh does not send it either', (
      tester,
    ) async {
      final app = await openHistory(tester);
      await app.enter(const Key('history.search'), 'abc');
      await app.settleAfter(const Duration(milliseconds: 500));
      final before = checksSent(app).length;
      await app.tap(find.byKey(const Key('history.chip.genuine')));
      await tester.fling(
        find.text(refusedTitle),
        const Offset(0, 400),
        1000,
      );
      await app.settleAfter(const Duration(milliseconds: 500));
      expect(checksSent(app), hasLength(before));
      expect(find.text(refusedTitle), findsOneWidget);
    });

    testWidgets('Bangla digits are sent as 0-9', (tester) async {
      final app = await openHistory(tester);
      await app.enter(const Key('history.search'), '১০০০০০১');
      await app.settleAfter(const Duration(milliseconds: 500));
      expect(checksSent(app).last['search'], '1000001');
    });

    testWidgets('cleared: the whole list again', (tester) async {
      final app = await openHistory(tester);
      await app.enter(const Key('history.search'), 'MA-2026');
      await app.settleAfter(const Duration(milliseconds: 500));
      await app.tap(find.byTooltip('Clear the search'));
      await app.settleAfter(const Duration(milliseconds: 500));
      expect(find.text(refusedTitle), findsNothing);
      expect(checksSent(app).last.containsKey('search'), isFalse);
    });
  });

  testWidgets('TC-HIST-032 a rate-limited next page counts down and waits', (
    tester,
  ) async {
    final app = await openHistory(
      tester,
      overrides: {
        'GET checks': (r) => r.queryParameters['cursor'] == null
            ? FakeBackend.example(200, 'History of checks', '200 First page')
            : apiError(429, 'rate_limited', retryAfter: 10),
      },
    );
    expect(find.text('1000001'), findsOneWidget);
    final pageRequests = checksSent(app).where((q) => q['cursor'] != null);
    expect(pageRequests, hasLength(1));
    expect(find.text('Too many attempts. Try again in 10 s.'), findsOneWidget);

    // Retry during the countdown sends nothing; nothing is retried by itself.
    await app.tap(find.textContaining('Try Again in'));
    await tester.pump(const Duration(seconds: 5));
    expect(checksSent(app).where((q) => q['cursor'] != null), hasLength(1));

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    await app.tapText('Try Again');
    final retried = checksSent(app).where((q) => q['cursor'] != null);
    expect(retried, hasLength(2));
    expect(retried.last['cursor'], '3255');
  });

  testWidgets('TC-HIST-036 totals missing: rows without a totals line', (
    tester,
  ) async {
    await openHistory(
      tester,
      overrides: {
        'GET checks': always(page([check('MA-2026-000301')])),
      },
    );
    expect(find.text('1000001'), findsOneWidget);
    expect(find.textContaining(' checks · '), findsNothing);
  });

  // Guide section 5: "A full page always gives a cursor, so the page
  // after it may be empty" (test-server integration, step 5).
  testWidgets('TC-HIST-050 a cursor, then an empty last page: the list '
      'ends, no error', (tester) async {
    final app = await openHistory(
      tester,
      overrides: {
        'GET checks': (r) => r.queryParameters['cursor'] == null
            ? page(
                [
                  check('MA-2026-000401'),
                  check('MA-2026-000402', serial: '1000002'),
                ],
                totals: totals,
                next: 'c-2',
              )
            : page([]),
      },
    );
    await tester.pumpAndSettle();
    final sent = app.backend.sent('GET', 'checks');
    expect(sent, hasLength(2));
    expect(sent.last.queryParameters['cursor'], 'c-2');
    expect(find.text('1000001'), findsOneWidget);
    expect(find.text('1000002'), findsOneWidget);
    expect(find.text(general), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    // Nothing more is asked for.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(app.backend.sent('GET', 'checks'), hasLength(2));
  });

  testWidgets('TC-HIST-037 a first-page error, then Try again', (
    tester,
  ) async {
    var calls = 0;
    final app = await openHistory(
      tester,
      overrides: {
        'GET checks': (_) => calls++ == 0
            ? apiError(500, 'internal_error', requestId: 'req-h')
            : page([check('MA-2026-000302')], totals: totals),
      },
    );
    expect(find.text(general), findsOneWidget);
    expect(find.textContaining('req-h'), findsOneWidget);
    await app.tapText('Try Again');
    expect(find.text('1000001'), findsOneWidget);
  });

  testWidgets('TC-HIST-038 History offline', (tester) async {
    var online = false;
    final app = await openHistory(
      tester,
      overrides: {
        'GET checks': (r) =>
            online ? page([check('MA-2026-000303')]) : offline()(r),
      },
    );
    expect(
      find.text('No connection. Check the internet and try again.'),
      findsOneWidget,
    );
    online = true;
    await app.tapText('Try Again');
    expect(find.text('1000001'), findsOneWidget);
  });

  testWidgets('TC-HIST-039 rows without serial, product, or batch', (
    tester,
  ) async {
    await openHistory(
      tester,
      overrides: {
        'GET checks': always(
          page([
            check(
              'MA-2026-000304',
              result: 'not_found',
              serial: null,
              product: null,
              batch: null,
            ),
            check(
              'MA-2026-000305',
              result: 'unassigned',
              product: null,
              batch: null,
            ),
          ]),
        ),
      },
    );
    expect(find.text('MA-2026-000304'), findsWidgets);
    expect(find.textContaining('null'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TC-HIST-040 a warning row is Invalid, no reason shown', (
    tester,
  ) async {
    await openHistory(
      tester,
      overrides: {
        'GET checks': always(
          page([
            check(
              'MA-2026-000306',
              result: 'warning',
              reasons: ['recalled', 'expired'],
            ),
          ]),
        ),
      },
    );
    expect(
      find.descendant(
        of: find.byType(CheckTile),
        matching: find.text('Invalid'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Batch recalled'), findsNothing);
    expect(find.textContaining('Expired'), findsNothing);
  });

  testWidgets('TC-HIST-045 no history left after logout', (tester) async {
    var who = 'R1';
    final app = await openHistory(
      tester,
      profile: Roles.supervisor,
      overrides: {
        'GET checks': (_) => page([
          check('MA-$who-0001', serial: who == 'R1' ? '7000001' : '8000001'),
        ]),
      },
    );
    expect(find.text('7000001'), findsOneWidget);

    await app.tap(tab('Profile'));
    await app.tap(find.byKey(const Key('profile.logout')));
    await app.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Log Out'),
      ),
    );
    who = 'R2';
    app.backend.profile = Roles.fieldInspector;
    await logInWithCode(app);
    await app.tap(tab('History'));

    expect(find.text('8000001'), findsOneWidget);
    expect(find.text('7000001'), findsNothing);
    expect(find.textContaining('MA-R1'), findsNothing);
  });

  testWidgets('TC-HIST-046 nothing is kept on the phone', (tester) async {
    final first = await openHistory(tester);
    expect(find.text('1000001'), findsOneWidget);

    await startApp(
      tester,
      storage: first.storage,
      overrides: {'GET checks': offline()},
    );
    await tester.tap(tab('History'));
    await tester.pumpAndSettle();
    expect(find.text('1000001'), findsNothing);
    expect(find.text('Try Again'), findsOneWidget);
  });

  // TC-HIST-064, -065 (the user's decision of 2026-11-29, final.md §13.4):
  // History shows Genuine or Invalid; its chips are All, Genuine and
  // Invalid; the Invalid list is the backend's three lists merged.
  /// A phone tall enough for every row of these lists to be built.
  void tall(WidgetTester tester) {
    tester.view
      ..physicalSize = const Size(390, 3000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('TC-HIST-064 each row Genuine or Invalid, with its city', (
    tester,
  ) async {
    await openHistory(
      tester,
      overrides: {
        'GET checks': always(
          page([
            {...check('MA-2026-000301'), 'city': 'Dhaka'},
            {
              ...check(
                'MA-2026-000302',
                result: 'warning',
                reasons: ['recalled', 'expired'],
              ),
              'city': null,
            },
            {
              ...check(
                'MA-2026-000303',
                result: 'not_found',
                serial: null,
                product: null,
                batch: null,
              ),
              'city': 'Chattogram',
            },
            {
              ...check(
                'MA-2026-000304',
                result: 'warning',
                reasons: ['checked_before'],
              ),
              'city': 'Dhaka',
            },
          ], totals: totals),
        ),
      },
    );
    tall(tester);
    await tester.pumpAndSettle();
    String textOf(String ref, String key) => tester
        .widget<Text>(
          find.descendant(
            of: find.ancestor(
              of: find.text(ref),
              matching: find.byType(CheckTile),
            ),
            matching: find.byKey(Key(key)),
          ),
        )
        .data!;
    final badges = {
      for (final ref in [
        'MA-2026-000301',
        'MA-2026-000302',
        'MA-2026-000303',
        'MA-2026-000304',
      ])
        ref: [
          for (final t in tester.widgetList<Text>(
            find.descendant(
              of: find.ancestor(
                of: find.text(ref),
                matching: find.byType(CheckTile),
              ),
              matching: find.byType(Text),
            ),
          ))
            ?t.data,
        ],
    };
    expect(
      badges['MA-2026-000301'],
      containsAll(['Genuine', 'Genuine Product']),
    );
    expect(
      badges['MA-2026-000302'],
      containsAll(['Invalid', 'Invalid Product']),
    );
    expect(
      badges['MA-2026-000303'],
      containsAll(['Invalid', 'Invalid Product']),
    );
    // An older repeat (`checked_before` alone) is Genuine.
    expect(
      badges['MA-2026-000304'],
      containsAll(['Genuine', 'Genuine Product']),
    );
    // No reasons, no amber.
    expect(find.textContaining('recalled'), findsNothing);
    expect(find.textContaining('Expired'), findsNothing);
    expect(textOf('MA-2026-000301', 'checkTile.city'), 'Dhaka');
    expect(textOf('MA-2026-000302', 'checkTile.city'), 'Location unknown');
    expect(textOf('MA-2026-000303', 'checkTile.city'), 'Chattogram');
  });

  testWidgets('TC-HIST-065 chips: All, Genuine, Invalid; Invalid is the '
      'three lists, newest first', (tester) async {
    Map<String, Object?> row(String ref, String result, String at) => {
      ...check(
        ref,
        result: result,
        reasons: result == 'warning' ? ['expired'] : const [],
      ),
      'at': at,
      'city': 'Dhaka',
    };
    final app = await openHistory(
      tester,
      overrides: {
        'GET checks': (r) async {
          final q = r.queryParameters;
          final cursor = q['cursor'] as String?;
          return switch (q['result']) {
            null => page([
              row('MA-ALL-1', 'valid', '2026-11-28T10:00:00Z'),
            ], totals: totals),
            'valid' => page([row('MA-G-1', 'valid', '2026-11-28T10:00:00Z')]),
            'warning' =>
              cursor == null
                  ? page([
                      row('MA-W-1', 'warning', '2026-11-28T09:00:00Z'),
                    ], next: 'w2')
                  : page([row('MA-W-2', 'warning', '2026-11-28T03:00:00Z')]),
            'not_found' => page([
              row('MA-N-1', 'not_found', '2026-11-28T08:00:00Z'),
              row('MA-N-2', 'not_found', '2026-11-28T04:00:00Z'),
            ]),
            'unassigned' => page([]),
            _ => page([]),
          };
        },
      },
    );
    tall(tester);
    await tester.pumpAndSettle();
    expect(historyChipCount(tester, 'all'), 120);
    expect(historyChipCount(tester, 'genuine'), 80);
    // Invalid = warning + not found + not in a batch: 30 + 9 + 1.
    expect(historyChipCount(tester, 'invalid'), 40);
    for (final gone in ['valid', 'warning', 'not_found', 'unassigned']) {
      expect(find.byKey(Key('history.chip.$gone')), findsNothing);
    }

    await app.tap(find.byKey(const Key('history.chip.genuine')));
    expect(checksSent(app).last['result'], 'valid');
    expect(find.text('MA-G-1'), findsOneWidget);

    await app.tap(find.byKey(const Key('history.chip.invalid')));
    final asked = {
      for (final q in checksSent(app))
        if (q['result'] case final String r when r != 'valid') r,
    };
    expect(asked, {'warning', 'not_found', 'unassigned'});
    // One list, newest first, across the warning list's two pages.
    final refs = [
      for (final t in tester.widgetList<Text>(
        find.byKey(const Key('checkTile.ref')),
      ))
        t.data,
    ];
    expect(refs, ['MA-W-1', 'MA-N-1', 'MA-N-2', 'MA-W-2']);
    expect(find.text('MA-G-1'), findsNothing);
    // The chips still count every result.
    expect(historyChipCount(tester, 'invalid'), 40);
  });
}
