import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/features/verification/presentation/screens/lookup_result_screen.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/item_details_card.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/product_picture_card.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/verification_result_card.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';

import '../fakes/roles.dart';
import 'harness.dart';

/// Flow tests: the result screen without an item (final.md
/// §13.1, decision 49): what was entered, hints, and the actions
/// (docs/test-cases/04-lookup.md, TC-LOOK-094, -096 … -101).
void main() {
  const notFound = {
    'ref': 'MA-2026-000999',
    'result': 'not_found',
    'at': '2026-11-25T03:14:09Z',
    'city': 'Dhaka',
  };

  Map<String, Object?> formats({
    int maxDigits = 19,
    List<int> hidden = const [12],
  }) => {
    'hidden_code': [
      for (final n in hidden) {'length': n, 'characters': '0123456789'},
    ],
    'serial': {'max_digits': maxDigits},
    'qr': {'length': 12, 'characters': 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'},
  };

  Future<FlowApp> lookUp(
    WidgetTester tester, {
    String way = 'serial',
    String value = '1000999',
    Map<String, Object?> answer = notFound,
    Map<String, dynamic>? profile,
    Map<String, Answer> overrides = const {},
  }) async {
    final app = await startApp(
      tester,
      profile: profile,
      overrides: {'POST lookups': always(ok(answer)), ...overrides},
    );
    await app.enter(const Key('verify.input'), value);
    await app.tap(find.byKey(const Key('verify.submit')));
    return app;
  }

  Finder row(String label) => find.text(label);

  testWidgets('TC-LOOK-089 every path opens the same result screen', (
    tester,
  ) async {
    /// The genuine result screen: the top card, the details, the picture.
    Future<void> expectGenuineScreen(String path) async {
      expect(find.byType(LookupResultScreen), findsOneWidget, reason: path);
      expect(find.byType(VerificationResultCard), findsOneWidget);
      expect(find.byType(ItemDetailsCard), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byType(ProductPictureCard),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.byType(ProductPictureCard), findsOneWidget, reason: path);
    }

    // Typed.
    var app = await startApp(tester);
    await app.enter(const Key('verify.input'), '1000001');
    await app.tap(find.byKey(const Key('verify.submit')));
    await expectGenuineScreen('typed');

    // Scanned.
    app = await startApp(tester);
    app.scanner.scan('https://www.ziskaverify.com/q/Q8F2KD91XA7M');
    await tester.pumpAndSettle();
    await expectGenuineScreen('scanned');

    // A serial-stack row uses the same full result screen.
    app = await startApp(tester);
    await app.tap(find.byKey(const Key('verify.tool.serials')));
    await app.enter(const Key('serials.input'), '1000001,1000002,1000003');
    await app.tap(find.byKey(const Key('serials.submit')));
    await app.tap(find.text('1000001').first);
    await expectGenuineScreen('serial-stack row');
  });

  testWidgets('TC-LOOK-094 not found: what you entered', (tester) async {
    await lookUp(tester);
    expect(find.text('WHAT YOU ENTERED'), findsOneWidget);
    expect(row('Serial'), findsOneWidget);
    expect(find.text('1000999'), findsOneWidget);
    // The check's time is the top card's (backend DEC-431), not a row here.
    expect(row('Checked at'), findsNothing);
    expect(row('Result'), findsOneWidget);
    // "Not found" as the title and as the result row, in red.
    final result = find.descendant(
      of: find.ancestor(of: row('Result'), matching: find.byType(Row)).first,
      matching: find.text('Not found'),
    );
    expect(result, findsOneWidget);
    expect(
      (tester
                  .widget<RichText>(
                    find.descendant(
                      of: result,
                      matching: find.byType(RichText),
                    ),
                  )
                  .text
              as TextSpan)
          .style!
          .color,
      AppColors.danger,
    );
    // The reference in the top card and in the rows.
    expect(find.text('MA-2026-000999'), findsNWidgets(2));
  });

  testWidgets('TC-LOOK-096 hints from the formats', (tester) async {
    await lookUp(
      tester,
      overrides: {
        'GET formats': always(ok(formats(maxDigits: 10, hidden: [16, 12]))),
      },
    );
    await tester.scrollUntilVisible(
      find.text('HINTS'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.text('A serial has digits only, up to 10 digits.'),
      findsOneWidget,
    );
    expect(find.text('A hidden code has 12 or 16 characters.'), findsNothing);
    expect(
      find.text('Scratch the panel off fully before typing the hidden code.'),
      findsNothing,
    );
    // No fixed lengths from the Figma (backend D41).
    expect(find.textContaining('7 digits'), findsNothing);
  });

  testWidgets('TC-LOOK-097 the QR hint only when not scanned', (
    tester,
  ) async {
    const qrHint = 'Scan the QR code instead of typing.';
    await lookUp(tester);
    await tester.scrollUntilVisible(
      find.text(qrHint),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text(qrHint), findsOneWidget);

    final app = await startApp(
      tester,
      overrides: {'POST lookups': always(ok(notFound))},
    );
    app.scanner.scan('https://www.ziskaverify.com/q/Q8F2KD91XA7M');
    await tester.pumpAndSettle();
    expect(find.text('Q8F2KD91XA7M'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('HINTS'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text(qrHint), findsNothing);
  });

  testWidgets('TC-LOOK-098 Try again returns to where it started', (
    tester,
  ) async {
    final app = await lookUp(
      tester,
    );
    await app.tap(find.byKey(const Key('result.tryAgain')));
    expect(find.byType(LookupResultScreen), findsNothing);
    expect(app.fieldText(const Key('verify.input')), '1000999');

    final scanned = await startApp(
      tester,
      overrides: {'POST lookups': always(ok(notFound))},
    );
    scanned.scanner.scan('https://www.ziskaverify.com/q/Q8F2KD91XA7M');
    await tester.pumpAndSettle();
    await scanned.tap(find.byKey(const Key('result.tryAgain')));
    expect(find.byKey(const Key('fake.camera')), findsOneWidget);
  });

  testWidgets('TC-LOOK-099 Contact support only when set', (tester) async {
    var app = await lookUp(tester);
    await app.tap(find.byKey(const Key('result.contactSupport')));
    final mail = app.launcher.emails.single;
    expect(mail.to, 'help@ziska.example');
    expect(mail.subject, contains('MA-2026-000999'));
    expect(mail.body, contains('Serial: 1000999'));
    expect(mail.body, isNot(contains('481516234999')));
    // The server's time of the check (03:14 UTC is 9:14 AM in Dhaka).
    expect(mail.body, contains('Checked at: Nov 25, 2026 9:14'));

    app = await lookUp(
      tester,
      profile: {
        ...Roles.fieldInspector,
        'support': {'email': null, 'phone': '+880 2 0000 0000'},
      },
    );
    await app.tap(find.byKey(const Key('result.contactSupport')));
    expect(app.launcher.calls, ['+880 2 0000 0000']);
    expect(app.launcher.emails, isEmpty);

    await lookUp(tester, profile: Roles.noSupport);
    await tester.scrollUntilVisible(
      find.byKey(const Key('result.backToVerify')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.byKey(const Key('result.contactSupport')), findsNothing);
  });

  testWidgets('TC-LOOK-100 Back to Check', (tester) async {
    final app = await lookUp(tester);
    await app.tap(find.byKey(const Key('result.backToVerify')));
    expect(find.byKey(const Key('verify.input')), findsOneWidget);
    expect(find.byType(LookupResultScreen), findsNothing);
  });
  testWidgets('TC-LOOK-101 not in a batch and unknown use the same layout', (
    tester,
  ) async {
    for (final (result, title) in [
      ('unassigned', 'Not in a batch'),
      ('something_new', 'Unable to check'),
    ]) {
      await lookUp(
        tester,
        answer: {
          'ref': 'MA-2026-000555',
          'result': result,
          'at': '2026-11-25T03:14:09Z',
          'city': 'Dhaka',
        },
      );
      expect(find.text(title), findsNWidgets(2), reason: result);
      expect(find.text('WHAT YOU ENTERED'), findsOneWidget);
      expect(find.text('HINTS'), findsNothing);
      expect(find.text('Genuine product'), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('result.backToVerify')),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.byKey(const Key('result.tryAgain')), findsOneWidget);
    }
  });

  // Audit H5 (SRS FR-LKP-06): every field of a found item shows, a
  // warning included; a missing one shows as blank.
  Future<FlowApp> warningOf(
    WidgetTester tester,
    List<String> reasons, {
    Map<String, Object?> batch = const {
      'number': 'B-2291',
      'made': '2026-01-10',
      'expires': '2026-09-30',
    },
  }) => lookUp(
    tester,
    value: '1000311',
    answer: {
      'ref': 'MA-2026-004103',
      'result': 'warning',
      'reasons': reasons,
      'at': '2026-11-25T03:14:09Z',
      'city': 'Dhaka',
      'consumer': {
        'checked': false,
        'times': 0,
        'first_at': null,
        'last_at': null,
      },
      'item': {
        'serial': '1000311',
        'code': '*****7K2',
        'product': {
          'name': 'Paracetamol 500',
          'generic_name': 'Paracetamol',
          'short_name': 'PCM500',
          'picture_url': null,
        },
        'batch': batch,
      },
    },
  );

  testWidgets('TC-LOOK-118 a warning keeps every item field', (
    tester,
  ) async {
    await warningOf(tester, ['expired']);
    for (final label in [
      'Product',
      'Short name',
      'Batch',
      'Made',
      'Expires',
      'Serial',
    ]) {
      await tester.scrollUntilVisible(
        find.text(label),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(label), findsWidgets, reason: label);
    }
    expect(find.text('PCM500'), findsOneWidget);
  });

  testWidgets('TC-LOOK-119 a missing field of a found item is blank', (
    tester,
  ) async {
    await warningOf(
      tester,
      ['recalled'],
      batch: const {'number': 'B-2291', 'made': null, 'expires': '2026-09-30'},
    );
    await tester.scrollUntilVisible(
      find.text('Made'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Made'), findsOneWidget);
    // No check number since backend DEC-431.
    expect(find.textContaining('Check 3'), findsNothing);
    expect(find.text('—'), findsWidgets);
  });

  // TC-LOOK-052, -139 … -141 (backend DEC-431, guide §4.2): every result
  // says when and where it was checked; a found item what consumers did on
  // the verification website.
  group('the check and the consumers', () {
    Map<String, Object?> found({
      String result = 'valid',
      String at = '2026-11-25T03:14:09Z',
      String? city = 'Dhaka',
      Map<String, Object?> consumer = const {
        'checked': false,
        'times': 0,
        'first_at': null,
        'last_at': null,
      },
    }) => {
      'ref': 'MA-2026-000777',
      'result': result,
      'reasons': result == 'warning' ? ['expired'] : <String>[],
      'at': at,
      'city': city,
      'consumer': consumer,
      'item': {
        'serial': '1000001',
        'code': '*****7K2',
        'product': {'name': 'Paracetamol 500', 'picture_url': null},
        'batch': {'number': 'B-1042', 'made': null, 'expires': null},
      },
    };

    final checkedAt = find.byKey(const Key('result.checkedAt'));
    final consumers = find.byKey(const Key('result.consumers'));

    String textOf(WidgetTester tester, Finder finder) => [
      for (final t in tester.widgetList<Text>(
        find.descendant(
          of: finder,
          matching: find.byType(Text),
          matchRoot: true,
        ),
      ))
        t.data ?? t.textSpan!.toPlainText(),
    ].join(' | ');

    Future<void> toConsumers(WidgetTester tester) => tester.scrollUntilVisible(
      consumers,
      200,
      scrollable: find.byType(Scrollable).last,
    );

    testWidgets("TC-LOOK-052 the check's time in Bangladesh time", (
      tester,
    ) async {
      await lookUp(
        tester,
        value: '1000001',
        answer: found(at: '2026-10-12T20:30:00Z'),
      );
      // 20:30 UTC is 2:30 AM the next day in Dhaka (UTC+6).
      expect(textOf(tester, checkedAt), 'Checked Oct 13, 2026 2:30 AM · Dhaka');
    });

    testWidgets('TC-LOOK-139 the time, the place, and no consumer yet', (
      tester,
    ) async {
      await lookUp(tester, value: '1000001', answer: found());
      expect(textOf(tester, checkedAt), 'Checked Nov 25, 2026 9:14 AM · Dhaka');
      await toConsumers(tester);
      expect(
        textOf(tester, consumers),
        'CONSUMER CHECKS | No consumer has checked this code on the website '
        'yet.',
      );
    });

    testWidgets('TC-LOOK-139 consumers checked it: how often and when', (
      tester,
    ) async {
      await lookUp(
        tester,
        value: '1000001',
        answer: found(
          result: 'warning',
          consumer: {
            'checked': true,
            'times': 3,
            'first_at': '2026-11-02T08:40:00+00:00',
            'last_at': '2026-11-20T14:05:12+00:00',
          },
        ),
      );
      await toConsumers(tester);
      final text = textOf(tester, consumers);
      expect(text, contains('Checked 3 times on the website'));
      // 08:40 and 14:05 UTC are 2:40 PM and 8:05 PM in Dhaka.
      expect(text, contains('First | Nov 2, 2026 2:40 PM'));
      expect(text, contains('Last | Nov 20, 2026 8:05 PM'));
    });

    testWidgets('TC-LOOK-140 once; a city not known; nothing for not found', (
      tester,
    ) async {
      var app = await lookUp(
        tester,
        value: '1000001',
        answer: found(
          city: null,
          consumer: {
            'checked': true,
            'times': 1,
            'first_at': '2026-11-20T14:05:12Z',
            'last_at': '2026-11-20T14:05:12Z',
          },
        ),
      );
      expect(
        textOf(tester, checkedAt),
        'Checked Nov 25, 2026 9:14 AM · Location unknown',
      );
      await toConsumers(tester);
      expect(
        textOf(tester, consumers),
        contains('Checked once on the website'),
      );

      app = await lookUp(tester);
      expect(textOf(tester, checkedAt), 'Checked Nov 25, 2026 9:14 AM · Dhaka');
      expect(consumers, findsNothing);
      expect(app.backend.sent('POST', 'lookups'), hasLength(1));
    });

    testWidgets('TC-LOOK-141 checked with no times; a huge count; a long '
        'city', (tester) async {
      await lookUp(
        tester,
        value: '1000001',
        answer: found(
          city: 'C' * 200,
          consumer: {
            'checked': true,
            'times': 99999,
            'first_at': null,
            'last_at': null,
          },
        ),
      );
      expect(tester.takeException(), isNull);
      expect(textOf(tester, checkedAt), contains('C' * 200));
      await toConsumers(tester);
      final text = textOf(tester, consumers);
      expect(text, contains('Checked 99,999 times on the website'));
      expect(text, contains('First | —'));
      expect(text, contains('Last | —'));
      expect(tester.takeException(), isNull);
    });
  });
}
