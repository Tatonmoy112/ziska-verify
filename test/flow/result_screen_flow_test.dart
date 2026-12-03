import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/services/screenshot/screenshot_service.dart';
import 'package:ziska_verify/features/verification/presentation/screens/lookup_result_screen.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/item_details_card.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/product_picture_card.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/verification_result_card.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

import '../fakes/postman_examples.dart';
import '../fakes/roles.dart';
import '../fakes/scripted_adapter.dart';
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
    // "Invalid Product" as the title and as the result row, in red.
    final result = find.descendant(
      of: find.ancestor(of: row('Result'), matching: find.byType(Row)).first,
      matching: find.text('Invalid Product'),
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
    expect(find.text('MA-2026-000999'), whileReferenceShown(findsNWidgets(2)));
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
    // A scan is told to type the serial instead (TC-LOOK-148).
    expect(
      find.text('Type the serial printed on the pack instead.'),
      findsOneWidget,
    );
    expect(find.textContaining('A serial has digits only'), findsNothing);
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

  // TC-LOOK-154 (production audit P-82): with no app to mail or call,
  // Contact support says how to reach support instead of doing nothing.
  testWidgets('TC-LOOK-154 Contact support with no app to use', (
    tester,
  ) async {
    var app = await lookUp(
      tester,
      profile: {
        ...Roles.fieldInspector,
        'support': {'email': null, 'phone': '+880 2 0000 0000'},
      },
    );
    app.launcher.hasDialler = false;
    await app.tap(find.byKey(const Key('result.contactSupport')));
    expect(app.launcher.calls, ['+880 2 0000 0000']);
    expect(
      find.text('No phone app found. Call +880 2 0000 0000.'),
      findsOneWidget,
    );

    app = await lookUp(tester);
    app.launcher.hasMailApp = false;
    await app.tap(find.byKey(const Key('result.contactSupport')));
    expect(
      find.text('No email app found. Write to help@ziska.example.'),
      findsOneWidget,
    );
  });

  // TC-LOOK-155 (final.md §13.1, §19 N18): every result says who checked
  // it: the logged-in official's name and role, from GET me, on top.
  group('TC-LOOK-155 Checked By on every result', () {
    final box = find.byKey(const Key('result.checkedBy'));

    testWidgets('normal: a typed serial, the official on top', (
      tester,
    ) async {
      await lookUp(tester);
      expect(find.text('CHECKED BY'), findsOneWidget);
      // The name, and the role on its own line under it (N19).
      expect(find.text('Asha Rao'), findsOneWidget);
      expect(find.text('Field inspector'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Field inspector')).dy,
        greaterThan(tester.getTopLeft(find.text('Asha Rao')).dy),
      );
      expect(
        tester.getRect(box).bottom,
        lessThan(tester.getRect(find.byType(VerificationResultCard)).top),
      );
    });

    testWidgets('edge: a scanned QR, a Genuine item, another official', (
      tester,
    ) async {
      final app = await startApp(tester, profile: Roles.supervisor);
      app.scanner.scan('https://www.ziskaverify.com/q/Q8F2KD91XA7M');
      await tester.pumpAndSettle();
      expect(find.byType(LookupResultScreen), findsOneWidget);
      expect(find.text('Karim Supervisor'), findsOneWidget);
      expect(find.text('Asha Rao'), findsNothing);
    });

    testWidgets('worst: at 2× text on a small phone it wraps, never '
        'overflows', (tester) async {
      tester.view
        ..physicalSize = const Size(640, 1136)
        ..devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await lookUp(tester);
      expect(box, findsOneWidget);
      expect(find.text('Asha Rao'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  // TC-LOOK-156 (final.md §19 N18): Save Screenshot puts one picture of
  // the whole result in the gallery, and says how it went.
  group('TC-LOOK-156 Save Screenshot', () {
    final button = find.byKey(const Key('result.screenshot'));

    /// Taps Save Screenshot and lets the picture be drawn, in real time.
    bool shown(WidgetTester tester) => tester
        .widget<Visibility>(
          find.ancestor(of: button, matching: find.byType(Visibility)),
        )
        .visible;

    /// Lets the real picture be taken and encoded (outside the test's
    /// clock) until the button is back, however busy the machine: at most
    /// 5 s, never a fixed wait that a slow run outlasts.
    Future<void> finishSave(WidgetTester tester) async {
      for (var i = 0; i < 50; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
        if (shown(tester)) break;
      }
      await tester.pumpAndSettle();
    }

    Future<void> save(WidgetTester tester) async {
      await tester.tap(button);
      await tester.pump();
      await finishSave(tester);
    }

    testWidgets('normal: one PNG of the page, named by its reference and '
        'the time; "Saved to gallery."', (tester) async {
      final app = await lookUp(tester);
      await save(tester);
      expect(app.screenshots.saved, hasLength(1));
      final (:png, :name) = app.screenshots.saved.single;
      expect(png.take(4), [0x89, 0x50, 0x4E, 0x47]);
      expect(name, matches(RegExp(r'^TrackTrace-MA-[\d-]+-\d{8}-\d{6}$')));
      expect(find.text('Saved to gallery.'), findsOneWidget);
      expect(shown(tester), isTrue);
    });

    testWidgets('edge: no access to the photos: nothing saved, and how to '
        'allow it', (tester) async {
      final app = await lookUp(tester);
      app.screenshots.answer = ScreenshotSave.noAccess;
      await save(tester);
      expect(app.screenshots.saved, isEmpty);
      expect(
        find.text('Allow access to photos in Settings to save screenshots.'),
        findsOneWidget,
      );
    });

    testWidgets('worst: a failure says so; the button is gone while the '
        'picture is taken, so it is never in it, and one tap is one save', (
      tester,
    ) async {
      final app = await lookUp(tester);
      await tester.tap(button);
      await tester.pump();
      expect(shown(tester), isFalse);
      // Hidden, it takes no tap: a second one saves nothing more.
      await tester.tap(button, warnIfMissed: false);
      await finishSave(tester);
      expect(app.screenshots.saved, hasLength(1));
      expect(shown(tester), isTrue);

      // "Saved to gallery." goes first; messages wait their turn.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      app.screenshots.answer = ScreenshotSave.failed;
      await save(tester);
      expect(app.screenshots.saved, hasLength(1));
      expect(
        find.text('Could not save the screenshot. Try again.'),
        findsOneWidget,
      );
    });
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
      ('unassigned', 'Invalid Product'),
      ('something_new', 'Invalid Product'),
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
      expect(find.text('Genuine Product'), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('result.backToVerify')),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.byKey(const Key('result.tryAgain')), findsOneWidget);
    }
  });

  // Audit H5 (SRS FR-LKP-06): every field of a Genuine item shows; a
  // missing one shows as blank.
  Future<FlowApp> genuineOf(
    WidgetTester tester, {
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
      'result': 'valid',
      'reasons': <String>[],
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

  testWidgets('TC-LOOK-118 a Genuine item shows every field', (
    tester,
  ) async {
    await genuineOf(tester);
    for (final label in [
      'Product',
      'Short Name',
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
    await genuineOf(
      tester,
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

  // TC-LOOK-052, -139 … -144 (backend DEC-431, guide §4.2; the user's
  // decision of 2026-11-29): every result says when and where it was
  // checked, and is shown Genuine or Invalid only.
  group('when and where; Genuine or Invalid', () {
    Map<String, Object?> found({
      String result = 'valid',
      List<String> reasons = const [],
      String at = '2026-11-25T03:14:09Z',
      String? city = 'Dhaka',
      String code = '*****7K2',
    }) => {
      'ref': 'MA-2026-000777',
      'result': result,
      'reasons': reasons,
      'at': at,
      'city': city,
      'consumer': {
        'checked': true,
        'times': 3,
        'first_at': '2026-11-02T08:40:00Z',
        'last_at': '2026-11-20T14:05:12Z',
      },
      'item': {
        'serial': '1000001',
        'code': code,
        'product': {'name': 'Paracetamol 500', 'picture_url': null},
        'batch': {'number': 'B-1042', 'made': null, 'expires': null},
      },
    };

    final checkedAt = find.byKey(const Key('result.checkedAt'));
    final checkedPlace = find.byKey(const Key('result.checkedPlace'));

    /// The time line and the place line under it (N19), read as one.
    String lineOf(WidgetTester tester) =>
        '${textOf(tester, checkedAt).data} · '
        '${textOf(tester, checkedPlace).data}';

    /// What an Invalid result never shows.
    void expectInvalid(WidgetTester tester, String why) {
      expect(find.text('Invalid Product'), findsWidgets, reason: why);
      expect(find.text('Invalid'), findsOneWidget, reason: why);
      expect(find.text('Genuine Product'), findsNothing, reason: why);
      expect(find.byType(ItemDetailsCard), findsNothing, reason: why);
      expect(find.byType(ProductPictureCard), findsNothing, reason: why);
      expect(find.text('WHAT YOU ENTERED'), findsOneWidget, reason: why);
      for (final reason in [
        'Batch recalled',
        'Expired',
        'Marked damaged',
        'Batch switched off',
        'Needs attention',
      ]) {
        expect(find.textContaining(reason), findsNothing, reason: why);
      }
    }

    testWidgets("TC-LOOK-052 the check's time in Dhaka time", (
      tester,
    ) async {
      await lookUp(
        tester,
        value: '1000001',
        answer: found(at: '2026-10-12T20:30:00Z'),
      );
      // 20:30 UTC is 2:30 AM the next day in Dhaka (UTC+6).
      expect(lineOf(tester), 'Checked Oct 13, 2026 2:30 AM · Dhaka');
    });

    testWidgets('TC-LOOK-139 the time and the place; consumers: status only', (
      tester,
    ) async {
      await lookUp(tester, value: '1000001', answer: found());
      expect(lineOf(tester), 'Checked Nov 25, 2026 9:14 AM · Dhaka');
      // Whether consumers checked it, and nothing more: no count, no first
      // or last time (the user's decisions of 2026-11-29 and -30, N14).
      expect(find.text('CONSUMER CHECK'), findsOneWidget);
      expect(find.textContaining('times on the website'), findsNothing);
      expect(find.textContaining('Nov 2, 2026'), findsNothing);
    });

    testWidgets('TC-LOOK-140 a city not known; a not-found result', (
      tester,
    ) async {
      await lookUp(tester, value: '1000001', answer: found(city: null));
      expect(lineOf(tester), 'Checked Nov 25, 2026 9:14 AM · Location unknown');
      await lookUp(tester);
      expect(lineOf(tester), 'Checked Nov 25, 2026 9:14 AM · Dhaka');
    });

    testWidgets('TC-LOOK-141 a long city wraps', (tester) async {
      await lookUp(
        tester,
        value: '1000001',
        answer: found(city: 'C' * 200),
      );
      expect(tester.takeException(), isNull);
      expect(lineOf(tester), contains('C' * 200));
    });

    testWidgets('TC-LOOK-142 valid is Genuine; each problem is Invalid', (
      tester,
    ) async {
      await lookUp(tester, value: '1000001', answer: found());
      expect(find.text('Genuine Product'), findsOneWidget);
      expect(find.text('Genuine'), findsOneWidget);
      expect(find.byType(ItemDetailsCard), findsOneWidget);

      for (final reason in ['recalled', 'expired', 'damaged', 'switched_off']) {
        await lookUp(
          tester,
          value: '1000001',
          answer: found(result: 'warning', reasons: [reason]),
        );
        expectInvalid(tester, reason);
      }
      for (final result in ['not_found', 'unassigned', 'something_new']) {
        await lookUp(
          tester,
          answer: {
            'ref': 'MA-2026-000999',
            'result': result,
            'at': '2026-11-25T03:14:09Z',
            'city': 'Dhaka',
          },
        );
        expectInvalid(tester, result);
      }
    });

    testWidgets('TC-LOOK-143 an old repeat is Genuine; with a problem it is '
        'Invalid', (tester) async {
      await lookUp(
        tester,
        value: '1000001',
        answer: found(result: 'warning', reasons: ['checked_before']),
      );
      expect(find.text('Genuine Product'), findsOneWidget);
      expect(find.byType(ItemDetailsCard), findsOneWidget);

      await lookUp(
        tester,
        value: '1000001',
        answer: found(
          result: 'warning',
          reasons: ['checked_before', 'expired'],
        ),
      );
      expectInvalid(tester, 'checked_before and expired');
    });

    testWidgets('TC-LOOK-144 an Invalid result: its hints and actions', (
      tester,
    ) async {
      // A problem item: no typing hints (the code was found), the actions
      // of an Invalid result.
      final app = await lookUp(
        tester,
        value: '1000001',
        answer: found(result: 'warning', reasons: ['recalled']),
      );
      expectInvalid(tester, 'recalled');
      expect(find.text('HINTS'), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('result.tryAgain')),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.byKey(const Key('result.tryAgain')), findsOneWidget);
      expect(find.byKey(const Key('result.contactSupport')), findsOneWidget);
      expect(app.backend.sent('POST', 'lookups'), hasLength(1));
    });
  });

  // TC-LOOK-145 … -147: a Genuine result shows the hidden code as the API
  // sends it, masked (guide §4: never the full code), above the time and
  // place (the user's request of 2026-11-29).
  group('the masked hidden code', () {
    Map<String, Object?> found({
      String result = 'valid',
      List<String> reasons = const [],
      String code = '*****7K2',
    }) => {
      'ref': 'MA-2026-000777',
      'result': result,
      'reasons': reasons,
      'at': '2026-11-25T03:14:09Z',
      'city': 'Dhaka',
      'item': {
        'serial': '1000001',
        'code': code,
        'product': {'name': 'Paracetamol 500', 'picture_url': null},
        'batch': {'number': 'B-1042', 'made': null, 'expires': null},
      },
    };

    final hiddenCode = find.byKey(const Key('result.hiddenCode'));
    final checkedAt = find.byKey(const Key('result.checkedAt'));
    String lineOf(WidgetTester tester) =>
        tester.widget<OneLineText>(hiddenCode).data;

    testWidgets('TC-LOOK-145 above the time and place, on the result and in '
        'Scanner Mode', (tester) async {
      final semantics = tester.ensureSemantics();
      await lookUp(tester, value: '1000001', answer: found());
      expect(lineOf(tester), 'Hidden Code: *****7K2');
      expect(
        tester.getTopLeft(hiddenCode).dy,
        lessThan(tester.getTopLeft(checkedAt).dy),
      );
      expect(
        tester.widget<OneLineText>(hiddenCode).textAlign,
        TextAlign.center,
      );
      // TalkBack hears what the stars stand for, not "star" five times.
      expect(
        find.bySemanticsLabel('Hidden Code ending 7K2'),
        findsOneWidget,
      );
      semantics.dispose();

      // Scanner Mode's live result is the same card: the scan example,
      // made valid.
      final app = await startApp(
        tester,
        profile: Roles.only(['item:bulk_lookup']),
        overrides: {
          'POST lookups': (r) {
            final body = postmanExample(
              request: '1. A scan in the session',
              example: '200 first scan of an item: warning',
            );
            final data = body['data'] as Map;
            data['result'] = 'valid';
            data['reasons'] = <String>[];
            (data['session'] as Map)['id'] = (r.data as Map)['session_id'];
            return ScriptedAnswer(200, body);
          },
        },
      );
      await app.tap(find.byKey(const Key('verify.tool.bulk')));
      app.scanner.scan('https://example.test/q/Q8F2KD91XA7M');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('session.latest')),
          matching: hiddenCode,
        ),
        findsOneWidget,
      );
      expect(lineOf(tester), 'Hidden Code: *****7K2');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    });

    testWidgets('TC-LOOK-146 an old repeat, a longer code, a blank one', (
      tester,
    ) async {
      await lookUp(
        tester,
        value: '1000001',
        answer: found(result: 'warning', reasons: ['checked_before']),
      );
      expect(lineOf(tester), 'Hidden Code: *****7K2');

      await lookUp(
        tester,
        value: '1000001',
        answer: found(code: '*****ABCD'),
      );
      // Never more than the last 3 characters (production audit P-75).
      expect(lineOf(tester), 'Hidden Code: *****BCD');

      await lookUp(
        tester,
        value: '1000001',
        answer: found(code: '  '),
      );
      expect(hiddenCode, findsNothing);
      expect(checkedAt, findsOneWidget);
    });

    testWidgets('TC-LOOK-147 never on an Invalid result, never unmasked', (
      tester,
    ) async {
      await lookUp(
        tester,
        value: '1000001',
        answer: found(result: 'warning', reasons: ['recalled']),
      );
      expect(find.text('Invalid Product'), findsWidgets);
      expect(hiddenCode, findsNothing);
      expect(find.textContaining('7K2'), findsNothing);

      await lookUp(tester);
      expect(hiddenCode, findsNothing);

      // Shown exactly as sent: a short odd value is not completed or
      // unmasked (only a longer one is cut, P-75).
      await lookUp(
        tester,
        value: '1000001',
        answer: found(code: '7K2'),
      );
      expect(lineOf(tester), 'Hidden Code: 7K2');
    });
  });

  // TC-LOOK-151, -152 on screen: the test server's answer until the change
  // reaches it (the notice of 2026-11-25): no `at`, no `city`, a `count`.
  // Shown as usual, without the time and place (the user's decision of
  // 2026-11-30).
  group('an answer without its time', () {
    const today = {
      'ref': 'MA-2026-000123',
      'result': 'valid',
      'count': {'this_check': 1, 'last_at': null},
      'item': {
        'serial': '1000001',
        'code': '*****7K2',
        'product': {'name': 'Paracetamol 500', 'picture_url': null},
        'batch': {'number': 'B-1042', 'made': null, 'expires': null},
      },
    };
    const notFoundToday = {'ref': 'MA-2026-000999', 'result': 'not_found'};
    final checkedAt = find.byKey(const Key('result.checkedAt'));

    testWidgets('TC-LOOK-151 Genuine, with no time line', (tester) async {
      await lookUp(tester, value: '1000001', answer: today);
      expect(find.text('Genuine Product'), findsOneWidget);
      expect(checkedAt, findsNothing);
      expect(find.textContaining('Location unknown'), findsNothing);
      // The rest as usual: the hidden code, the details, the reference.
      expect(find.text('Hidden Code: *****7K2'), findsOneWidget);
      expect(find.byType(ItemDetailsCard), findsOneWidget);
      expect(find.text('MA-2026-000123'), whileReferenceShown(findsOneWidget));
    });

    testWidgets('TC-LOOK-152 not found, with no time; the support mail', (
      tester,
    ) async {
      final app = await lookUp(tester, answer: notFoundToday);
      expect(find.text('Invalid Product'), findsWidgets);
      expect(checkedAt, findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('result.contactSupport')),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await app.tap(find.byKey(const Key('result.contactSupport')));
      final mail = app.launcher.emails.single;
      expect(mail.body, contains('MA-2026-000999'));
      // No time from the server: none made up.
      expect(mail.body, contains('Checked at: —'));
    });
  });
}
