import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/services/media/photo_service.dart';
import 'package:ziska_verify/core/utils/reference_display.dart';
import 'package:ziska_verify/features/incidents/presentation/widgets/photo_slots.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/widgets/app_card.dart';
import 'package:ziska_verify/shared/widgets/app_dialog.dart';
import 'package:ziska_verify/shared/widgets/app_pill.dart';
import 'package:ziska_verify/shared/widgets/error_banner.dart';

import '../fakes/roles.dart';
import '../fakes/scripted_adapter.dart';
import '../flow/harness.dart';
import 'ui_helpers.dart';

/// Section C, part 3 of docs/test-cases/15-ui.md: Report incident, My
/// reports, Profile, and the bottom bar in each state, through the flow
/// harness and the fake backend (TC-UI-114 … -120, -130 … -133).
void main() {
  setUpAll(loadUiFonts);
  hideFlavourRibbon();
  final l10n = lookupAppLocalizations(const Locale('en'));
  const photosPath = 'incidents/1042/photos';

  Future<FlowApp> start(
    WidgetTester tester, {
    Map<String, dynamic>? profile,
    Map<String, Answer> overrides = const {},
  }) async {
    final app = await startApp(tester, profile: profile, overrides: overrides);
    await atOneX(tester);
    return app;
  }

  Future<void> openTile(FlowApp app, Key key) async {
    await app.tester.scrollUntilVisible(
      find.byKey(key),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await app.tap(find.byKey(key));
  }

  group('Report Incident', () {
    /// The report screen's own list (not the Verify list under it).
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

    /// Scrolls the report list to its end, where File report is built.
    Future<void> toEnd(WidgetTester tester, Finder list) async {
      final button = find.byKey(const Key('report.submit'));
      for (var i = 0; i < 10 && button.evaluate().isEmpty; i++) {
        final position = tester.state<ScrollableState>(list).position;
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
      }
    }

    Future<FlowApp> openReport(
      WidgetTester tester, {
      Map<String, Answer> overrides = const {},
    }) async {
      final app = await start(tester, overrides: overrides);
      await openTile(app, const Key('verify.tool.report'));
      return app;
    }

    Future<void> addPhoto(FlowApp app) async {
      await app.tap(find.byKey(const Key('report.addPhoto')));
      await app.tapText('Choose from Gallery');
    }

    uiTest('TC-UI-114 report incident', (tester, shot) async {
      final app = await openReport(tester);
      expect(find.text(l10n.reportWhenNotNeeded), findsOneWidget);
      expect(find.byKey(const Key('report.note')), findsOneWidget);
      expect(find.byKey(const Key('report.retailUser')), findsOneWidget);
      expect(find.byKey(const Key('report.addPhoto')), findsOneWidget);
      await shot('screen_report');
      await toEnd(tester, reportList(tester));
      expect(app.enabled(const Key('report.submit')), isFalse);
    });

    // Spec gap 11 (the user's decision of 2026-12-06): a refused camera is
    // said in the usual message, with Open Settings.
    uiTest('TC-UI-268 report: the camera refused', (tester, shot) async {
      final app = await openReport(tester);
      app.photos.problem = PhotoProblem.cameraDenied;
      await app.tap(find.byKey(const Key('report.addPhoto')));
      await app.tap(find.byKey(const Key('photo.source.camera')));
      expect(find.text(l10n.reportCameraDenied), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text(l10n.openSettings),
        ),
        findsOneWidget,
      );
      await shot('screen_report_camera_denied');
    });

    uiTest('TC-UI-115 report incident with links', (tester, shot) async {
      final app = await start(tester);
      await app.enter(const Key('verify.input'), '1000001');
      await app.tap(find.byKey(const Key('verify.submit')));
      await app.tap(find.byKey(const Key('result.report')));
      await app.tap(find.byKey(const Key('report.retailUser')));
      await app.tapText('Rahim Store');
      expect(find.text(l10n.reportCheckLabel), findsWidgets);
      expect(
        find.textContaining(
          ReferenceDisplay.shown ? 'MA-2026-' : 'Linked to this report',
        ),
        findsWidgets,
      );
      expect(find.text('Rahim Store'), findsOneWidget);
      // Each link can be removed.
      expect(find.byIcon(LucideIcons.x), findsNWidgets(2));
      await shot('screen_report_linked');
    });

    uiTest('TC-UI-116 report filed', (tester, shot) async {
      var n = 0;
      final app = await openReport(
        tester,
        overrides: {
          'POST $photosPath': (_) => switch (n++) {
            0 => ok({'n': 1}, status: 201),
            1 => apiError(500, 'internal_error'),
            _ => apiError(
              409,
              'conflict',
              message: 'The report has 3 photos already.',
            ),
          },
        },
      );
      final list = reportList(tester);
      for (var i = 0; i < 3; i++) {
        await addPhoto(app);
      }
      await app.enter(const Key('report.note'), 'Seal is cut');
      await toEnd(tester, list);
      await app.tap(find.byKey(const Key('report.submit')));
      expect(find.text(l10n.reportFiled(1042)), findsOneWidget);
      expect(find.text('Photo 1'), findsOneWidget);
      expect(find.text(l10n.reportPhotoFailedRetry), findsOneWidget);
      expect(find.text(l10n.reportPhotoConflict), findsOneWidget);
      expect(find.text(l10n.reportDone), findsOneWidget);
      await shot('screen_report_filed');

      // The photo not sent, opened large (TC-UI-257, N24).
      final tile = find.byKey(const Key('report.photo.1'));
      await tester.tapAt(tester.getTopLeft(tile) + const Offset(12, 12));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('photo.preview')), findsOneWidget);
      await shot('screen_report_preview');
    });

    // TC-UI-259: the photos in a card; each photo stays visible, with a
    // badge for its state, its corner button and a caption (the user's
    // decision of 2026-12-03, final.md §19 N24, step R3).
    uiTest('TC-UI-259 the photos card: each photo visible with its state', (
      tester,
      _,
    ) async {
      var n = 0;
      final app = await openReport(
        tester,
        overrides: {
          'POST $photosPath': (_) => switch (n++) {
            0 => ok({'n': 1}, status: 201),
            1 => apiError(500, 'internal_error'),
            _ => apiError(
              409,
              'conflict',
              message: 'The report has 3 photos already.',
            ),
          },
        },
      );
      final list = reportList(tester);
      Finder tile(int i) => find.byKey(Key('report.photo.$i'));
      Finder inTile(int i, Finder f) =>
          find.descendant(of: tile(i), matching: f);
      final badge = find.byKey(const Key('report.photo.0.badge'));
      Color badgeOf(int i) =>
          (tester
                      .widget<DecoratedBox>(
                        find.byKey(Key('report.photo.$i.badge')),
                      )
                      .decoration
                  as BoxDecoration)
              .color!;
      // The photo is not covered: no dark layer over it.
      Finder cover(int i) => inTile(
        i,
        find.byWidgetPredicate(
          (w) =>
              w is ColoredBox &&
              w.color.withValues(alpha: 1) == AppColors.scrim,
        ),
      );
      void expectTouch(Finder button) {
        final size = tester.getSize(
          find.ancestor(of: button, matching: find.byType(IconButton)).first,
        );
        expect(size.width, greaterThanOrEqualTo(kMinInteractiveDimension));
        expect(size.height, greaterThanOrEqualTo(kMinInteractiveDimension));
      }

      // Before filing: Remove at the corner, no badge, Add, one empty place.
      await addPhoto(app);
      expect(cover(0), findsNothing);
      expect(badge, findsNothing);
      expect(inTile(0, find.byTooltip(l10n.removeItem)), findsOneWidget);
      expectTouch(inTile(0, find.byTooltip(l10n.removeItem)));
      expect(find.byKey(const Key('report.addPhoto')), findsOneWidget);
      expect(find.byKey(const Key('report.photo.empty')), findsOneWidget);
      // Three places, one row.
      expect(
        tester.getRect(find.byKey(const Key('report.photo.empty'))).top,
        tester.getRect(tile(0)).top,
      );
      await addPhoto(app);
      await addPhoto(app);
      expect(find.byKey(const Key('report.addPhoto')), findsNothing);
      expect(find.byKey(const Key('report.photo.empty')), findsNothing);

      await app.enter(const Key('report.note'), 'Seal is cut');
      await toEnd(tester, list);
      await app.tap(find.byKey(const Key('report.submit')));
      final card = find.byKey(const Key('report.photos'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      expect(tester.widget(card), isA<AppCard>());
      expect(
        find.descendant(
          of: card,
          matching: find.text(l10n.reportPhotosLabel.toUpperCase()),
        ),
        findsOneWidget,
      );
      // Three places taken of three.
      expect(
        find.descendant(
          of: card,
          matching: find.text(l10n.reportPhotoCount(3, 3)),
        ),
        findsOneWidget,
      );

      // Sent: green, nothing at the corner, "Photo 1".
      expect(cover(0), findsNothing);
      expect(badgeOf(0), AppColors.success);
      expect(inTile(0, find.byType(IconButton)), findsNothing);
      expect(inTile(0, find.text('Photo 1')), findsOneWidget);
      // Not sent: red, Send Again at the corner, "Not sent."
      expect(cover(1), findsNothing);
      expect(badgeOf(1), AppColors.danger);
      final again = inTile(1, find.byTooltip(l10n.reportSendAgain));
      expect(again, findsOneWidget);
      expectTouch(again);
      expect(inTile(1, find.text(l10n.reportPhotoFailedRetry)), findsOneWidget);
      // Refused: red, Remove at the corner, the reason.
      expect(cover(2), findsNothing);
      expect(badgeOf(2), AppColors.danger);
      expect(inTile(2, find.byTooltip(l10n.removeItem)), findsOneWidget);
      expect(inTile(2, find.text(l10n.reportPhotoConflict)), findsOneWidget);

      // The corner sends it again in one tap.
      final sent = app.backend.sent('POST', photosPath).length;
      await app.tap(again);
      expect(app.backend.sent('POST', photosPath), hasLength(sent + 1));
    });

    // TC-UI-260: the form in three cards, its button pinned under it and
    // above the keyboard (the user's decision of 2026-12-03, final.md §19
    // N24, step R4).
    uiTest('TC-UI-260 report: the form in cards, its button pinned', (
      tester,
      _,
    ) async {
      final app = await start(tester, profile: Roles.supervisor);
      await openTile(app, const Key('verify.tool.report'));
      final note = find.byKey(const Key('report.card.note'));
      final links = find.byKey(const Key('report.card.links'));
      final photos = find.byKey(const Key('report.photos'));
      // Three cards, in order.
      for (final card in [note, links, photos]) {
        expect(tester.widget(card), isA<AppCard>());
      }
      expect(tester.getRect(note).bottom, lessThan(tester.getRect(links).top));
      expect(
        tester.getRect(links).bottom,
        lessThan(tester.getRect(photos).top),
      );
      expect(
        find.descendant(
          of: note,
          matching: find.byKey(const Key('report.note')),
        ),
        findsOneWidget,
      );
      for (final key in ['report.check', 'report.retailUser']) {
        expect(
          find.descendant(of: links, matching: find.byKey(Key(key))),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(of: links, matching: find.byType(Divider)),
        findsOneWidget,
      );

      // File Report: in the bar, outside the scroll, at the bottom.
      final bar = find.byKey(const Key('report.bar'));
      Finder inBar(String key) =>
          find.descendant(of: bar, matching: find.byKey(Key(key)));
      final submit = find.byKey(const Key('report.submit'));
      expect(inBar('report.submit'), findsOneWidget);
      expect(
        find.ancestor(of: submit, matching: find.byType(Scrollable)),
        findsNothing,
      );
      final height =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;
      expect(tester.getRect(bar).bottom, moreOrLessEquals(height));
      // With the keyboard up, it rides above it.
      tester.view.viewInsets = FakeViewPadding(
        bottom: 300 * tester.view.devicePixelRatio,
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(bar).bottom, moreOrLessEquals(height - 300));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      // Filed: Done in the bar; nothing linked, so no links card.
      await app.enter(const Key('report.note'), 'Seal is cut');
      await app.tap(submit);
      expect(inBar('report.done'), findsOneWidget);
      expect(submit, findsNothing);
      expect(links, findsNothing);
      expect(note, findsOneWidget);
    });

    uiTest('TC-UI-117 report: filing failed', (tester, shot) async {
      final app = await openReport(
        tester,
        overrides: {
          'POST incidents': always(
            apiError(404, 'not_found', requestId: 'req-rep'),
          ),
        },
      );
      final list = reportList(tester);
      await app.enter(const Key('report.note'), 'Seal is cut');
      await toEnd(tester, list);
      await app.tap(find.byKey(const Key('report.submit')));
      expect(find.text(l10n.errorNotAvailable), findsOneWidget);
      expect(find.text('Reference: req-rep'), findsOneWidget);
      // The banner is scrolled into view, above the pinned button (N24, R4).
      expect(
        tester.getRect(find.byKey(const Key('report.filingFailure'))).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.byKey(const Key('report.bar'))).top,
        ),
      );
      await shot('screen_report_error');
    });
  });

  group('My Reports', () {
    Map<String, Object?> report(int id) => {
      'id': id,
      'at': '2026-11-1${id % 10}T04:30:00Z',
      'note': 'Seal is cut on box $id',
      'photos': id % 3,
      'check_ref': id.isEven ? 'MA-2026-000$id' : null,
      'retail_user': id.isEven ? {'id': '9d2e', 'name': 'Rahim Store'} : null,
    };

    ScriptedAnswer reports(List<Map<String, Object?>> list) =>
        ok({'reports': list, 'next_cursor': null});

    Future<FlowApp> openMyReports(WidgetTester tester, Answer answer) async {
      final app = await start(tester, overrides: {'GET incidents': answer});
      await openTile(app, const Key('verify.tool.myReports'));
      return app;
    }

    uiTest('TC-UI-118 my reports', (tester, shot) async {
      await openMyReports(
        tester,
        always(reports([report(1042), report(1041), report(1040)])),
      );
      expect(find.textContaining('1042'), findsWidgets);
      expect(find.text('Seal is cut on box 1042'), findsOneWidget);
      expect(find.textContaining('Rahim Store'), findsWidgets);
      expect(find.byKey(const Key('reports.new')), findsOneWidget);
      await shot('screen_my_reports');
    });

    uiTest('TC-UI-119 my reports: empty', (tester, shot) async {
      await openMyReports(tester, always(reports([])));
      expect(find.text(l10n.myReportsEmpty), findsOneWidget);
      await shot('screen_my_reports_empty');
    });

    uiTest('TC-UI-120 my reports: failed', (tester, shot) async {
      await openMyReports(
        tester,
        always(apiError(500, 'internal_error', requestId: 'req-mine')),
      );
      expect(find.byType(ErrorBanner), findsOneWidget);
      expect(find.text('Reference: req-mine'), findsOneWidget);
      expect(find.text(l10n.retry), findsOneWidget);
      await shot('screen_my_reports_error');
    });

    // TC-UI-262: a report's card: "Report 1042" and the date, the note, a
    // line, then three photo slots with the count and what it links; no
    // photo is loaded, the app has none (the user's decision of
    // 2026-12-03, final.md §19 N24, step M1).
    uiTest('TC-UI-262 my reports: a report card', (tester, _) async {
      await openMyReports(
        tester,
        always(
          reports([
            report(1042),
            report(1041),
            {...report(1040), 'photos': 3},
          ]),
        ),
      );
      Finder inCard(int id, Finder f) => find.descendant(
        of: find.byKey(Key('reports.row.$id')),
        matching: f,
      );
      final title = inCard(1042, find.text(l10n.myReportsReportTitle(1042)));
      final note = inCard(1042, find.text('Seal is cut on box 1042'));
      final line = inCard(1042, find.byType(Divider));
      final slots = inCard(1042, find.byType(PhotoSlots));
      expect(title, findsOneWidget);
      expect(find.text('#1042'), findsNothing);
      expect(line, findsOneWidget);
      // In order: the title, the note, the line, the slots.
      expect(tester.getRect(title).bottom, lessThan(tester.getRect(note).top));
      expect(tester.getRect(note).bottom, lessThan(tester.getRect(line).top));
      expect(tester.getRect(line).bottom, lessThan(tester.getRect(slots).top));

      // Three slots, one filled for each photo, the count beside them.
      // The fixture gives a report id % 3 photos: 1042 has 1, 1041 none.
      for (final (id, count) in [(1042, 1), (1041, 0), (1040, 3)]) {
        final filled = inCard(id, find.byKey(const Key('photoSlots.filled')));
        final empty = inCard(id, find.byKey(const Key('photoSlots.empty')));
        expect(filled, findsNWidgets(count), reason: '$id');
        expect(empty, findsNWidgets(3 - count), reason: '$id');
        expect(
          tester.getSize((count == 0 ? empty : filled).first),
          const Size.square(PhotoSlots.small),
        );
        expect(
          inCard(id, find.text(l10n.myReportsPhotos(count))),
          findsOneWidget,
        );
        // Never a picture: the app cannot download one (FR-INC-06).
        expect(inCard(id, find.byType(Image)), findsNothing);
      }

      // What it links: the check (its reference, or "Check Linked" while
      // it is hidden, N20) and the retail user; nothing for 1041.
      expect(
        inCard(
          1042,
          find.text(
            ReferenceDisplay.shown
                ? 'MA-2026-0001042'
                : l10n.myReportsCheckLinked,
          ),
        ),
        findsOneWidget,
      );
      expect(inCard(1042, find.text('Rahim Store')), findsOneWidget);
      expect(inCard(1041, find.text('Rahim Store')), findsNothing);
      expect(inCard(1041, find.text(l10n.myReportsCheckLinked)), findsNothing);
    });

    // TC-UI-263: a report opens in full in a dialog, not a bottom sheet:
    // its title, time, the whole note, its photos as 56 px slots with the
    // count and why they do not open, then what it links (the user's
    // decision of 2026-12-03, final.md §19 N24, step M2).
    uiTest('TC-UI-263 my reports: a report opens in a dialog', (
      tester,
      shot,
    ) async {
      const long =
          'The seal is cut and the label is blurred on every box of the '
          'batch; the shop says the boxes came this way from the supplier.';
      final app = await openMyReports(
        tester,
        always(
          reports([
            {...report(1042), 'note': long},
            report(1041),
          ]),
        ),
      );
      final detail = find.byKey(const Key('reports.detail'));
      Finder inDetail(Finder f) => find.descendant(of: detail, matching: f);

      await app.tap(find.byKey(const Key('reports.row.1042')));
      expect(tester.widget(detail), isA<AppDialog>());
      expect(find.byType(BottomSheet), findsNothing);
      expect(
        inDetail(find.text(l10n.myReportsReportTitle(1042))),
        findsOneWidget,
      );
      // The whole note, never cut.
      final note = tester.widget<SelectableText>(
        inDetail(find.byType(SelectableText)),
      );
      expect(note.data, long);
      expect(note.maxLines, isNull);
      // Its photos: three 56 px slots, one filled, the count, and why they
      // do not open (FR-INC-06); never a picture.
      final filled = inDetail(find.byKey(const Key('photoSlots.filled')));
      expect(filled, findsOneWidget);
      expect(
        inDetail(find.byKey(const Key('photoSlots.empty'))),
        findsNWidgets(2),
      );
      expect(tester.getSize(filled), const Size.square(PhotoSlots.large));
      expect(inDetail(find.text(l10n.myReportsPhotos(1))), findsOneWidget);
      expect(inDetail(find.text(l10n.myReportsPhotosClosed)), findsOneWidget);
      expect(inDetail(find.byType(Image)), findsNothing);
      // What it links.
      expect(
        inDetail(
          find.text(
            ReferenceDisplay.shown ? 'MA-2026-0001042' : l10n.reportCheckLinked,
          ),
        ),
        findsOneWidget,
      );
      expect(inDetail(find.text('Rahim Store')), findsOneWidget);
      await shot('screen_my_reports_detail');

      // X closes it; a report with no links has no links part.
      await app.tap(find.byKey(const Key('dialog.close')));
      expect(detail, findsNothing);
      await app.tap(find.byKey(const Key('reports.row.1041')));
      expect(inDetail(find.text(l10n.myReportsPhotos(0))), findsOneWidget);
      expect(
        inDetail(find.byKey(const Key('reports.detail.check'))),
        findsNothing,
      );
      expect(
        inDetail(find.byKey(const Key('reports.detail.retailUser'))),
        findsNothing,
      );
    });
  });

  group('Profile', () {
    Future<FlowApp> openProfile(
      WidgetTester tester, {
      Map<String, dynamic>? profile,
      Map<String, Answer> overrides = const {},
    }) async {
      final app = await start(tester, profile: profile, overrides: overrides);
      await app.tap(tab(l10n.tabProfile));
      return app;
    }

    /// The count of the card [label]; `null` for a skeleton.
    String? statCount(WidgetTester tester, String label) {
      final card = find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label != null,
        ),
      );
      final text = tester.widget<Semantics>(card.first).properties.label!;
      return text == label ? null : text.substring(label.length + 2);
    }

    Iterable<RequestOptions> countRequests(FlowApp app) => app.backend
        .sent('GET', 'checks')
        .where((r) => '${r.queryParameters['limit']}' == '1');

    uiTest('TC-UI-130 profile', (tester, shot) async {
      final app = await openProfile(tester);
      expect(find.text('Asha Rao'), findsOneWidget);
      expect(find.text('AR'), findsOneWidget);
      // The Figma layout: the white identity card reaches up into the navy
      // band; the avatar stands over the card's top edge; the role is a
      // green pill.
      final card = tester.getRect(find.byKey(const Key('profile.identity')));
      final avatar = tester.getRect(find.byKey(const Key('profile.avatar')));
      expect(avatar.top, lessThan(card.top));
      expect(avatar.bottom, greaterThan(card.top));
      expect(card.left, AppSpacing.screen);
      expect(card.right, phone.width - AppSpacing.screen);
      // The role: the app's pill in the success tone (final.md §19 N12).
      final pill =
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byKey(const Key('profile.role')),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(pill.color, AppPill.colors(PillTone.success).$2);
      // The check counts of the official, asked for once, one check long.
      expect(statCount(tester, l10n.statChecks), '120');
      expect(statCount(tester, l10n.sessionGenuine), '104');
      // Invalid: 6 warnings + 9 not found + 1 not in a batch: 120 = 104 + 16.
      expect(statCount(tester, l10n.sessionInvalid), '16');
      expect(countRequests(app), hasLength(1));
      expect(
        countRequests(app).single.queryParameters.keys.toSet(),
        {'limit'},
      );
      expect(drawnStyle(tester, find.text('104')).color, AppColors.success);
      expect(drawnStyle(tester, find.text('16')).color, AppColors.danger);
      expect(find.text(l10n.organisationLabel), findsOneWidget);
      expect(find.text(l10n.changePasswordRow), findsOneWidget);
      // The email fits: the label takes only its own width.
      final email = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.text('official@example.com'),
          matching: find.byType(RichText),
        ),
      );
      expect(email.didExceedMaxLines, isFalse);
      await shot('screen_profile');
      await tester.scrollUntilVisible(
        find.byKey(const Key('profile.logout')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text(l10n.appVersionRow), findsOneWidget);
      expect(find.byKey(const Key('profile.logout')), findsOneWidget);
    });

    uiTest('TC-UI-182 profile: no reminder when the password is the '
        "official's own", (tester, _) async {
      await openProfile(tester);
      expect(find.byKey(const Key('profile.passwordPending')), findsNothing);
    });

    uiTest('TC-UI-175 profile: counts loading', (tester, shot) async {
      await openProfile(
        tester,
        overrides: {
          'GET checks': slow(
            (_) =>
                FakeBackend.example(200, 'History of checks', '200 First page'),
            const Duration(seconds: 3),
          ),
        },
      );
      // Grey bars in the cards, no numbers yet.
      expect(statCount(tester, l10n.statChecks), isNull);
      expect(find.text('120'), findsNothing);
      await shot('screen_profile_stats_loading');
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(statCount(tester, l10n.statChecks), '120');
    });

    uiTest('TC-UI-176 profile: counts failed, then Try again', (
      tester,
      shot,
    ) async {
      var calls = 0;
      final app = await openProfile(
        tester,
        overrides: {
          'GET checks': (r) async => calls++ == 0
              ? apiError(500, 'internal_error')
              : FakeBackend.example(200, 'History of checks', '200 First page'),
        },
      );
      expect(find.byKey(const Key('profile.stats.failed')), findsOneWidget);
      expect(find.text(l10n.statsFailed), findsOneWidget);
      expect(find.byKey(const Key('profile.stats')), findsNothing);
      await shot('screen_profile_stats_failed');
      await app.tap(
        find.descendant(
          of: find.byKey(const Key('profile.stats.failed')),
          matching: find.text(l10n.retry),
        ),
      );
      expect(statCount(tester, l10n.statChecks), '120');
    });

    uiTest('TC-UI-177 profile: counts again when the tab comes back', (
      tester,
      _,
    ) async {
      final app = await openProfile(tester);
      expect(countRequests(app), hasLength(1));
      await app.tap(tab(l10n.tabVerify));
      await app.tap(tab(l10n.tabProfile));
      expect(countRequests(app), hasLength(2));
    });

    uiTest('TC-UI-178 profile without History: no counts', (tester, _) async {
      final app = await openProfile(
        tester,
        profile: Roles.retailSellerNoHistory,
      );
      expect(find.byKey(const Key('profile.stats')), findsNothing);
      expect(find.byKey(const Key('profile.stats.failed')), findsNothing);
      expect(find.text(l10n.statChecks), findsNothing);
      expect(app.backend.sent('GET', 'checks'), isEmpty);
    });

    uiTest('TC-UI-131 profile: support not set', (tester, shot) async {
      await openProfile(tester, profile: Roles.noSupport);
      await tester.scrollUntilVisible(
        find.text(l10n.supportNotSet).first,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text(l10n.supportNotSet), findsWidgets);
      await shot('screen_profile_no_support');
    });

    uiTest('TC-UI-132 profile: log out confirm', (tester, shot) async {
      final app = await openProfile(tester);
      await tester.scrollUntilVisible(
        find.byKey(const Key('profile.logout')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await app.tap(find.byKey(const Key('profile.logout')));
      final dialog = find.byType(AlertDialog);
      expect(dialog, findsOneWidget);
      expect(find.text(l10n.logoutConfirmTitle), findsOneWidget);
      expect(find.text(l10n.logoutConfirmBody), findsOneWidget);
      // The destructive confirm is red (showConfirmDialog).
      expect(
        drawnStyle(
          tester,
          find.descendant(of: dialog, matching: find.text(l10n.logout)),
        ).color,
        AppColors.danger,
      );
      await shot('screen_profile_logout');
    });
  });

  uiTest('TC-UI-133 the bar on every tab', (tester, shot) async {
    final app = await start(tester);
    final heights = <double>{};
    for (final (i, label) in [
      l10n.tabVerify,
      l10n.tabHistory,
      l10n.tabProfile,
    ].indexed) {
      await app.tap(tab(label));
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(bar.selectedIndex, i, reason: label);
      expect(drawnStyle(tester, tab(label)).color, AppColors.primary);
      heights.add(tester.getSize(find.byType(NavigationBar)).height);
    }
    expect(heights, hasLength(1));
  });
}
