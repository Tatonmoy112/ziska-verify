import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/services/scanner/scanner_service.dart';
import 'package:ziska_verify/features/history/presentation/widgets/check_tile.dart';
import 'package:ziska_verify/features/verification/presentation/screens/verifying_view.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/item_details_card.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/product_picture_card.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/result_entry_cards.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/scan_frame.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/verification_result_card.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/components/buttons/app_button.dart';
import 'package:ziska_verify/shared/design_system/components/chips/count_chip.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/widgets/app_empty_state.dart';
import 'package:ziska_verify/shared/widgets/error_banner.dart';
import 'package:ziska_verify/shared/widgets/pattern_background.dart';

import '../fakes/roles.dart';
import '../fakes/scripted_adapter.dart';
import '../flow/harness.dart';
import 'ui_helpers.dart';

/// Section C, part 2 of docs/test-cases/15-ui.md: Verify, the scanner, the
/// result, and History in each state, through the flow harness and the
/// fake backend (TC-UI-087 … -100, -107 … -112).
void main() {
  setUpAll(loadUiFonts);
  hideFlavourRibbon();
  final l10n = lookupAppLocalizations(const Locale('en'));
  final input = find.byKey(const Key('verify.input'));

  /// The app at 1 ×, before anything slow is asked, so a loading state can
  /// be caught (`atOneX` waits for everything to settle).
  Future<FlowApp> start(
    WidgetTester tester, {
    Map<String, dynamic>? profile,
    Map<String, Answer> overrides = const {},
  }) async {
    final app = await startApp(tester, profile: profile, overrides: overrides);
    await atOneX(tester);
    return app;
  }

  /// A few frames, as a loading screen shows while its request runs.
  Future<void> frames(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Lets a slow answer arrive and the screen settle.
  Future<void> finish(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  }

  bool loading() =>
      find.byType(CircularProgressIndicator).evaluate().isNotEmpty ||
      find
          .byWidgetPredicate(
            (w) => w.runtimeType.toString().startsWith('Skeleton'),
          )
          .evaluate()
          .isNotEmpty;

  /// A `POST lookups` answer (app API guide §4.2; backend DEC-431).
  ScriptedAnswer lookup(
    String result, {
    List<String> reasons = const [],
  }) => ok({
    'ref': 'MA-2026-000777',
    'result': result,
    'reasons': reasons,
    'at': '2026-11-25T03:14:09Z',
    'city': 'Dhaka',
    if (result == 'valid' || result == 'warning') ...{
      'consumer': {
        'checked': false,
        'times': 0,
        'first_at': null,
        'last_at': null,
      },
      'item': {
        'serial': '1000001',
        'code': '*****7K2',
        'product': {
          'name': 'Paracetamol 500',
          'generic_name': 'Paracetamol',
          'short_name': 'PCM500',
          'picture_url': null,
        },
        'batch': {
          'number': 'B-1042',
          'made': '2026-01-10',
          'expires': '2027-09-30',
        },
      },
    },
  });

  Future<FlowApp> lookUp(
    WidgetTester tester,
    Answer answer, {
    Map<String, dynamic>? profile,
    String serial = '1000001',
  }) async {
    final app = await start(
      tester,
      profile: profile,
      overrides: {'POST lookups': answer},
    );
    await app.enter(const Key('verify.input'), serial);
    await app.tap(find.byKey(const Key('verify.submit')));
    return app;
  }

  group('Verify tab', () {
    uiTest('TC-UI-087 verify tab, every tile', (tester, shot) async {
      await start(tester, profile: Roles.supervisor);
      expect(find.text(l10n.welcomeBack), findsOneWidget);
      expect(find.text('Karim Supervisor'), findsOneWidget);
      expect(find.byIcon(LucideIcons.user), findsWidgets);
      expect(find.text(l10n.verifyItemTitle), findsOneWidget);
      expect(find.byType(SegmentedButton<Object?>), findsNothing);
      expect(find.text(l10n.typeSerialLabel.toUpperCase()), findsOneWidget);
      expect(find.text(l10n.wayHiddenCode), findsNothing);
      expect(input, findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('verify.submit')),
          matching: find.text(l10n.verifyButtonLookup),
        ),
        findsOneWidget,
      );
      expect(find.text(l10n.clear), findsOneWidget);
      // The camera is the tab's first thing: no card to open it.
      expect(find.byKey(const Key('verify.camera')), findsOneWidget);
      // The Figma's decoration: a faint honeycomb in the header.
      final pattern = tester.widget<PatternBackground>(
        find.byKey(const Key('verify.header.pattern')),
      );
      expect(pattern.kind, PatternKind.hexagons);
      expect(pattern.color, AppColors.onPrimaryFaint);
      // The serial's # (the Figma "Label ID"); a hidden code is never
      // typed (backend D62).
      Finder fieldIcon(IconData icon) => find.descendant(
        of: find.byKey(const Key('verify.input')),
        matching: find.byIcon(icon),
      );
      expect(fieldIcon(LucideIcons.hash), findsOneWidget);
      await shot('screen_verify_all');
      await expectRole(
        tester,
        history: true,
        lookupForm: true,
        tileNames: tiles.keys.toSet(),
      );
    });

    uiTest('TC-UI-088 verify tab, no features', (tester, shot) async {
      await start(tester, profile: Roles.trainee);
      expect(find.text(l10n.welcomeBack), findsOneWidget);
      expect(find.byType(AppEmptyState), findsOneWidget);
      expect(find.text(l10n.noFeaturesTitle), findsOneWidget);
      expect(input, findsNothing);
      expect(find.byKey(const Key('verify.camera')), findsNothing);
      await shot('screen_verify_none');
    });

    uiTest('TC-UI-089 verify tab: formats loading', (tester, shot) async {
      var calls = 0;
      final formats = FakeBackend.example(
        200,
        'Input formats',
        '200 The formats',
      );
      await start(
        tester,
        overrides: {
          'GET formats': (r) async {
            if (calls++ == 0) return apiError(500, 'internal_error');
            await Future<void>.delayed(const Duration(seconds: 3));
            return formats;
          },
        },
      );
      await tester.tap(find.text(l10n.retry));
      await frames(tester);
      final spinner = find.byType(CircularProgressIndicator);
      expect(spinner, findsOneWidget);
      expect(tester.getCenter(spinner).dx, phone.width / 2);
      expect(input, findsNothing);
      await shot('screen_verify_formats_loading');
      await finish(tester);
      expect(input, findsOneWidget);
    });

    uiTest('TC-UI-090 verify tab: formats failed', (tester, shot) async {
      await start(
        tester,
        overrides: {
          'GET formats': always(
            apiError(500, 'internal_error', requestId: 'req-formats'),
          ),
        },
      );
      expect(find.textContaining(l10n.formatsFailed), findsOneWidget);
      expect(find.text('Reference: req-formats'), findsOneWidget);
      expect(find.text(l10n.retry), findsOneWidget);
      await shot('screen_verify_formats_failed');
    });

    uiTest('TC-UI-091 verify tab: input refused', (tester, shot) async {
      final app = await start(tester);
      await app.enter(const Key('verify.input'), '1' * 20);
      await app.tap(find.byKey(const Key('verify.submit')));
      const message = 'A serial has digits only, up to 19 digits.';
      expect(find.text(message), findsOneWidget);
      expect(drawnStyle(tester, find.text(message)).color, AppColors.danger);
      expect(
        tester.getRect(find.text(message)).top,
        greaterThan(tester.getRect(input).top),
      );
      expect(app.backend.sent('POST', 'lookups'), isEmpty);
      await shot('screen_verify_refused');
    });

    uiTest('TC-UI-092 verify tab: rate limited', (tester, shot) async {
      await lookUp(
        tester,
        always(apiError(429, 'rate_limited', retryAfter: 30, requestId: 'r')),
      );
      expect(find.byType(ErrorBanner), findsOneWidget);
      expect(find.textContaining('Too many attempts'), findsOneWidget);
      expect(
        tester.getRect(find.byType(ErrorBanner)).top,
        greaterThan(tester.getRect(input).bottom),
      );
      await shot('screen_verify_limited');
    });

    uiTest('TC-UI-093 verify tab: app being prepared', (tester, shot) async {
      await lookUp(tester, always(apiError(503, 'app_preparing')));
      expect(find.text(l10n.errorPreparing), findsOneWidget);
      await shot('screen_verify_preparing');
    });
  });

  group('Scanner', () {
    uiTest('TC-UI-094 the Check tab opens on the camera', (
      tester,
      shot,
    ) async {
      await start(tester);
      expect(find.byKey(const Key('fake.camera')), findsOneWidget);
      final camera = tester.getRect(find.byKey(const Key('verify.camera')));
      final title = tester.getRect(find.byKey(const Key('verify.cameraTitle')));
      // Title and hint above the frame, the status below it, inside the
      // camera; the serial field under the camera.
      final hint = tester.getRect(find.byKey(const Key('scanner.hint')));
      final frame = tester.getRect(find.byKey(const Key('scanner.frame')));
      final status = tester.getRect(find.byKey(const Key('scanner.status')));
      expect(find.text(l10n.verifyItemTitle), findsOneWidget);
      expect(find.text(l10n.scanFrameHint.toUpperCase()), findsOneWidget);
      expect(find.text(l10n.scanLooking), findsOneWidget);
      expect(title.bottom, lessThan(hint.top + 0.01));
      expect(hint.bottom, lessThan(frame.top));
      expect(status.top, greaterThan(frame.bottom));
      expect(status.bottom, lessThanOrEqualTo(camera.bottom));
      expect(frame.width, moreOrLessEquals(frame.height));
      expect(frame.center.dx, moreOrLessEquals(phone.width / 2));
      // One torch, on the camera.
      final torch = tester.getRect(find.byKey(const Key('scanner.torch')));
      expect(torch.top, greaterThanOrEqualTo(camera.top));
      expect(torch.bottom, lessThan(frame.top));
      await shot('screen_check_camera');
    });

    uiTest('TC-UI-095 the Check tab: camera refused', (tester, shot) async {
      final app = await start(tester);
      app.scanner.problem = ScannerProblem.permissionDenied;
      // The camera is drawn again (another tab and back).
      await app.tap(tab('History'));
      await app.tap(tab('Check'));
      expect(find.text(l10n.scannerPermissionDenied), findsOneWidget);
      expect(find.byKey(const Key('scanner.openSettings')), findsOneWidget);
      // Nothing is drawn over the message: no frame, no hint, no torch.
      expect(find.byKey(const Key('scanner.hint')), findsNothing);
      expect(find.byKey(const Key('scanner.frame')), findsNothing);
      expect(find.byKey(const Key('scanner.status')), findsNothing);
      expect(find.byKey(const Key('scanner.torch')), findsNothing);
      // Typing a serial still works, right under it.
      expect(find.byKey(const Key('verify.input')), findsOneWidget);
      await shot('screen_check_camera_denied');
    });

    uiTest('TC-UI-172 the serial field is under the camera', (
      tester,
      _,
    ) async {
      await start(tester);
      final camera = tester.getRect(find.byKey(const Key('verify.camera')));
      final field = tester.getRect(find.byKey(const Key('verify.input')));
      expect(field.top, greaterThan(camera.bottom));
      expect(find.text(l10n.typeSerialLabel.toUpperCase()), findsOneWidget);
    });

    uiTest('TC-UI-173 the camera: the torch', (tester, _) async {
      final app = await start(tester);
      await app.tap(find.byKey(const Key('scanner.torch')));
      expect(app.scanner.session!.torchToggles, 1);
      await app.tap(find.byKey(const Key('scanner.torch')));
      expect(app.scanner.session!.torchToggles, 2);
    });

    testWidgets('TC-UI-174 the scan line moves, and holds still when '
        'animations are off', (tester) async {
      double line() =>
          (tester
                      .widget<CustomPaint>(
                        find.descendant(
                          of: find.byType(ScanFrame),
                          matching: find.byType(CustomPaint),
                        ),
                      )
                      .painter!
                  as ScanFramePainter)
              .line;

      await pumpUi(tester, const ScanFrame(size: 240), settle: false);
      final first = line();
      await tester.pump(ScanFrame.sweep ~/ 4);
      expect(line(), isNot(first), reason: 'the line moves');

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pump();
      expect(line(), 0.5);
      await tester.pump(ScanFrame.sweep ~/ 4);
      expect(line(), 0.5, reason: 'holds still in the middle');
      expect(tester.hasRunningAnimations, isFalse);
    });

    // A wrong QR is refused on the phone: nothing is sent, no screen
    // opens, the camera keeps looking (final.md §13.1; prepare_input).
    uiTest('TC-UI-193 the Check tab: a QR that is not a product code', (
      tester,
      shot,
    ) async {
      final app = await start(tester);
      for (final wrong in [
        'https://www.ziskaverify.com/q/abc',
        'https://www.google.com',
      ]) {
        app.scanner.scan(wrong);
        await tester.pumpAndSettle();
      }
      final camera = find.byKey(const Key('verify.camera'));
      expect(
        find.descendant(of: camera, matching: find.byType(ErrorBanner)),
        findsOneWidget,
      );
      expect(find.text(l10n.notProductQr), findsOneWidget);
      // It replaces the "Looking for a QR code" line; no Scan Again.
      expect(find.text(l10n.scanLooking), findsNothing);
      expect(find.text(l10n.sessionScanAgain), findsNothing);
      expect(app.backend.sent('POST', 'lookups'), isEmpty);
      expect(find.byType(VerifyingView), findsNothing);
      expect(app.scanner.session!.running, isTrue);
      await shot('screen_check_not_product_qr');
    });

    // The serial card is off unless the build turns on SHOW_SERIAL_FORM
    // (the user's decision of 2026-11-29); its code is kept.
    final noCard = [
      find.byKey(const Key('verify.input')),
      find.byKey(const Key('verify.submit')),
      find.text(l10n.typeSerialLabel.toUpperCase()),
      find.text(l10n.clear),
    ];

    uiTest('TC-UI-196 the Check tab without the serial card', (
      tester,
      shot,
    ) async {
      await startApp(
        tester,
        profile: Roles.supervisor,
        showSerialForm: false,
      );
      await atOneX(tester);
      expect(find.byKey(const Key('verify.camera')), findsOneWidget);
      for (final f in noCard) {
        expect(f, findsNothing, reason: '$f');
      }
      // The tools follow the camera.
      await tester.scrollUntilVisible(
        find.byKey(const Key('verify.tool.bulk')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('verify.tool.bulk')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('verify.camera')),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await shot('screen_check_no_serial');
    });

    uiTest('TC-UI-197 without the card: failed formats still offer a retry; '
        'with it on, the card is back', (tester, _) async {
      await startApp(
        tester,
        showSerialForm: false,
        overrides: {'GET formats': offline()},
      );
      // Scanning needs the formats: their retry stays.
      expect(find.byKey(const Key('verify.formatsRetry')), findsOneWidget);
      expect(find.byKey(const Key('verify.input')), findsNothing);

      await startApp(tester);
      expect(find.byKey(const Key('verify.input')), findsOneWidget);
      expect(find.byKey(const Key('verify.submit')), findsOneWidget);
    });

    uiTest('TC-UI-198 without the card: no hint to type a serial', (
      tester,
      _,
    ) async {
      final app = await startApp(
        tester,
        showSerialForm: false,
        overrides: {'POST lookups': always(lookup('not_found'))},
      );
      app.scanner.scan('https://www.ziskaverify.com/q/Q8F2KD91XA7M');
      await tester.pumpAndSettle();
      expect(find.text(l10n.resultInvalidTitle), findsWidgets);
      // Nowhere to type it: no hint, so no Hints card.
      expect(find.text(l10n.hintTypeSerial), findsNothing);
      expect(find.byType(HintsCard), findsNothing);
      expect(find.byKey(const Key('result.tryAgain')), findsOneWidget);
    });
  });

  group('Result', () {
    // TC-LOOK-090: Genuine: product details and picture.
    uiTest('TC-UI-096 result: genuine', (tester, shot) async {
      await lookUp(tester, always(lookup('valid')));
      expect(find.text(l10n.resultValidTitle), findsOneWidget);
      expect(find.byType(VerificationResultCard), findsOneWidget);
      expect(find.byType(ItemDetailsCard), findsOneWidget);
      expect(find.text('MA-2026-000777'), whileReferenceShown(findsOneWidget));
      expect(
        find.text(l10n.detailsProductTitle.toUpperCase()),
        findsOneWidget,
      );
      await shot('screen_result_valid');
      await tester.scrollUntilVisible(
        find.text(l10n.verifyAnother),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      // The order: details, the picture, then the actions.
      expect(find.byType(ProductPictureCard), findsOneWidget);
      expect(
        tester.getRect(find.byType(ProductPictureCard)).bottom,
        lessThan(tester.getRect(find.byKey(const Key('result.report'))).top),
      );
      expect(find.byKey(const Key('result.report')), findsOneWidget);
      expect(find.text(l10n.verifyAnother), findsOneWidget);
    });

    // TC-LOOK-091: no check number, no uses limit.
    uiTest('TC-UI-097 result: a problem item is Invalid', (tester, shot) async {
      await lookUp(
        tester,
        always(
          lookup(
            'warning',
            reasons: const [
              'recalled',
              'expired',
              'damaged',
              'switched_off',
            ],
          ),
        ),
      );
      // Invalid: what was entered, no product details, no reasons (the
      // user's decision of 2026-11-29).
      expect(find.text(l10n.resultInvalidTitle), findsWidgets);
      expect(find.text(l10n.sessionInvalid), findsOneWidget);
      expect(find.byType(ItemDetailsCard), findsNothing);
      expect(find.byType(EnteredCard), findsOneWidget);
      expect(find.text('Batch recalled'), findsNothing);
      // TC-LOOK-091: no check number, no previous check, no uses limit.
      expect(find.textContaining('check number'), findsNothing);
      expect(find.textContaining('Checked before'), findsNothing);
      expect(find.textContaining('uses'), findsNothing);
      expect(find.textContaining('Do not purchase'), findsNothing);
      await shot('screen_result_warning');
    });

    uiTest('TC-UI-098 result: not found', (tester, shot) async {
      await lookUp(tester, always(lookup('not_found')));
      // The title, and the result row of WHAT YOU ENTERED.
      expect(find.text(l10n.resultInvalidTitle), findsNWidgets(2));
      expect(find.byType(ItemDetailsCard), findsNothing);
      // TC-LOOK-115: no item, no picture card.
      expect(find.byType(ProductPictureCard), findsNothing);
      expect(find.byType(EnteredCard), findsOneWidget);
      expect(
        find.text('MA-2026-000777'),
        whileReferenceShown(findsNWidgets(2)),
      );
      await shot('screen_result_not_found');
      await tester.scrollUntilVisible(
        find.byKey(const Key('result.backToVerify')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(HintsCard), findsOneWidget);
      expect(find.byKey(const Key('result.tryAgain')), findsOneWidget);
      expect(find.byKey(const Key('result.contactSupport')), findsOneWidget);
      expect(find.text(l10n.verifyAnother), findsNothing);
    });

    // A well-formed QR the backend does not know: the Invalid screen, what
    // was scanned, the hints (no "scan instead": it was scanned).
    uiTest('TC-UI-194 result: a scanned QR not found', (tester, shot) async {
      final app = await start(
        tester,
        overrides: {'POST lookups': always(lookup('not_found'))},
      );
      app.scanner.scan('https://www.ziskaverify.com/q/Q8F2KD91XA7M');
      await tester.pumpAndSettle();
      expect(app.backend.sent('POST', 'lookups').single.data, {
        'way': 'qr',
        'value': 'Q8F2KD91XA7M',
      });
      expect(find.text(l10n.resultInvalidTitle), findsNWidgets(2));
      expect(find.text(l10n.wayQr), findsOneWidget);
      expect(find.text('Q8F2KD91XA7M'), findsOneWidget);
      expect(find.byKey(const Key('result.hiddenCode')), findsNothing);
      await shot('screen_result_not_found_qr');
      await tester.scrollUntilVisible(
        find.byKey(const Key('result.backToVerify')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(HintsCard), findsOneWidget);
      expect(find.textContaining('Scan the QR code instead'), findsNothing);
      expect(find.text(l10n.hintTypeSerial), findsOneWidget);
      expect(find.textContaining('A serial has digits only'), findsNothing);
      expect(find.byKey(const Key('result.tryAgain')), findsOneWidget);
      await shot('screen_result_not_found_qr_actions');
    });

    uiTest('TC-UI-099 result: not in a batch', (tester, shot) async {
      await lookUp(tester, always(lookup('unassigned')));
      expect(find.text(l10n.resultInvalidTitle), findsNWidgets(2));
      expect(find.byType(ItemDetailsCard), findsNothing);
      expect(find.byType(ProductPictureCard), findsNothing);
      expect(find.byType(EnteredCard), findsOneWidget);
      await shot('screen_result_unassigned');
      await tester.scrollUntilVisible(
        find.byKey(const Key('result.backToVerify')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      // The item exists: no typing hints.
      expect(find.byType(HintsCard), findsNothing);
    });

    uiTest('TC-UI-165 the verification loader', (tester, shot) async {
      final app = await start(
        tester,
        overrides: {'POST lookups': slow(always(lookup('valid')))},
      );
      await app.enter(const Key('verify.input'), '1000001');
      await tester.tap(find.byKey(const Key('verify.submit')));
      await tester.pump();
      // The loader appears at 300 ms; then its arc moves for a moment.
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(VerifyingView), findsOneWidget);
      expect(find.text(l10n.verifyingTitle), findsOneWidget);
      expect(find.text(l10n.verifyingBody), findsOneWidget);
      for (final step in [l10n.stepCodeFormat, l10n.stepItemRecord]) {
        expect(find.text(step), findsOneWidget, reason: step);
      }
      // No check count: the app no longer counts checks (DEC-431).
      expect(find.text('Check Count'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      // The Figma marks: a filled navy shield; a filled green circle with a
      // white tick for the done step; a navy dot for the waiting ones.
      expect(find.byKey(const Key('verifying.shield')), findsOneWidget);
      final done =
          tester
                  .widget<DecoratedBox>(
                    find.descendant(
                      of: find.byKey(const Key('verifying.step.done')),
                      matching: find.byType(DecoratedBox),
                    ),
                  )
                  .decoration
              as BoxDecoration;
      expect(done.color, AppColors.success);
      expect(
        find.byKey(const Key('verifying.step.waiting')),
        findsOneWidget,
      );
      await shot('screen_verifying');
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(VerifyingView), findsNothing);
    });

    uiTest('TC-UI-167 result screens at 2× and 320 px', (tester, shot) async {
      /// Nothing drawn past an edge and no text ending with "…".
      void expectFits(String screen) {
        expect(tester.takeException(), isNull, reason: screen);
        final cut = [
          for (final e in find.byType(RichText).evaluate())
            if (e.renderObject case final RenderParagraph p
                when p.attached && p.didExceedMaxLines)
              p.text.toPlainText(),
        ];
        expect(cut, isEmpty, reason: screen);
      }

      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await lookUp(tester, always(lookup('valid')));
      expectFits('genuine at 2×');
      await shot('font2x_result_valid');
      tester.platformDispatcher.clearTextScaleFactorTestValue();

      final app = await start(
        tester,
        overrides: {'POST lookups': always(lookup('not_found'))},
      );
      tester.view.physicalSize = const Size(320, 568);
      await tester.pumpAndSettle();
      await app.enter(const Key('verify.input'), '1000001');
      await app.tap(find.byKey(const Key('verify.submit')));
      expectFits('not found at 320 px');
      await shot('narrow_result_not_found');
      for (final card in [EnteredCard, HintsCard]) {
        await tester.scrollUntilVisible(
          find.byType(card),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expectFits('not found at 320 px, $card');
      }
    });

    uiTest('TC-UI-168 a low-emphasis button stands out on its screen', (
      tester,
      shot,
    ) async {
      /// A second action's box (the outlined button since the tonal one
      /// was retired, final.md §19 N12) differs from the screen behind it:
      /// its fill on a grey screen, its border on a white one.
      void expectVisible(Finder button, String screen) {
        final style = tester
            .widget<FilledButton>(
              find.descendant(of: button, matching: find.byType(FilledButton)),
            )
            .style!;
        final fill = style.backgroundColor!.resolve({})!;
        final side = style.side!.resolve({})!;
        final scaffold = find.ancestor(
          of: button,
          matching: find.byType(Scaffold),
        );
        final behind =
            tester.widget<Scaffold>(scaffold.first).backgroundColor ??
            AppColors.background;
        expect(
          fill != behind || (side.width > 0 && side.color != behind),
          isTrue,
          reason: '$screen: fill $fill, border $side, screen $behind',
        );
        expect(side.width, greaterThan(0), reason: screen);
      }

      final backToLogin = find.byWidgetPredicate(
        (w) => w is AppButton && w.label == l10n.backToLogin,
      );

      // The not-found result: a grey screen.
      await lookUp(tester, always(lookup('not_found')));
      await tester.scrollUntilVisible(
        find.byKey(const Key('result.backToVerify')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expectVisible(find.byKey(const Key('result.backToVerify')), 'not found');
      await shot('screen_result_not_found_actions');

      // Check your email: a white screen.
      final app = await startApp(tester, loggedIn: false);
      await atOneX(tester);
      await logInToCode(app);
      expectVisible(backToLogin, 'check your email');
    });

    uiTest('TC-UI-100 result without the Report button', (tester, shot) async {
      await lookUp(tester, always(lookup('valid')), profile: Roles.auditor);
      await tester.scrollUntilVisible(
        find.text(l10n.verifyAnother),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('result.report')), findsNothing);
      expect(find.byType(ItemDetailsCard), findsOneWidget);
      expect(find.text(l10n.verifyAnother), findsOneWidget);
    });
  });

  group('History', () {
    Future<void> openHistory(FlowApp app) => app.tap(tab(l10n.tabHistory));

    uiTest('TC-UI-107 history: loading', (tester, shot) async {
      // Only the first page is slow: the next pages answer at once.
      var calls = 0;
      await start(
        tester,
        overrides: {
          'GET checks': (r) async {
            if (calls++ == 0) {
              await Future<void>.delayed(const Duration(seconds: 3));
            }
            return FakeBackend.example(
              200,
              'History of checks',
              '200 A later page',
            );
          },
        },
      );
      await tester.tap(tab(l10n.tabHistory));
      await frames(tester);
      expect(find.byKey(const Key('history.search')), findsOneWidget);
      expect(find.byKey(const Key('history.filters')), findsOneWidget);
      expect(loading(), isTrue);
      await shot('screen_history_loading');
      await finish(tester);
    });

    uiTest('TC-UI-108 history: rows and totals', (tester, shot) async {
      final app = await start(tester);
      await openHistory(app);
      expect(find.byKey(const Key('history.search')), findsOneWidget);
      // The result chips with their counts, All chosen: navy, white text.
      expectHistoryChipCounts(tester);
      final all = tester.widget<CountChip>(
        find.byKey(const Key('history.chip.all')),
      );
      expect(all.selected, isTrue);
      expect(
        tester
            .widget<Material>(
              find
                  .descendant(
                    of: find.byKey(const Key('history.chip.all')),
                    matching: find.byType(Material),
                  )
                  .first,
            )
            .color,
        AppColors.primary,
      );
      // Chips under the search, starting at the screen side.
      final search = tester.getRect(find.byKey(const Key('history.filters')));
      final chip = tester.getRect(find.byKey(const Key('history.chip.all')));
      expect(chip.top, greaterThan(search.bottom));
      expect(chip.left, AppSpacing.screen);
      // A row: the serial and its badge; batch, day, and time; the grey
      // sentence; the way and the reference.
      final tile = find.byType(CheckTile).first;
      expect(
        find.descendant(
          of: tile,
          matching: find.byKey(const Key('checkTile.sentence')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: tile,
          matching: find.textContaining('Batch B-1042'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('checkTile.number')), findsNothing);
      // Every row names its official: always the one logged in (FR-HIS-04).
      expect(find.textContaining('Checked by '), findsWidgets);
      await shot('screen_history');
    });

    uiTest('TC-UI-109 history: empty', (tester, shot) async {
      final app = await start(
        tester,
        overrides: {
          'GET checks': (_) =>
              FakeBackend.example(200, 'History of checks', '200 A later page'),
        },
      );
      await openHistory(app);
      expect(find.text(l10n.historyEmptyTitle), findsOneWidget);
      // No filter: the official has no check yet (§14.2).
      expect(find.text(l10n.historyNoChecksYet), findsOneWidget);
      await shot('screen_history_empty');
    });

    uiTest('TC-UI-110 history: failed', (tester, shot) async {
      final app = await start(
        tester,
        overrides: {
          'GET checks': always(
            apiError(500, 'internal_error', requestId: 'req-hist'),
          ),
        },
      );
      await openHistory(app);
      expect(find.byType(ErrorBanner), findsOneWidget);
      expect(find.text('Reference: req-hist'), findsOneWidget);
      expect(find.text(l10n.retry), findsOneWidget);
      await shot('screen_history_error');
    });

    uiTest('TC-UI-111 history: filters', (tester, shot) async {
      final app = await start(tester, profile: Roles.supervisor);
      await openHistory(app);
      await app.tap(find.byKey(const Key('history.filters')));
      for (final t in [
        l10n.sessionGenuine,
        l10n.sessionInvalid,
        l10n.wayQr,
        l10n.waySerial,
        l10n.historyPickDates,
        l10n.historyApply,
      ]) {
        expect(find.text(t), findsWidgets, reason: t);
      }
      await shot('screen_history_filters');
    });

    uiTest('TC-UI-112 history: item tracking', (tester, shot) async {
      final app = await start(tester);
      await openHistory(app);
      await app.enter(const Key('history.search'), '1000001');
      await app.settleAfter(const Duration(milliseconds: 500));
      expectTrackingLog('1000001');
      // The item card, then the log title, then the numbered checks.
      final card = tester.getRect(find.byKey(const Key('history.itemCard')));
      final title = tester.getRect(
        find.byKey(const Key('history.trackingLog')),
      );
      final first = tester.getRect(find.byType(CheckTile).first);
      expect(card.bottom, lessThan(title.top));
      expect(title.bottom, lessThanOrEqualTo(first.top));
      expect(find.text('01'), findsOneWidget);
      expect(find.text(l10n.historyCheckCount(120)), findsOneWidget);
      await shot('screen_history_tracking');
    });
  });
}
