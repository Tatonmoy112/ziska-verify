import 'dart:async';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/app/config/app_config.dart';
import 'package:ziska_verify/core/utils/reference_display.dart';
import 'package:ziska_verify/features/authentication/presentation/widgets/password_rules.dart';
import 'package:ziska_verify/features/history/presentation/widgets/check_tile.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/domain/entities/scan_session.dart';
import 'package:ziska_verify/features/verification/presentation/screens/lookup_result_screen.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/consumer_check_card.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/distributor_card.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/item_details_card.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/product_picture_card.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/result_entry_cards.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/session_scan_row.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/verification_result_card.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/components/buttons/app_button.dart';
import 'package:ziska_verify/shared/design_system/components/inputs/app_dropdown_field.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_radius.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/app_card.dart';
import 'package:ziska_verify/shared/widgets/app_dialog.dart';
import 'package:ziska_verify/shared/widgets/app_empty_state.dart';
import 'package:ziska_verify/shared/widgets/app_logo.dart';
import 'package:ziska_verify/shared/widgets/app_pill.dart';
import 'package:ziska_verify/shared/widgets/app_spinner.dart';
import 'package:ziska_verify/shared/widgets/gradient_header.dart';
import 'package:ziska_verify/shared/widgets/info_panel.dart';
import 'package:ziska_verify/shared/widgets/navy_app_bar.dart';
import 'package:ziska_verify/shared/widgets/navy_status_bar.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';
import 'package:ziska_verify/shared/widgets/retry_button.dart';

import '../fakes/fake_preferences_service.dart';
import '../fakes/roles.dart';
import '../fakes/scripted_adapter.dart';
import '../flow/harness.dart';
import 'source_scan.dart';
import 'ui_helpers.dart';

/// Sections D (consistency across screens), E (text and fit), and G (the
/// component inventory) of docs/test-cases/15-ui.md (TC-UI-134 … -146,
/// TC-UI-159).
void main() {
  setUpAll(loadUiFonts);
  hideFlavourRibbon();
  final l10n = lookupAppLocalizations(const Locale('en'));

  Future<FlowApp> start(
    WidgetTester tester, {
    Map<String, dynamic>? profile,
    bool loggedIn = true,
    Map<String, Answer> overrides = const {},
    String? language,
  }) async {
    final app = await startApp(
      tester,
      profile: profile,
      loggedIn: loggedIn,
      overrides: overrides,
      preferences: FakePreferencesService(language: language),
    );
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

  Future<void> lookUp(FlowApp app) async {
    await app.enter(const Key('verify.input'), '1000001');
    await app.tap(find.byKey(const Key('verify.submit')));
  }

  /// A `POST lookups` answer (backend DEC-431) with [item] fields, [city]
  /// and the consumers' [consumerTimes] replaced.
  ScriptedAnswer lookup({
    String result = 'valid',
    List<String> reasons = const [],
    Map<String, Object?> product = const {},
    Map<String, Object?> batch = const {},
    String? city = 'Dhaka',
    int consumerTimes = 0,
    // `#keep`: the block from [consumerTimes]; `#missing`: none at all;
    // anything else is sent as it is.
    Object? consumer = #keep,
    // `#missing`: no `distributor` at all; anything else sent as it is.
    Object? distributor = #missing,
  }) => ok({
    'ref': 'MA-2026-000777',
    'result': result,
    'reasons': reasons,
    'at': '2026-11-25T03:14:09Z',
    'city': city,
    if (consumer != #missing)
      'consumer': consumer == #keep
          ? {
              'checked': consumerTimes > 0,
              'times': consumerTimes,
              'first_at': consumerTimes > 0 ? '2026-11-02T08:40:00Z' : null,
              'last_at': consumerTimes > 0 ? '2026-11-20T14:05:12Z' : null,
            }
          : consumer,
    if (distributor != #missing) 'distributor': distributor,
    'item': {
      'serial': '1000001',
      'code': '*****7K2',
      'product': {
        'name': 'Paracetamol 500',
        'generic_name': 'Paracetamol',
        'short_name': 'PCM500',
        'picture_url': null,
        ...product,
      },
      'batch': {
        'number': 'B-1042',
        'made': '2026-01-10',
        'expires': '2027-09-30',
        ...batch,
      },
    },
  });

  /// The History first page with [check] fields and [totals] replaced.
  ScriptedAnswer checks({
    Map<String, Object?> check = const {},
    Map<String, Object?> totals = const {},
  }) => ok({
    'checks': [
      {
        'ref': 'MA-2026-000124',
        'at': '2026-10-28T10:02:11Z',
        'way': 'qr',
        'result': 'valid',
        'reasons': <String>[],
        'serial': '1000001',
        'city': 'Dhaka',
        'product': 'Paracetamol 500',
        'batch': 'B-1042',
        'official': 'Asha Rao',
        ...check,
      },
    ],
    'totals': {
      'total': 120,
      'valid': 80,
      'warning': 30,
      'not_found': 9,
      'unassigned': 1,
      ...totals,
    },
    'next_cursor': null,
  });

  /// Nothing drawn past an edge, and no "null" shown.
  void expectFits(WidgetTester tester) {
    expect(tester.takeException(), isNull);
    expect(find.textContaining('null'), findsNothing);
  }

  /// No text on screen ends with "…": nothing is cut off; only [within],
  /// when given.
  void expectNothingCut(
    WidgetTester tester,
    String screen, {
    Finder? within,
  }) {
    final texts = within == null
        ? find.byType(RichText)
        : find.descendant(of: within, matching: find.byType(RichText));
    final cut = [
      for (final e in texts.evaluate())
        if (e.renderObject case final RenderParagraph p
            when p.didExceedMaxLines && p.attached)
          p.text.toPlainText(),
    ];
    expect(cut, isEmpty, reason: screen);
  }

  group('D. Consistency', () {
    uiTest('TC-UI-134 side padding on every main screen', (
      tester,
      shot,
    ) async {
      final app = await start(tester, profile: Roles.supervisor);

      /// [finder] starts and ends 24 from the screen sides.
      void sides(Finder finder, String screen) {
        final rect = tester.getRect(finder.first);
        expect(rect.left, AppSpacing.screen, reason: screen);
        expect(rect.right, phone.width - AppSpacing.screen, reason: screen);
      }

      Future<void> back() async {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }

      sides(find.byKey(const Key('verify.tool.serials')), 'Check');
      await openTile(app, const Key('verify.tool.serials'));
      sides(find.byKey(const Key('serials.input')), 'Serial Stack');
      await back();
      await openTile(app, const Key('verify.tool.report'));
      // The form is in cards (N24, step R4): the card meets the sides.
      sides(find.byKey(const Key('report.card.note')), 'Report Incident');
      await back();
      await openTile(app, const Key('verify.tool.myReports'));
      sides(
        find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith('reports.row.'),
        ),
        'My Reports',
      );
      await back();
      await app.tap(tab(l10n.tabHistory));
      final search = tester.getRect(find.byKey(const Key('history.search')));
      final filters = tester.getRect(find.byKey(const Key('history.filters')));
      expect(search.left, AppSpacing.screen, reason: 'History search');
      expect(
        search.right,
        phone.width - AppSpacing.screen,
        reason: 'History search',
      );
      // The filters are inside the box, at its end (P-94).
      expect(
        filters.right,
        lessThanOrEqualTo(search.right),
        reason: 'History filters',
      );
      sides(
        find.descendant(
          of: find.byType(CheckTile),
          matching: find.byType(AppCard),
        ),
        'History rows',
      );
      await app.tap(tab(l10n.tabProfile));
      await tester.scrollUntilVisible(
        find.byKey(const Key('profile.logout')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      sides(find.byKey(const Key('profile.logout')), 'Profile');
    });

    test('TC-UI-135 every main action is an AppButton', () {
      expect(
        scan(
          RegExp(r'\b(FilledButton|ElevatedButton|OutlinedButton)\b[.(]'),
          except: {
            'lib/shared/design_system/components/buttons/app_button.dart',
          },
        ),
        isEmpty,
      );
    });

    test('TC-UI-136 every text field is a design-system field', () {
      expect(
        sources().keys
            .where(
              (p) =>
                  !p.startsWith('lib/shared/design_system/components/inputs/'),
            )
            .expand((p) => scan(RegExp(r'\b(TextField|TextFormField)\(')))
            .where(
              (l) =>
                  !l.startsWith('lib/shared/design_system/components/inputs/'),
            )
            .toSet(),
        isEmpty,
      );
    });

    uiTest('TC-UI-137 every field label in capitals', (tester, shot) async {
      /// The text just above [field], left-aligned with it: its label.
      void expectLabel(Finder field, String screen) {
        final box = tester.getRect(field);
        final labels = [
          for (final e in find.byType(Text).evaluate())
            if (tester.getRect(find.byWidget(e.widget)) case final r
                when r.bottom <= box.top + 1 &&
                    box.top - r.bottom <= AppSpacing.md &&
                    (r.left - box.left).abs() <= 1)
              e.widget as Text,
        ];
        expect(labels, isNotEmpty, reason: '$screen: $field');
        final label = labels.last;
        expect(label.data, label.data!.toUpperCase(), reason: screen);
        expect(
          label.style?.fontSize,
          AppTypography.fieldLabel.fontSize,
          reason: screen,
        );
        expect(
          label.style?.letterSpacing,
          AppTypography.fieldLabel.letterSpacing,
          reason: screen,
        );
      }

      void labels(List<String> keys, String screen) {
        for (final k in keys) {
          expectLabel(find.byKey(Key(k)), screen);
        }
      }

      var app = await start(tester, loggedIn: false);
      labels(['login.email', 'login.password'], 'Login');
      await logInToCode(app);
      labels(['verify.code'], 'Check Your Email');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await app.tapText(l10n.forgotPassword);
      labels(['forgot.email'], 'Forgot Password');
      await app.enter(const Key('forgot.email'), 'official@example.com');
      await app.tap(find.byKey(const Key('forgot.submit')));
      labels(['reset.code', 'reset.new', 'reset.repeat'], 'Reset Password');

      app = await start(
        tester,
        profile: {...Roles.supervisor, 'must_change_password': true},
      );
      labels(['change.old', 'change.new', 'change.repeat'], 'Set password');

      app = await start(tester, profile: Roles.supervisor);
      labels(['verify.input'], 'Check');
      await openTile(app, const Key('verify.tool.serials'));
      labels(['serials.input'], 'Serial Stack');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await openTile(app, const Key('verify.tool.report'));
      labels(['report.note'], 'Report Incident');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      app = await start(tester, loggedIn: false);
      await app.tapText(l10n.requestAccessButton);
      labels([
        'access.name',
        'access.role',
        'access.password',
        'access.email',
      ], 'Sign Up');
    });

    // TC-UI-199 … -201: every input is the Login field (the user's
    // decision of 2026-11-30, final.md §19 N12): the same box height and
    // text, a leading icon on a one-line field.
    final heights = <String, double>{};

    /// The box of the input [key] names (a TextField or a dropdown).
    InputDecorator boxOf(WidgetTester tester, String key) =>
        tester.widget<InputDecorator>(
          find
              .descendant(
                of: find.byKey(Key(key)),
                matching: find.byType(InputDecorator),
              )
              .first,
        );
    double heightOf(WidgetTester tester, String key) => tester
        .getSize(
          find
              .descendant(
                of: find.byKey(Key(key)),
                matching: find.byType(InputDecorator),
              )
              .first,
        )
        .height;

    void sameBox(WidgetTester tester, List<String> keys, String screen) {
      for (final k in keys) {
        heights['$screen $k'] = heightOf(tester, k);
        expect(
          boxOf(tester, k).decoration.prefixIcon,
          isNotNull,
          reason: '$screen $k: a one-line field has a leading icon',
        );
      }
    }

    uiTest('TC-UI-199 every one-line input: one height, an icon', (
      tester,
      _,
    ) async {
      heights.clear();
      var app = await start(tester, loggedIn: false);
      sameBox(tester, ['login.email', 'login.password'], 'Login');
      await logInToCode(app);
      sameBox(tester, ['verify.code'], 'Check Your Email');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await app.tapText(l10n.forgotPassword);
      sameBox(tester, ['forgot.email'], 'Forgot Password');
      await app.enter(const Key('forgot.email'), 'official@example.com');
      await app.tap(find.byKey(const Key('forgot.submit')));
      sameBox(
        tester,
        ['reset.code', 'reset.new', 'reset.repeat'],
        'Reset Password',
      );
      app = await start(
        tester,
        profile: {...Roles.supervisor, 'must_change_password': true},
      );
      sameBox(
        tester,
        ['change.old', 'change.new', 'change.repeat'],
        'Set password',
      );
      app = await start(tester, profile: Roles.supervisor);
      sameBox(tester, ['verify.input'], 'Check');
      app = await start(tester, loggedIn: false);
      await app.tapText(l10n.requestAccessButton);
      sameBox(
        tester,
        ['access.name', 'access.role', 'access.password', 'access.email'],
        'Sign Up',
      );
      final login = heights['Login login.email']!;
      for (final MapEntry(key: where, value: h) in heights.entries) {
        expect(h, moreOrLessEquals(login, epsilon: 0.5), reason: where);
      }
    });

    uiTest('TC-UI-200 the dropdown, the searches and the dates match', (
      tester,
      _,
    ) async {
      var app = await start(tester, loggedIn: false);
      final field = heightOf(tester, 'login.email');
      // The role: the typed text's style, a Lucide chevron.
      await app.tapText(l10n.requestAccessButton);
      expect(heightOf(tester, 'access.role'), moreOrLessEquals(field));
      expect(find.byIcon(Icons.arrow_drop_down), findsNothing);
      expect(find.byIcon(LucideIcons.chevronDown), findsOneWidget);

      // History: the search, then the filter sheet's dates.
      app = await start(tester);
      await app.tap(tab(l10n.tabHistory));
      expect(heightOf(tester, 'history.search'), moreOrLessEquals(field));
      expect(
        tester.widget<TextField>(find.byKey(const Key('history.search'))).style,
        AppTypography.body,
      );
      await app.tap(find.byKey(const Key('history.filters')));
      expect(heightOf(tester, 'history.dates'), moreOrLessEquals(field));
      expect(
        boxOf(tester, 'history.dates').decoration.prefixIcon,
        isNotNull,
      );
      expect(find.text(l10n.historyPickDates), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Sessions: the same date field, with its label.
      await app.tap(find.text(l10n.sessionsTitle));
      expect(heightOf(tester, 'sessions.dates'), moreOrLessEquals(field));
      expect(find.text(l10n.historyDates.toUpperCase()), findsOneWidget);

      // A picker's search: 24 from the dialog's side (TC-UI-261), and a
      // clear button once typed.
      app = await start(tester, profile: Roles.supervisor);
      await openTile(app, const Key('verify.tool.report'));
      await app.tap(find.byKey(const Key('report.check')));
      final search = find.byKey(const Key('checkPicker.search'));
      final dialog = tester.getRect(
        find
            .descendant(
              of: find.byType(AppDialog),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(tester.getRect(search).left, dialog.left + AppSpacing.screen);
      expect(heightOf(tester, 'checkPicker.search'), moreOrLessEquals(field));
      await app.enter(const Key('checkPicker.search'), '1000');
      expect(
        find.descendant(of: search, matching: find.byIcon(LucideIcons.x)),
        findsOneWidget,
      );
    });

    test('TC-UI-201 no input is built outside the input components', () {
      // A dropdown and a date-range picker as well as a text field
      // (TC-UI-136): only lib/shared/design_system/components/inputs/.
      final left = [
        for (final MapEntry(key: path, value: text) in sources().entries)
          if (!path.contains('shared/design_system/components/inputs/'))
            for (final p in [
              'DropdownButtonFormField',
              'DropdownButton<',
              'DropdownMenu<',
              'showDateRangePicker(',
              'showDatePicker(',
            ])
              if (text.contains(p)) '$path: $p',
      ];
      expect(left, isEmpty);
    });

    test('TC-UI-138 one error banner look', () {
      // The error box is drawn only by ErrorBanner (and the not-found
      // result card, a result, not an error); a reference line only inside
      // it, or on the splash's full-screen error.
      expect(
        scan(
          RegExp(r'AppColors\.dangerBackground'),
          except: {
            'lib/shared/widgets/error_banner.dart',
            // The danger panel ErrorBanner is drawn with (final.md §19 N12).
            'lib/shared/widgets/info_panel.dart',
            'lib/features/verification/presentation/widgets/verification_result_card.dart',
            'lib/shared/design_system/components/buttons/app_button.dart',
          },
        ),
        isEmpty,
      );
      expect(
        scan(
          RegExp(r'\bReferenceText\('),
          except: {
            'lib/shared/widgets/error_banner.dart',
            'lib/shared/widgets/reference_text.dart',
            'lib/features/authentication/presentation/screens/splash_screen.dart',
          },
        ),
        isEmpty,
      );
    });

    test('TC-UI-139 one empty state look', () {
      // Every "nothing here" text is the title or body of an empty state
      // (AppEmptyState, or AppPaginatedList's emptyTitle and emptyBody,
      // which builds one). The serial stack's empty-list text is the
      // form's instruction under the field, not a list.
      final key = RegExp(
        r'l10n\.([a-zA-Z]*(Empty[A-Za-z]*|NoAttention|noFeatures[A-Za-z]*|NoRoles))',
      );
      final found = <String>[];
      for (final MapEntry(key: path, value: text) in sources().entries) {
        for (final m in key.allMatches(text)) {
          final name = m.group(1)!;
          if (name == 'bulkEmpty' || name == 'inputEmpty') continue;
          final before = text.substring(
            (m.start - 300).clamp(0, m.start),
            m.start,
          );
          final inEmptyState =
              before.contains('AppEmptyState(') ||
              // Directly, or one of the texts a choice in the argument
              // picks (no comma: still the same argument).
              RegExp(r'empty(Title|Body):[^,]*$').hasMatch(before);
          if (!inEmptyState) found.add('$path: $name');
        }
      }
      expect(found, isEmpty);
    });

    uiTest('TC-UI-140 logout confirmation follows the design tokens', (
      tester,
      shot,
    ) async {
      final app = await start(tester, profile: Roles.supervisor);
      await app.tap(tab(l10n.tabProfile));
      await app.tap(find.byKey(const Key('profile.logout')));
      final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
      // One line on every phone (N19).
      expect((dialog.title! as OneLineText).data, l10n.logoutConfirmTitle);
      expect(
        drawnStyle(tester, find.text(l10n.logoutConfirmTitle)).fontSize,
        AppTypography.headline.fontSize,
      );
      expect(find.text(l10n.cancel), findsOneWidget);
      await shot('dialog_logout');
    });
    test('TC-UI-141 every icon button has a label', () {
      final missing = [
        for (final (at, args) in callArguments('IconButton'))
          if (!args.contains('tooltip:')) at,
      ];
      expect(missing, isEmpty);
    });

    // TC-UI-202 … -204: three kinds of button (the user's decision of
    // 2026-11-30, final.md §19 N12): a screen's main action filled navy,
    // every second action outlined, a small in-line action one link style.
    void expectLink(WidgetTester tester, String text, {bool enabled = true}) {
      final style = drawnStyle(tester, find.text(text).first);
      expect(style.fontSize, AppTypography.link.fontSize, reason: text);
      expect(style.fontWeight, AppTypography.link.fontWeight, reason: text);
      // A disabled one is muted by the button, in the same size.
      if (enabled) expect(style.color, AppColors.primary, reason: text);
    }

    uiTest('TC-UI-202 every text button is the link style', (tester, _) async {
      final app = await start(tester, loggedIn: false);
      expectLink(tester, l10n.forgotPassword);
      await logInToCode(app);
      // "Send Again in 60 s" (waiting), then the History screen's Reset.
      expectLink(tester, l10n.resendIn(60), enabled: false);
      final history = await start(tester);
      await history.tap(tab(l10n.tabHistory));
      await history.tap(find.byKey(const Key('history.chip.invalid')));
      await history.tap(find.byKey(const Key('history.filters')));
      await history.tap(find.byKey(const Key('history.way.qr')));
      await history.tapText(l10n.historyApply);
      expectLink(tester, l10n.historyReset);
    });

    uiTest('TC-UI-203 Retry: outlined, counting down a wait', (
      tester,
      _,
    ) async {
      var tapped = 0;
      await pumpUi(
        tester,
        RetryButton(
          retryAt: clock.now().add(const Duration(seconds: 3)),
          onPressed: () => tapped++,
        ),
        settle: false,
      );
      expect(find.text(l10n.retryIn(3)), findsOneWidget);
      final waiting = tester.widget<AppButton>(find.byType(AppButton));
      expect(waiting.variant, AppButtonVariant.outlined);
      expect(waiting.onPressed, isNull);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text(l10n.retry), findsOneWidget);
      await tester.tap(find.byType(AppButton));
      expect(tapped, 1);

      // On a screen: a list that failed offers the same button.
      final app = await start(
        tester,
        overrides: {'GET checks': offline()},
      );
      await app.tap(tab(l10n.tabHistory));
      expect(find.byType(RetryButton), findsOneWidget);
    });

    uiTest('TC-UI-204 one look per kind; a destructive confirm in red', (
      tester,
      _,
    ) async {
      // Retry, the dialogs, the glass button: each written once.
      final left = [
        for (final MapEntry(key: path, value: text) in sources().entries)
          for (final (pattern, home) in [
            ('TextButton.styleFrom', 'design_system/theme/app_theme.dart'),
            ('AlertDialog(', 'shared/widgets/confirm_dialog.dart'),
            ('AppButtonVariant.tonal', '-'),
            ('l10n.retry,', 'shared/widgets/retry_button.dart'),
            ('l.retry,', 'shared/widgets/retry_button.dart'),
            ('Text(l10n.retry)', 'shared/widgets/retry_button.dart'),
            ('class _GlassIconButton', '-'),
          ])
            if (text.contains(pattern) && !path.endsWith(home))
              '$path: $pattern',
      ];
      expect(left, isEmpty);
      for (final shared in [
        'lib/shared/widgets/gradient_header.dart',
        'lib/features/verification/presentation/widgets/check_header.dart',
        'lib/features/verification/presentation/widgets/live_qr_camera.dart',
      ]) {
        expect(sources()[shared], contains('GlassIconButton('), reason: shared);
      }

      // Log Out asks first; its confirm is red, Cancel the link style.
      final app = await start(tester, profile: Roles.supervisor);
      await app.tap(tab(l10n.tabProfile));
      await app.tap(find.byKey(const Key('profile.logout')));
      final confirm = drawnStyle(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(l10n.logout),
        ),
      );
      expect(confirm.color, AppColors.danger);
      expectLink(tester, l10n.cancel);
    });

    // TC-UI-205 … -207: one card, one badge and pill, one panel, and the
    // tokens for sizes, opacity and shadows (final.md §19 N12, step 3).
    uiTest('TC-UI-205 every card is one AppCard', (tester, _) async {
      Finder cardIn(Finder of) =>
          find.descendant(of: of, matching: find.byType(AppCard));

      // History: a check's row.
      var app = await start(tester);
      await app.tap(tab(l10n.tabHistory));
      expect(cardIn(find.byType(CheckTile).first), findsOneWidget);

      // Sessions: one card each, sm apart.
      await app.tap(find.text(l10n.sessionsTitle));
      final sessions = find.byType(AppCard);
      expect(sessions, findsAtLeastNWidgets(2));
      expect(
        tester.getRect(sessions.at(1)).top -
            tester.getRect(sessions.at(0)).bottom,
        moreOrLessEquals(AppSpacing.sm),
      );

      // A result: its details and what was entered.
      app = await start(tester);
      await app.enter(const Key('verify.input'), '1000001');
      await app.tap(find.byKey(const Key('verify.submit')));
      expect(cardIn(find.byType(ItemDetailsCard)), findsOneWidget);

      // Profile: the counts and the lists.
      app = await start(tester, profile: Roles.supervisor);
      await app.tap(tab(l10n.tabProfile));
      expect(find.byType(AppCard), findsAtLeastNWidgets(4));

      // Every card on a screen draws the same: radius 16, the thin border.
      for (final e in find.byType(AppCard).evaluate()) {
        final shape =
            tester
                    .widget<Material>(
                      find
                          .descendant(
                            of: find.byWidget(e.widget),
                            matching: find.byType(Material),
                          )
                          .first,
                    )
                    .shape!
                as RoundedRectangleBorder;
        expect(shape.borderRadius, AppRadius.card);
      }
    });

    uiTest('TC-UI-206 one badge, one pill, one chevron', (tester, _) async {
      // The result's badge and a History row's: the same tinted pill and
      // words (the user's decision: "Genuine" / "Invalid").
      var app = await start(tester);
      await app.enter(const Key('verify.input'), '1000001');
      await app.tap(find.byKey(const Key('verify.submit')));
      final card = find.byType(VerificationResultCard);
      final badge = find.descendant(of: card, matching: find.byType(AppPill));
      expect(badge, findsOneWidget);
      expect(tester.widget<AppPill>(badge).label, l10n.sessionGenuine);
      final onCard = drawnStyle(
        tester,
        find.descendant(of: badge, matching: find.text(l10n.sessionGenuine)),
      );

      app = await start(tester);
      await app.tap(tab(l10n.tabHistory));
      final row = find.descendant(
        of: find.byType(CheckTile).first,
        matching: find.byType(AppPill),
      );
      expect(tester.widget<AppPill>(row).label, l10n.sessionGenuine);
      final inList = drawnStyle(
        tester,
        find.descendant(of: row, matching: find.text(l10n.sessionGenuine)),
      );
      expect(inList.fontSize, onCard.fontSize);
      expect(inList.fontWeight, onCard.fontWeight);
      expect(inList.color, onCard.color);
      expect(inList.fontSize, AppTypography.pill.fontSize);

      // Chevrons: one size, on Sessions' cards and Profile's rows.
      await app.tap(find.text(l10n.sessionsTitle));
      final profile = await start(tester, profile: Roles.supervisor);
      await profile.tap(tab(l10n.tabProfile));
      for (final e in find.byIcon(LucideIcons.chevronRight).evaluate()) {
        expect((e.widget as Icon).size, AppIconSize.chevron);
      }
    });

    // TC-UI-208 … -210: the result card says Genuine or Invalid with its
    // badge, and no sentence under it (the user's decision of 2026-11-30).
    const genuineSentence = 'Nothing is wrong with this item.';
    const invalidSentence = 'Do not sell it';

    uiTest('TC-UI-208 a Genuine card without its sentence', (tester, _) async {
      final app = await start(tester);
      await app.enter(const Key('verify.input'), '1000001');
      await app.tap(find.byKey(const Key('verify.submit')));
      final card = find.byType(VerificationResultCard);
      Finder inCard(Finder f) => find.descendant(of: card, matching: f);
      expect(inCard(find.text(l10n.resultValidTitle)), findsOneWidget);
      expect(inCard(find.byType(AppPill)), findsOneWidget);
      expect(
        inCard(find.byKey(const Key('result.hiddenCode'))),
        findsOneWidget,
      );
      expect(inCard(find.byKey(const Key('result.checkedAt'))), findsOneWidget);
      expect(find.text(genuineSentence), findsNothing);
    });

    uiTest('TC-UI-209 an Invalid card, and Scanner Mode, without it', (
      tester,
      _,
    ) async {
      for (final answer in [
        {
          'ref': 'R',
          'result': 'warning',
          'reasons': ['recalled'],
          'at': '2026-11-25T03:14:09Z',
        },
        {'ref': 'R', 'result': 'not_found', 'at': '2026-11-25T03:14:09Z'},
        {'ref': 'R', 'result': 'something_new', 'at': '2026-11-25T03:14:09Z'},
      ]) {
        final app = await start(
          tester,
          overrides: {'POST lookups': always(ok(answer))},
        );
        await app.enter(const Key('verify.input'), '1000999');
        await app.tap(find.byKey(const Key('verify.submit')));
        expect(find.text(l10n.resultInvalidTitle), findsWidgets);
        expect(
          find.textContaining(invalidSentence),
          findsNothing,
          reason: '${answer['result']}',
        );
      }
      // Scanner Mode's live result is the same card.
      final app = await start(
        tester,
        profile: Roles.only(['item:bulk_lookup']),
      );
      await app.tap(find.byKey(const Key('verify.tool.bulk')));
      app.scanner.scan('https://example.test/q/Q8F2KD91XA7M');
      await tester.pumpAndSettle();
      expect(find.byType(VerificationResultCard), findsOneWidget);
      expect(find.textContaining(invalidSentence), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    });

    test('TC-UI-210 the two sentences are gone from the texts', () {
      for (final file in ['lib/l10n/app_en.arb', 'lib/l10n/app_bn.arb']) {
        final texts = File(file).readAsStringSync();
        expect(texts, isNot(contains('"resultValidBody"')), reason: file);
        expect(texts, isNot(contains('"resultInvalidBody"')), reason: file);
      }
      expect(
        File('lib/l10n/app_en.arb').readAsStringSync(),
        isNot(contains(invalidSentence)),
      );
    });

    test('TC-UI-207 no hand-made card, pill, size, opacity or shadow', () {
      const tokens = 'shared/design_system/tokens/';
      final left = [
        for (final MapEntry(key: path, value: text) in sources().entries)
          if (!path.contains(tokens))
            for (final (name, pattern) in [
              ('an icon size', RegExp(r'\bsize: [0-9]')),
              ('an opacity', RegExp(r'withValues\(alpha: [0-9]')),
              ('a shadow', RegExp(r'BoxShadow\(')),
              (
                'a private pill or panel',
                RegExp(
                  'class _(Badge|StatusPill|RolePill|Info|FiledBanner|Checking)'
                  r'\b',
                ),
              ),
            ])
              if (pattern.hasMatch(text)) '$path: $name',
        // A card's or a pill's shape, outside the shared widgets.
        for (final MapEntry(key: path, value: text) in sources().entries)
          if (!path.startsWith('lib/shared/') &&
              RegExp(
                r'borderRadius: AppRadius\.card|Radius\.circular\(AppRadius\.pill\)',
              ).hasMatch(text))
            '$path: a card or pill shape',
      ];
      expect(left, isEmpty);
    });

    // TC-UI-211 … -213: Sign Up is laid out like Login (the user's decision
    // of 2026-11-30, final.md §19 N13): the brand top, the headline title,
    // the fields, Login's footer, a back arrow instead of the navy header.
    void expectBrandTop(WidgetTester tester, String title, String subtitle) {
      expect(find.byType(AppLogo), findsOneWidget);
      expect(find.text(l10n.brandTagline), findsOneWidget);
      expect(find.byType(GradientHeader), findsNothing);
      final drawn = drawnStyle(tester, find.text(title).first);
      expect(drawn.fontSize, AppTypography.headline.fontSize);
      expect(drawn.fontWeight, AppTypography.headline.fontWeight);
      expect(drawn.color, AppTypography.headline.color);
      expect(
        drawnStyle(tester, find.text(subtitle)).fontSize,
        AppTypography.subtitle.fontSize,
      );
      // Login's places: the logo above the tagline above the title.
      final logo = tester.getRect(find.byType(AppLogo));
      final tagline = tester.getRect(find.text(l10n.brandTagline));
      final heading = tester.getRect(find.text(title).first);
      expect(logo.bottom, lessThanOrEqualTo(tagline.top));
      expect(tagline.bottom, lessThan(heading.top));
      expect(heading.left, AppSpacing.screen);
    }

    uiTest('TC-UI-211 Sign Up looks like Login', (tester, shot) async {
      final app = await start(tester, loggedIn: false);
      expectBrandTop(tester, l10n.loginTitle, l10n.loginSubtitle);
      final loginLogo = tester.getRect(find.byType(AppLogo));
      final loginTitle = tester.getRect(find.text(l10n.loginTitle));
      expect(l10n.requestAccessButton, 'Sign Up');
      expect(
        tester
            .widget<AppButton>(
              find.ancestor(
                of: find.text('Sign Up'),
                matching: find.byType(AppButton),
              ),
            )
            .variant,
        AppButtonVariant.outlined,
      );

      await app.tapText('Sign Up');
      expect(l10n.requestAccessTitle, 'Sign Up to Track & Trace');
      expectBrandTop(
        tester,
        l10n.requestAccessTitle,
        l10n.requestAccessSubtitle,
      );
      // The same places as on Login.
      expect(tester.getRect(find.byType(AppLogo)), loginLogo);
      expect(
        tester.getRect(find.text(l10n.requestAccessTitle)).top,
        loginTitle.top,
      );
      for (final key in ['access.name', 'access.email']) {
        final field = tester.getRect(find.byKey(Key(key)));
        expect(
          field.left,
          greaterThanOrEqualTo(AppSpacing.screen),
          reason: key,
        );
        expect(
          field.right,
          lessThanOrEqualTo(phone.width - AppSpacing.screen),
          reason: key,
        );
      }
      // Login's footer, below the form.
      await tester.scrollUntilVisible(
        find.byKey(const Key('login.footer')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(l10n.authorizedOnly), findsOneWidget);
      expect(find.byKey(const Key('login.copyright')), findsOneWidget);
      expect(
        tester.getRect(find.byKey(const Key('login.footer'))).top,
        greaterThan(
          tester.getRect(find.byKey(const Key('access.sendCode'))).bottom,
        ),
      );
    });

    uiTest('TC-UI-212 every Sign Up stage keeps the top; back is Login', (
      tester,
      _,
    ) async {
      // Loading the roles: the spinner under the brand top.
      final held = Completer<ScriptedAnswer>();
      var app = await start(
        tester,
        loggedIn: false,
        overrides: {'GET roles/requestable': (_) => held.future},
      );
      await tester.tap(find.text('Sign Up'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expectBrandTop(
        tester,
        l10n.requestAccessTitle,
        l10n.requestAccessSubtitle,
      );
      expect(find.byIcon(LucideIcons.arrowLeft), findsOneWidget);
      held.complete(
        FakeBackend.example(
          200,
          '1. The roles that can be requested',
          '200 The roles',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('access.name')), findsOneWidget);

      // The back arrow returns to Login.
      await app.tap(find.byIcon(LucideIcons.arrowLeft));
      expect(find.byKey(const Key('login.email')), findsOneWidget);
      expect(find.text(l10n.loginTitle), findsOneWidget);

      // The code stage's last button, then the answer.
      app = await start(tester, loggedIn: false);
      await app.tapText('Sign Up');
      await fillAccessForm(app);
      await app.tap(find.byKey(const Key('access.sendCode')));
      await app.enter(const Key('access.code'), '123456');
      expect(l10n.accessSubmit, 'Sign Up');
      expect(
        tester.widget<AppButton>(find.byKey(const Key('access.submit'))).label,
        'Sign Up',
      );
      await app.tap(find.byKey(const Key('access.submit')));
      expect(find.byKey(const Key('access.pending')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byType(AppLogo),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expectBrandTop(
        tester,
        l10n.requestAccessTitle,
        l10n.requestAccessSubtitle,
      );
      expect(tester.takeException(), isNull);
    });

    test('TC-UI-213 one page for Login and Sign Up; no "Request Access"', () {
      final code = sources();
      const auth = 'lib/features/authentication/presentation/';
      for (final screen in ['login_screen', 'request_access_screen']) {
        final text = code['${auth}screens/$screen.dart']!;
        expect(text, contains('AuthPage('), reason: screen);
        expect(text, isNot(contains('GradientHeader(')), reason: screen);
        expect(text, isNot(contains('NavyStatusBar(')), reason: screen);
        expect(text, isNot(contains('AppLogo(')), reason: screen);
        expect(text, isNot(contains('Footer extends')), reason: screen);
      }
      expect(
        code['${auth}widgets/auth_page.dart'],
        contains('class AuthFooter'),
      );
      final en = File('lib/l10n/app_en.arb').readAsStringSync();
      expect(en, isNot(contains('": "Request Access"')));
      expect(en, isNot(contains('": "Send Request"')));
      expect(en, isNot(contains('"Sign up"')));
    });

    // TC-UI-214 … -217: one sheet, one spinner, one empty state, and every
    // logged-out screen on Login's page (final.md §19 N12 step 4, N13).

    Future<void> scrollTo(WidgetTester tester, Key key) =>
        tester.scrollUntilVisible(
          find.byKey(key),
          200,
          scrollable: find.byType(Scrollable).first,
        );

    // TC-UI-214: no bottom sheet is left; the last, a report in My
    // Reports, opens as a dialog (final.md §19 N24, step M2). The others
    // went before: History's filters and the language (TC-UI-252), Add
    // Photo (TC-UI-258), the pickers (TC-UI-261).
    uiTest('TC-UI-214 no bottom sheet is left', (tester, _) async {
      final app = await start(tester, profile: Roles.supervisor);
      await openTile(app, const Key('verify.tool.myReports'));
      await app.tap(
        find
            .byWidgetPredicate(
              (w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith(
                    'reports.row.',
                  ),
            )
            .first,
      );
      expect(find.byType(AppDialog), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      // Nor anywhere in the code, shared or not.
      final sheets = [
        for (final MapEntry(key: path, value: text) in sources().entries)
          if (RegExp(r'showModalBottomSheet\b|\bBottomSheet\(').hasMatch(text))
            path,
      ];
      expect(sheets, isEmpty);
    });

    // TC-UI-252: History's filters and the language open as a dialog, not
    // a bottom sheet (the user's decision of 2026-12-03, final.md §19 N21).

    /// The open dialog: one `AppDialog`, no sheet, its [title].
    void expectDialog(String where, String title) {
      expect(find.byType(AppDialog), findsOneWidget, reason: where);
      expect(find.byType(BottomSheet), findsNothing, reason: where);
      expect(
        find.descendant(of: find.byType(AppDialog), matching: find.text(title)),
        findsOneWidget,
        reason: where,
      );
    }

    String languageOf(WidgetTester tester) => Localizations.localeOf(
      tester.element(find.byType(Scaffold).first),
    ).languageCode;

    uiTest('TC-UI-252 Filters and Language open as a dialog', (
      tester,
      _,
    ) async {
      var app = await start(tester, profile: Roles.supervisor);
      await app.tap(tab(l10n.tabHistory));
      await app.tap(find.byKey(const Key('history.filters')));
      expectDialog('History filters', l10n.historyFilters);
      // Its X closes it.
      await app.tap(find.byKey(const Key('dialog.close')));
      expect(find.byType(AppDialog), findsNothing);
      // Apply closes it too.
      await app.tap(find.byKey(const Key('history.filters')));
      await app.tap(find.byKey(const Key('history.way.qr')));
      await app.tap(find.text(l10n.historyApply));
      expect(find.byType(AppDialog), findsNothing);

      await app.tap(tab(l10n.tabProfile));
      await scrollTo(tester, const Key('profile.language'));
      await app.tap(find.byKey(const Key('profile.language')));
      expectDialog('Language', l10n.languageTitle);
      // A tap outside closes it; the language stays.
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.byType(AppDialog), findsNothing);
      expect(languageOf(tester), 'en');
      // A pick switches the app.
      await app.tap(find.byKey(const Key('profile.language')));
      await app.tap(find.byKey(const Key('language.bn')));
      expect(find.byType(AppDialog), findsNothing);
      expect(languageOf(tester), 'bn');

      app = await start(tester, loggedIn: false);
      await app.tap(find.byKey(const Key('auth.language')));
      expectDialog('The language button', l10n.languageTitle);
      // Back closes it; the language stays.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AppDialog), findsNothing);
      expect(languageOf(tester), 'en');
    });

    // TC-UI-253: History's filter button is a navy icon on a small white
    // button with a navy border, the icon centred; its touch area stays 48
    // (the user's requests of 2026-12-03, with their screenshots).
    // TC-UI-258: Add Photo opens as a dialog: two full-width rows, Take a
    // Photo and Choose from Gallery, each label on one line (the user's
    // decision of 2026-12-03, final.md §19 N24, step R2).
    uiTest('TC-UI-258 Add Photo opens as a dialog', (tester, shot) async {
      final app = await start(tester, profile: Roles.supervisor);
      await openTile(app, const Key('verify.tool.report'));
      final camera = find.byKey(const Key('photo.source.camera'));
      final gallery = find.byKey(const Key('photo.source.gallery'));
      Future<void> open() async {
        await scrollTo(tester, const Key('report.addPhoto'));
        await app.tap(find.byKey(const Key('report.addPhoto')));
        expectDialog('Add Photo', l10n.reportAddPhoto);
      }

      await open();
      for (final (tile, label) in [
        (camera, l10n.reportCamera),
        (gallery, l10n.reportGallery),
      ]) {
        expect(
          find.descendant(of: tile, matching: find.text(label)),
          findsOneWidget,
        );
        expect(
          tester.getSize(tile).height,
          greaterThanOrEqualTo(kMinInteractiveDimension),
        );
      }
      expect(
        find.descendant(
          of: find.byType(AppDialog),
          matching: find.text(l10n.reportPhotosHint),
        ),
        findsOneWidget,
      );
      // One above the other, full width, one height; each label one line.
      expect(
        tester.getRect(camera).bottom,
        lessThan(tester.getRect(gallery).top),
      );
      expect(tester.getSize(camera), tester.getSize(gallery));
      for (final label in [l10n.reportCamera, l10n.reportGallery]) {
        expect(
          tester.getSize(find.text(label)).height,
          lessThan(2 * AppTypography.bodyStrong.fontSize!),
          reason: label,
        );
      }
      await shot('screen_report_add_photo');

      // Its X, a tap outside and back close it; nothing is picked.
      final picked = app.photos.picked;
      await app.tap(find.byKey(const Key('dialog.close')));
      expect(find.byType(AppDialog), findsNothing);
      await open();
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.byType(AppDialog), findsNothing);
      await open();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AppDialog), findsNothing);
      expect(app.photos.picked, picked);
      expect(find.byKey(const Key('report.photo.0')), findsNothing);

      // A choice closes it and picks the photo.
      await open();
      await app.tap(gallery);
      expect(find.byType(AppDialog), findsNothing);
      expect(app.photos.picked, picked + 1);
      expect(find.byKey(const Key('report.photo.0')), findsOneWidget);
    });

    uiTest('TC-UI-258 Add Photo at font size 2×: nothing cut', (
      tester,
      _,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await start(tester, profile: Roles.supervisor);
      await openTile(app, const Key('verify.tool.report'));
      await scrollTo(tester, const Key('report.addPhoto'));
      await app.tap(find.byKey(const Key('report.addPhoto')));
      final camera = tester.getRect(
        find.byKey(const Key('photo.source.camera')),
      );
      final gallery = tester.getRect(
        find.byKey(const Key('photo.source.gallery')),
      );
      expect(camera.bottom, lessThanOrEqualTo(gallery.top));
      expect(camera.width, gallery.width);
      expect(tester.takeException(), isNull);
    });

    // TC-UI-261: the check and retail user pickers open as dialogs as tall
    // as the screen, the search under the title and the list scrolling in
    // it, above the keyboard (the user's decision of 2026-12-03, final.md
    // §19 N24, step R5).
    uiTest('TC-UI-261 the pickers open as dialogs', (tester, _) async {
      final app = await start(tester, profile: Roles.supervisor);
      await openTile(app, const Key('verify.tool.report'));
      final height =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;
      // The dialog's own surface, not the screen it is laid out on.
      Rect panel() => tester.getRect(
        find
            .descendant(
              of: find.byType(AppDialog),
              matching: find.byType(Material),
            )
            .first,
      );

      for (final (link, title, search, row) in [
        (
          'report.check',
          l10n.pickCheck,
          'checkPicker.search',
          find.byKey(const Key('check.MA-2026-000123')),
        ),
        (
          'report.retailUser',
          l10n.pickRetailUser,
          'picker.search',
          find.text('Rahim Store'),
        ),
      ]) {
        Future<void> open() async {
          await scrollTo(tester, Key(link));
          await app.tap(find.byKey(Key(link)));
          expectDialog(title, title);
        }

        await open();
        // As tall as the screen, less its 24 at the top and the bottom.
        expect(panel().top, moreOrLessEquals(AppSpacing.xl), reason: title);
        expect(
          panel().bottom,
          moreOrLessEquals(height - AppSpacing.xl),
          reason: title,
        );
        // The search under the title, 24 from the dialog's side; the list
        // under it, scrolling inside the dialog.
        final field = find.byKey(Key(search));
        expect(
          find.descendant(of: find.byType(AppDialog), matching: field),
          findsOneWidget,
        );
        expect(
          tester.getRect(field).left,
          panel().left + AppSpacing.screen,
          reason: title,
        );
        expect(
          tester.getRect(field).bottom,
          lessThan(tester.getRect(row.first).top),
          reason: title,
        );
        expect(
          find.ancestor(
            of: row.first,
            matching: find.descendant(
              of: find.byType(AppDialog),
              matching: find.byType(Scrollable),
            ),
          ),
          findsWidgets,
          reason: title,
        );
        // With the keyboard up, the dialog sits above it, the search seen.
        tester.view.viewInsets = FakeViewPadding(
          bottom: 300 * tester.view.devicePixelRatio,
        );
        await tester.pumpAndSettle();
        expect(
          panel().bottom,
          lessThanOrEqualTo(height - 300),
          reason: title,
        );
        expect(tester.getRect(field).bottom, lessThan(height - 300));
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();

        // Its X, a tap outside and back close it; nothing is linked.
        await app.tap(find.byKey(const Key('dialog.close')));
        expect(find.byType(AppDialog), findsNothing);
        await open();
        await tester.tapAt(const Offset(4, 4));
        await tester.pumpAndSettle();
        expect(find.byType(AppDialog), findsNothing);
        await open();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(AppDialog), findsNothing);
        expect(find.byKey(Key(link)), findsOneWidget, reason: title);

        // A row closes it and links what it is.
        await open();
        await app.tap(row.first);
        expect(find.byType(AppDialog), findsNothing);
        expect(find.byKey(Key(link)), findsNothing, reason: title);
      }
      expect(
        find.text(
          ReferenceDisplay.shown ? 'MA-2026-000123' : l10n.reportCheckLinked,
        ),
        findsOneWidget,
      );
      expect(find.text('Rahim Store'), findsOneWidget);
    });

    uiTest('TC-UI-253 the filter button: a navy icon on white', (
      tester,
      _,
    ) async {
      final app = await start(tester, profile: Roles.supervisor);
      await app.tap(tab(l10n.tabHistory));
      final button = find.byKey(const Key('history.filters'));
      final style = tester.widget<IconButton>(button).style;
      const none = <WidgetState>{};
      expect(style?.backgroundColor?.resolve(none), AppColors.background);
      expect(style?.foregroundColor?.resolve(none), AppColors.primary);
      expect(style?.side?.resolve(none)?.color, AppColors.primary);
      final icon = find.descendant(of: button, matching: find.byType(Icon));
      expect(
        IconTheme.of(tester.element(icon)).color,
        AppColors.primary,
      );
      final circle = find
          .descendant(of: button, matching: find.byType(Material))
          .first;
      expect(tester.getSize(circle), const Size.square(36));
      expect(tester.getSize(icon), const Size.square(AppIconSize.lg));
      final centre = tester.getCenter(icon);
      expect((centre - tester.getCenter(circle)).distance, lessThan(0.5));
      // The touch area stays 48 px.
      final touch = tester.getSize(button);
      expect(touch.width, greaterThanOrEqualTo(kMinInteractiveDimension));
      expect(touch.height, greaterThanOrEqualTo(kMinInteractiveDimension));
    });

    // TC-UI-254: every password field shows or hides its password with an
    // eye at the field's end; no link below it (the user's decision of
    // 2026-12-03, final.md §19 N22).
    uiTest('TC-UI-254 an eye in every password field', (tester, _) async {
      Future<void> eyes(List<String> keys, String show, String hide) async {
        for (final key in keys) {
          final field = find.byKey(Key(key));
          final eye = find.byKey(Key('$key.eye'));
          expect(eye, findsOneWidget, reason: key);
          await tester.ensureVisible(eye);
          await tester.pumpAndSettle();
          final box = tester.getRect(field);
          final at = tester.getRect(eye);
          expect(box.contains(at.center), isTrue, reason: key);
          expect(at.center.dx, greaterThan(box.center.dx), reason: key);
          expect(at.width, greaterThanOrEqualTo(kMinInteractiveDimension));
          expect(at.height, greaterThanOrEqualTo(kMinInteractiveDimension));
          bool hidden() => tester.widget<TextField>(field).obscureText;
          String? tip() => tester.widget<IconButton>(eye).tooltip;
          expect(hidden(), isTrue, reason: key);
          expect(tip(), show, reason: key);
          await tester.tap(eye);
          await tester.pumpAndSettle();
          expect(hidden(), isFalse, reason: key);
          expect(tip(), hide, reason: key);
          await tester.tap(eye);
          await tester.pumpAndSettle();
          expect(hidden(), isTrue, reason: key);
        }
        expect(find.widgetWithText(TextButton, show), findsNothing);
        expect(find.widgetWithText(TextButton, hide), findsNothing);
      }

      var app = await start(tester, loggedIn: false);
      await eyes(['login.password'], l10n.showPassword, l10n.hidePassword);
      await app.tapText(l10n.forgotPassword);
      await app.enter(const Key('forgot.email'), 'official@example.com');
      await app.tap(find.byKey(const Key('forgot.submit')));
      await eyes(
        ['reset.new', 'reset.repeat'],
        l10n.showPassword,
        l10n.hidePassword,
      );
      app = await start(tester, loggedIn: false);
      await app.tapText(l10n.requestAccessButton);
      await eyes(
        ['access.password'],
        l10n.accessShowPassword,
        l10n.accessHidePassword,
      );
      app = await start(
        tester,
        profile: {...Roles.supervisor, 'must_change_password': true},
      );
      await eyes(
        ['change.old', 'change.new', 'change.repeat'],
        l10n.showPassword,
        l10n.hidePassword,
      );
    });

    // TC-UI-255: Change Password is a pushed screen like the others: the
    // navy app bar on the grey page, the current password in one card, the
    // new one in another, Save pinned at the bottom and above the keyboard
    // (the user's decision of 2026-12-03, final.md §19 N23).
    uiTest('TC-UI-255 Change Password: app bar, cards, Save at the bottom', (
      tester,
      _,
    ) async {
      Future<void> layout(String title, {required bool forced}) async {
        expect(find.byType(GradientHeader), findsNothing);
        final bar = find.byType(NavyAppBar);
        expect(bar, findsOneWidget);
        expect(
          find.descendant(of: bar, matching: find.text(title)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: bar, matching: find.byType(BackButton)),
          forced ? findsNothing : findsOneWidget,
        );
        final page = tester.widget<Scaffold>(
          find.ancestor(of: bar, matching: find.byType(Scaffold)).first,
        );
        expect(page.backgroundColor, AppColors.surfaceMuted);
        final current = find.byKey(const Key('change.card.current'));
        final fresh = find.byKey(const Key('change.card.new'));
        expect(tester.widget(current), isA<AppCard>());
        expect(tester.widget(fresh), isA<AppCard>());
        expect(
          find.descendant(
            of: current,
            matching: find.byKey(const Key('change.old')),
          ),
          findsOneWidget,
        );
        for (final key in ['change.new', 'change.repeat']) {
          expect(
            find.descendant(of: fresh, matching: find.byKey(Key(key))),
            findsOneWidget,
            reason: key,
          );
        }
        expect(
          find.descendant(of: fresh, matching: find.byType(PasswordRules)),
          findsOneWidget,
        );
        expect(
          tester.getRect(current).bottom,
          lessThan(tester.getRect(fresh).top),
        );
        // Save: pinned at the bottom, outside the scroll.
        final save = find.byKey(const Key('change.submit'));
        final saveBar = find.byKey(const Key('change.bar'));
        expect(
          find.ancestor(of: save, matching: find.byType(Scrollable)),
          findsNothing,
        );
        expect(find.descendant(of: saveBar, matching: save), findsOneWidget);
        final height =
            tester.view.physicalSize.height / tester.view.devicePixelRatio;
        expect(tester.getRect(saveBar).bottom, moreOrLessEquals(height));
        // With the keyboard up, Save rides above it.
        tester.view.viewInsets = FakeViewPadding(
          bottom: 300 * tester.view.devicePixelRatio,
        );
        await tester.pumpAndSettle();
        expect(
          tester.getRect(saveBar).bottom,
          moreOrLessEquals(height - 300),
        );
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        // The note on top: forced, a shield in the tinted panel.
        final note = find.byKey(const Key('change.note'));
        expect(
          find.descendant(
            of: note,
            matching: find.text(
              forced
                  ? l10n.changePasswordForcedSubtitle
                  : l10n.changePasswordSubtitle,
            ),
          ),
          findsOneWidget,
        );
        expect(
          tester.getRect(note).bottom,
          lessThan(tester.getRect(current).top),
        );
        final logout = find.byKey(const Key('change.logout'));
        if (!forced) {
          expect(logout, findsNothing);
          return;
        }
        expect(tester.widget(note), isA<InfoPanel>());
        expect(
          find.descendant(
            of: note,
            matching: find.byIcon(LucideIcons.shieldCheck),
          ),
          findsOneWidget,
        );
        // Log Out: at the end of the scroll, after the cards.
        await tester.ensureVisible(logout);
        await tester.pumpAndSettle();
        expect(
          find.ancestor(of: logout, matching: find.byType(Scrollable)),
          findsOneWidget,
        );
        expect(
          tester.getRect(logout).top,
          greaterThan(tester.getRect(fresh).bottom),
        );
      }

      final app = await start(tester, profile: Roles.supervisor);
      await app.tap(tab(l10n.tabProfile));
      await app.tapText(l10n.changePasswordRow);
      await layout(l10n.changePasswordRow, forced: false);
      await start(
        tester,
        profile: {...Roles.supervisor, 'must_change_password': true},
      );
      await layout(l10n.changePasswordTitle, forced: true);
    });

    // TC-UI-256: "Passwords match" shows under the repeated password only
    // when both are typed and the same, on Change and Reset Password (the
    // user's decision of 2026-12-03, final.md §19 N23).
    uiTest('TC-UI-256 "Passwords match" only when they match', (
      tester,
      _,
    ) async {
      Future<void> check(FlowApp app, String fresh, String again) async {
        final match = find.text(l10n.passwordsMatch);
        final differ = find.text(l10n.passwordsDoNotMatch);
        expect(match, findsNothing);
        await app.enter(Key(fresh), 'abcd1234');
        expect(match, findsNothing);
        await app.enter(Key(again), 'abcd123');
        expect(match, findsNothing);
        expect(differ, findsOneWidget);
        await app.enter(Key(again), 'abcd1234');
        expect(match, findsOneWidget);
        expect(differ, findsNothing);
        expect(drawnStyle(tester, match).color, AppColors.success);
        expect(
          tester.getRect(match).top,
          greaterThan(tester.getRect(find.byKey(Key(again))).bottom),
        );
        final line = find.ancestor(
          of: match,
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && (w.properties.liveRegion ?? false),
          ),
        );
        expect(line, findsOneWidget);
        await app.enter(Key(fresh), 'abcd12345');
        expect(match, findsNothing);
        await app.enter(Key(fresh), '');
        await app.enter(Key(again), '');
        expect(match, findsNothing);
      }

      var app = await start(
        tester,
        profile: {...Roles.supervisor, 'must_change_password': true},
      );
      await check(app, 'change.new', 'change.repeat');
      app = await start(tester, loggedIn: false);
      await app.tapText(l10n.forgotPassword);
      await app.enter(const Key('forgot.email'), 'official@example.com');
      await app.tap(find.byKey(const Key('forgot.submit')));
      await check(app, 'reset.new', 'reset.repeat');
    });

    uiTest("TC-UI-215 every logged-out screen is Login's page", (
      tester,
      _,
    ) async {
      var app = await start(tester, loggedIn: false);
      final loginTitle = tester.getRect(find.text(l10n.loginTitle)).top;

      Future<void> page(String title, String subtitle) async {
        expectBrandTop(tester, title, subtitle);
        expect(tester.getRect(find.text(title).first).top, loginTitle);
        expect(find.byIcon(LucideIcons.arrowLeft), findsOneWidget);
        expect(find.byType(NavyStatusBar), findsNothing);
        await scrollTo(tester, const Key('login.footer'));
        expect(find.byKey(const Key('login.copyright')), findsOneWidget);
      }

      await app.tapText(l10n.forgotPassword);
      await page(l10n.forgotTitle, l10n.forgotSubtitle);
      await app.enter(const Key('forgot.email'), 'official@example.com');
      await app.tap(find.byKey(const Key('forgot.submit')));
      await page(l10n.resetTitle, l10n.resetSubtitle('official@example.com'));

      app = await start(tester, loggedIn: false);
      await logInToCode(app);
      await page(
        l10n.verifyCodeTitle,
        l10n.verifyCodeSubtitle('official@example.com'),
      );
      // Back is Login, as before.
      await app.tap(find.byIcon(LucideIcons.arrowLeft));
      expect(find.byKey(const Key('login.email')), findsOneWidget);
    });

    uiTest('TC-UI-216 one empty state, one spinner, one grey', (
      tester,
      _,
    ) async {
      // A place that does not exist: the empty state with Try Again.
      var app = await start(tester);
      GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/nowhere');
      await tester.pumpAndSettle();
      expect(
        find.ancestor(
          of: find.text(l10n.errorNotAvailable),
          matching: find.byType(AppEmptyState),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(AppEmptyState),
          matching: find.byType(RetryButton),
        ),
        findsOneWidget,
      );

      // Sign Up with no role to ask for.
      app = await start(
        tester,
        loggedIn: false,
        overrides: {'GET roles/requestable': always(ok(<Object?>[]))},
      );
      await app.tapText('Sign Up');
      expect(
        find.ancestor(
          of: find.text(l10n.accessNoRoles),
          matching: find.byType(AppEmptyState),
        ),
        findsOneWidget,
      );

      // Loading the roles: the page spinner, 32 px.
      final held = Completer<ScriptedAnswer>();
      app = await start(
        tester,
        loggedIn: false,
        overrides: {'GET roles/requestable': (_) => held.future},
      );
      await tester.tap(find.text('Sign Up'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(AppSpinner), findsOneWidget);
      expect(
        tester.getSize(find.byType(CircularProgressIndicator)),
        const Size.square(32),
      );
      held.complete(ok(<Object?>[]));
      await tester.pumpAndSettle();

      // A sent request: the pending state.
      app = await start(tester, loggedIn: false);
      await app.tapText('Sign Up');
      await fillAccessForm(app);
      await app.tap(find.byKey(const Key('access.sendCode')));
      await app.enter(const Key('access.code'), '123456');
      await app.tap(find.byKey(const Key('access.submit')));
      expect(
        find.ancestor(
          of: find.byKey(const Key('access.pending')),
          matching: find.byType(AppEmptyState),
        ),
        findsOneWidget,
      );

      // Serial Stack is grey like every other pushed screen.
      app = await start(tester, profile: Roles.supervisor);
      await openTile(app, const Key('verify.tool.serials'));
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor,
        AppColors.surfaceMuted,
      );
    });

    test('TC-UI-217 no sheet, spinner, message or header by hand', () {
      const shared = 'lib/shared/';
      final left = [
        for (final MapEntry(key: path, value: text) in sources().entries)
          if (!path.startsWith(shared))
            for (final (name, pattern) in [
              ('a bottom sheet', RegExp(r'showModalBottomSheet\b')),
              ('a dialog', RegExp(r'\bshowDialog\b')),
              ('a snack bar', RegExp(r'\bSnackBar\(')),
              ('a spinner', RegExp(r'CircularProgressIndicator\(')),
            ])
              // The loader's ring is the loader, not a spinner.
              if (pattern.hasMatch(text) &&
                  !(name == 'a spinner' &&
                      path.endsWith('verifying_view.dart')))
                '$path: $name',
      ];
      expect(left, isEmpty);

      const screens = 'lib/features/authentication/presentation/screens/';
      final code = sources();
      for (final screen in [
        'login_screen',
        'request_access_screen',
        'forgot_password_screen',
        'reset_password_screen',
        'verify_code_screen',
      ]) {
        final text = code['$screens$screen.dart']!;
        expect(text, contains('AuthPage('), reason: screen);
        expect(text, isNot(contains('GradientHeader(')), reason: screen);
      }
      // One spacing above every error banner on a sign-in form.
      for (final screen in [
        'login_screen',
        'forgot_password_screen',
        'reset_password_screen',
        'verify_code_screen',
        'change_password_screen',
      ]) {
        final text = code['$screens$screen.dart']!;
        for (final m in RegExp(r'(Failure|Error)Banner\(').allMatches(text)) {
          final before = text.substring(m.start - 120, m.start);
          expect(
            before,
            contains('AuthSpacing.bannerAbove'),
            reason: '$screen: the gap above its banner',
          );
        }
      }
    });

    // TC-UI-218 … -220: a dropdown's menu opens under its field, at its
    // width, never over it (the user's report of 2026-11-30).

    /// The box of the field [key] names.
    Rect fieldBox(WidgetTester tester, String key) => tester.getRect(
      find
          .descendant(
            of: find.byKey(Key(key)),
            matching: find.byType(InputDecorator),
          )
          .first,
    );

    /// The menu's panel: the white, rounded, bordered box round [item].
    Finder menuOf(String item) => find
        .ancestor(
          of: find.text(item).last,
          matching: find.byWidgetPredicate(
            (w) =>
                w is Material &&
                w.color == AppColors.background &&
                w.shape is RoundedRectangleBorder &&
                (w.shape! as RoundedRectangleBorder).borderRadius ==
                    AppRadius.input &&
                (w.shape! as RoundedRectangleBorder).side.color ==
                    AppColors.border,
          ),
        )
        .first;

    uiTest('TC-UI-218 the menu opens under its field', (tester, shot) async {
      final app = await start(tester, loggedIn: false);
      await app.tapText('Sign Up');
      await app.tap(find.byKey(const Key('access.role')));
      // Where the field is once open (the tap scrolls it into view first).
      final field = fieldBox(tester, 'access.role');
      final menu = tester.getRect(menuOf('Retail seller'));
      expect(menu.top, greaterThanOrEqualTo(field.bottom), reason: 'under');
      expect(menu.left, moreOrLessEquals(field.left), reason: 'its left');
      expect(menu.right, moreOrLessEquals(field.right), reason: 'its right');
      await shot('screen_request_access_role_open');

      await app.tap(find.text('Retail seller').last);
      expect(find.text('Distributor'), findsNothing, reason: 'closed');
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: find.byKey(const Key('access.role')),
                matching: find.byType(TextField),
              ),
            )
            .controller!
            .text,
        'Retail seller',
      );
      // The field keeps its place: the password box is where it was.
      expect(fieldBox(tester, 'access.role'), field);
    });

    uiTest('TC-UI-219 no room below: the menu opens above, not on it', (
      tester,
      _,
    ) async {
      final app = await start(tester, loggedIn: false);
      await app.tapText('Sign Up');
      // A short screen: the field near its bottom edge, tapped where it
      // is (no scrolling first).
      tester.view.physicalSize = const Size(390, 470);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpAndSettle();
      final field = fieldBox(tester, 'access.role');
      expect(field.bottom, lessThanOrEqualTo(470), reason: 'on screen');
      expect(470 - field.bottom, lessThan(100), reason: 'little room below');
      await tester.tap(find.byKey(const Key('access.role')));
      await tester.pumpAndSettle();
      expect(fieldBox(tester, 'access.role'), field, reason: 'not scrolled');
      final menu = tester.getRect(menuOf('Retail seller'));
      expect(menu.bottom, lessThanOrEqualTo(field.top), reason: 'above');
      expect(menu.top, greaterThanOrEqualTo(0), reason: 'on screen');
      expect(menu.left, moreOrLessEquals(field.left));
      expect(menu.right, moreOrLessEquals(field.right));
    });

    uiTest('TC-UI-220 one dropdown, and a held one does not open', (
      tester,
      _,
    ) async {
      final code = sources();
      final left = [
        for (final MapEntry(key: path, value: text) in code.entries)
          for (final p in ['DropdownButtonFormField', 'DropdownButton<'])
            if (text.contains(p)) '$path: $p',
      ];
      expect(left, isEmpty);
      expect(
        code['lib/shared/design_system/components/inputs/app_dropdown_field.dart'],
        contains('DropdownMenu<T>('),
      );

      await pumpUi(
        tester,
        const AppDropdownField<int>(
          label: 'Role',
          fieldKey: Key('held'),
          items: [(value: 1, label: 'One')],
          onChanged: null,
        ),
      );
      await tester.tap(find.byKey(const Key('held')), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('One'), findsNothing);
    });

    // TC-UI-221 … -223: a Genuine result says whether consumers checked
    // the code on the website, status only (the user's decision of
    // 2026-11-30, final.md §19 N14).
    final consumerPill = find.byKey(const Key('result.consumer'));

    /// The result of a lookup answered with [consumer] (`#keep`: the
    /// helper's own block; `#missing`: no `consumer` at all).
    Future<FlowApp> resultWith(
      WidgetTester tester, {
      String result = 'valid',
      List<String> reasons = const [],
      int consumerTimes = 0,
      Object? consumer = #keep,
      Object? distributor = #missing,
    }) async {
      final app = await start(
        tester,
        overrides: {
          'POST lookups': always(
            lookup(
              result: result,
              reasons: reasons,
              consumerTimes: consumerTimes,
              consumer: consumer,
              distributor: distributor,
            ),
          ),
        },
      );
      await lookUp(app);
      return app;
    }

    uiTest('TC-UI-221 a Genuine result: consumers checked it', (
      tester,
      shot,
    ) async {
      await resultWith(tester, consumerTimes: 3);
      final card = find.byType(ConsumerCheckCard);
      expect(card, findsOneWidget);
      expect(find.text(l10n.consumerCheckTitle.toUpperCase()), findsOneWidget);
      expect(find.text(l10n.consumerCheckLabel), findsOneWidget);
      final pill = tester.widget<AppPill>(consumerPill);
      expect(l10n.consumerCheckLabel, 'Hidden Code Check');
      expect(pill.label, l10n.consumerChecked);
      // Checked: light red (the user's decision of 2026-11-30).
      expect(pill.tone, PillTone.danger);
      // Between the result card and Product Details.
      final rect = tester.getRect(card);
      expect(
        rect.top,
        greaterThan(tester.getRect(find.byType(VerificationResultCard)).bottom),
      );
      expect(
        rect.bottom,
        lessThan(tester.getRect(find.byType(ItemDetailsCard)).top),
      );
      // Status only: no count, no dates.
      expect(find.textContaining('3 times'), findsNothing);
      expect(find.textContaining('2 Nov'), findsNothing);
      expect(find.textContaining('20 Nov'), findsNothing);
      await shot('screen_result_consumer_checked');
    });

    uiTest('TC-UI-222 not checked; an Invalid result has no card', (
      tester,
      shot,
    ) async {
      await resultWith(tester);
      final pill = tester.widget<AppPill>(consumerPill);
      expect(pill.label, l10n.consumerNotChecked);
      // Not checked: green.
      expect(pill.tone, PillTone.success);
      await shot('screen_result_consumer_not_checked');

      for (final (result, reasons) in [
        ('warning', ['recalled']),
        ('not_found', <String>[]),
        ('unassigned', <String>[]),
      ]) {
        await resultWith(
          tester,
          result: result,
          reasons: reasons,
          consumerTimes: 2,
        );
        expect(find.text(l10n.resultInvalidTitle), findsWidgets);
        expect(find.byType(ConsumerCheckCard), findsNothing, reason: result);
      }
    });

    uiTest('TC-UI-223 a missing or odd consumer: no card, no error', (
      tester,
      _,
    ) async {
      for (final consumer in <Object?>[
        #missing,
        null,
        const <Object?>[],
        'yes',
        const {'checked': 'yes', 'times': 1},
        const {'times': 2},
      ]) {
        await resultWith(tester, consumer: consumer);
        expect(
          find.text(l10n.resultValidTitle),
          findsWidgets,
          reason: '$consumer',
        );
        expect(
          find.byType(ConsumerCheckCard),
          findsNothing,
          reason: '$consumer',
        );
        expect(tester.takeException(), isNull);
      }
    });

    // TC-UI-224 … -226, -264 … -267: the distributor the answer names
    // (guide §4.2; backend D67, DEC-432), on a Genuine and an Invalid
    // result alike: its name and one way to reach them, WeChat first, else
    // WhatsApp; none in the mock build (the user's decisions of
    // 2026-12-06, final.md §19 N25).
    final distributor = find.byType(DistributorCard);
    // Every part the answer may send; the card shows the name and one.
    const dhaka = {
      'name': 'Dhaka Pharma Ltd',
      'phone': '+8801712345678',
      'email': 'orders@dhakapharma.example',
      'whatsapp': '+8801701112233',
      'wechat': null,
      'region': 'Dhaka',
      'contact_person': 'Rahim Uddin',
    };
    const shenzhen = {
      'name': 'Shenzhen Med Co',
      'phone': '+8613800138000',
      'email': 'sales@szmed.example',
      'whatsapp': '+8613800138000',
      'wechat': 'szmed_01',
      'region': null,
      'contact_person': null,
    };
    Finder inCard(Finder f) => find.descendant(of: distributor, matching: f);
    Finder contactRow(String part) => find.byKey(Key('distributor.row.$part'));

    /// Scrolls the result page until the distributor card is built.
    Future<void> toDistributor(WidgetTester tester) =>
        tester.scrollUntilVisible(
          distributor,
          200,
          scrollable: find
              .descendant(
                of: find.byKey(const Key('result.list')),
                matching: find.byType(Scrollable),
              )
              .first,
        );

    uiTest('TC-UI-224 the distributor card under Product Image', (
      tester,
      shot,
    ) async {
      await resultWith(tester, distributor: dhaka);
      await toDistributor(tester);
      expect(distributor, findsOneWidget);
      expect(
        tester.getRect(distributor).top,
        greaterThan(tester.getRect(find.byType(ProductPictureCard)).bottom),
      );
      for (final text in [
        l10n.distributedBy,
        'Dhaka Pharma Ltd',
        l10n.whatsAppLabel,
        '+8801701112233',
      ]) {
        expect(inCard(find.text(text)), findsOneWidget, reason: text);
      }
      // Nothing else the answer sends: no region, contact person, phone
      // or email.
      for (final text in [
        'Dhaka',
        'Rahim Uddin',
        '+8801712345678',
        'orders@dhakapharma.example',
        l10n.weChatLabel,
      ]) {
        expect(inCard(find.text(text)), findsNothing, reason: text);
      }
      expect(
        tester
            .widgetList<FaIcon>(inCard(find.byType(FaIcon)))
            .map((i) => i.icon),
        [FontAwesomeIcons.whatsapp],
      );
      await tester.ensureVisible(distributor);
      await tester.pumpAndSettle();
      await shot('screen_result_distributor');
    });

    uiTest('TC-UI-225 copy WeChat; large font; no distributor, no card', (
      tester,
      _,
    ) async {
      final copied = <Object?>[];
      var app = await resultWith(tester, distributor: shenzhen);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') copied.add(call.arguments);
          return null;
        },
      );
      await toDistributor(tester);
      expect(
        inCard(
          find.byWidgetPredicate(
            (w) => w is FaIcon && w.icon == FontAwesomeIcons.weixin,
          ),
        ),
        findsOneWidget,
      );
      await app.tap(find.byKey(const Key('distributor.copy')));
      expect(copied, [
        {'text': 'szmed_01'},
      ]);
      expect(find.text(l10n.copied), findsOneWidget);

      // At font 2x and on the smallest phone, the longest parts: nothing
      // over an edge or cut. The result open, then the phone's font and
      // size changed.
      app = await resultWith(
        tester,
        distributor: {
          ...dhaka,
          'name': 'Guangzhou Pharmaceutical Distribution and Logistics Ltd',
          'wechat': 'guangzhou_pharma_distribution_01',
        },
      );
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpAndSettle();
      await toDistributor(tester);
      expectFits(tester);
      // The card under test. The whole page is laid out since N18, and a
      // long button label at 2x on 320 px ends in "…" by design
      // (TC-UI-031).
      expectNothingCut(
        tester,
        'distributor',
        within: find.byType(DistributorCard),
      );

      tester.platformDispatcher.clearTextScaleFactorTestValue();
      tester.view.reset();
      // Given to nobody, or an answer from before (no `distributor`), or
      // one of the wrong shape: no card, on either look.
      for (final (result, value) in <(String, Object?)>[
        ('valid', null),
        ('valid', #missing),
        ('valid', 'Dhaka Pharma Ltd'),
        ('warning', null),
      ]) {
        await resultWith(
          tester,
          result: result,
          reasons: result == 'warning' ? ['expired'] : const [],
          distributor: value,
        );
        expect(distributor, findsNothing, reason: '$result $value');
      }
    });

    test('TC-UI-226 the distributor and the brand icons, in one place', () {
      const card =
          'lib/features/verification/presentation/widgets/distributor_card.dart';
      final elsewhere = [
        for (final MapEntry(key: path, value: text) in sources().entries)
          for (final p in [
            'FontAwesomeIcons',
            'font_awesome_flutter',
          ])
            if (path != card && text.contains(p)) '$path: $p',
        // The static card of N15 is gone everywhere.
        for (final MapEntry(key: path, value: text) in sources().entries)
          for (final p in ['China Pharmaceutical', '+86 138'])
            if (text.contains(p)) '$path: $p',
      ];
      expect(elsewhere, isEmpty);
      final text = sources()[card]!;
      expect(text, contains('AppColors.weChat'));
      expect(text, contains('AppColors.whatsApp'));
      expect(text, isNot(contains('Color(0x')));
    });

    uiTest('TC-UI-264 the distributor: its WhatsApp chat', (tester, _) async {
      var app = await resultWith(tester, distributor: dhaka);
      await toDistributor(tester);
      await app.tap(find.byKey(const Key('distributor.whatsApp')));
      expect(app.launcher.whatsApps, ['+8801701112233']);
      // Nothing called or mailed; nothing said when the chat opened.
      expect(app.launcher.calls, isEmpty);
      expect(app.launcher.emails, isEmpty);
      expect(find.byType(SnackBar), findsNothing);

      // No app for it: the number, to use by hand.
      app = await resultWith(tester, distributor: dhaka);
      app.launcher.hasWhatsApp = false;
      await toDistributor(tester);
      await app.tap(find.byKey(const Key('distributor.whatsApp')));
      expect(find.text(l10n.noWhatsApp('+8801701112233')), findsOneWidget);
    });

    uiTest('TC-UI-265 an Invalid result names its distributor too', (
      tester,
      shot,
    ) async {
      await resultWith(
        tester,
        result: 'warning',
        reasons: ['recalled'],
        distributor: dhaka,
      );
      expect(find.text(l10n.resultInvalidTitle), findsWidgets);
      await toDistributor(tester);
      expect(distributor, findsOneWidget);
      expect(inCard(find.text('Dhaka Pharma Ltd')), findsOneWidget);
      // Under what was entered: an Invalid result shows no item details.
      expect(find.byType(ProductPictureCard), findsNothing);
      expect(
        tester.getRect(distributor).top,
        greaterThan(tester.getRect(find.byType(EnteredCard)).bottom),
      );
      await tester.ensureVisible(distributor);
      await tester.pumpAndSettle();
      await shot('screen_result_invalid_distributor');
    });

    uiTest('TC-UI-266 one way to reach them: WeChat first', (
      tester,
      _,
    ) async {
      Future<void> open(Map<String, Object?> d) async {
        await resultWith(tester, distributor: d);
        await toDistributor(tester);
      }

      // Both: WeChat only.
      await open(shenzhen);
      expect(contactRow('weChat'), findsOneWidget);
      expect(contactRow('whatsApp'), findsNothing);
      expect(inCard(find.text('+8613800138000')), findsNothing);
      // Each read as one: its label and value.
      expect(
        tester
            .getSemantics(
              find.descendant(
                of: contactRow('weChat'),
                matching: find.byType(MergeSemantics),
              ),
            )
            .label,
        '${l10n.weChatLabel}\nszmed_01',
      );

      // WhatsApp only.
      await open({...shenzhen, 'wechat': null});
      expect(contactRow('whatsApp'), findsOneWidget);
      expect(contactRow('weChat'), findsNothing);

      // Neither: the name, and no line under it.
      await open({...shenzhen, 'wechat': null, 'whatsapp': null});
      expect(inCard(find.text('Shenzhen Med Co')), findsOneWidget);
      expect(contactRow('weChat'), findsNothing);
      expect(contactRow('whatsApp'), findsNothing);
      expect(inCard(find.byType(Divider)), findsNothing);
    });

    // TC-UI-267: the mock build's answers are the Postman examples, whose
    // distributor is made up: no card there, even when the answer names
    // one; a real backend's build (staging, live) shows it.
    uiTest('TC-UI-267 the mock build shows no distributor', (
      tester,
      _,
    ) async {
      final app = await startApp(tester, showDistributor: false);
      await atOneX(tester);
      await lookUp(app);
      // The answer names one (the Postman example).
      expect(app.backend.requests.last.path, endsWith('lookups'));
      await tester.drag(
        find
            .descendant(
              of: find.byKey(const Key('result.list')),
              matching: find.byType(Scrollable),
            )
            .first,
        const Offset(0, -4000),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ProductPictureCard), findsOneWidget);
      expect(distributor, findsNothing);

      // From the build's values: off in mock, on in staging and live.
      for (final (flavor, shown) in [
        ('mock', false),
        ('staging', true),
        ('live', true),
      ]) {
        final config = AppConfig.fromValues(
          flavorName: flavor,
          baseUrl: 'https://api.example.test',
          clientSlug: 'ziska',
          officeEmail: '',
          officePhone: '',
        );
        expect(config.showDistributor, shown, reason: flavor);
      }
    });

    // TC-UI-227 … -228: the result page's Genuine card is pale yellow when
    // consumers checked the hidden code (the user's decision of 2026-11-30,
    // final.md §19 N16).
    Color topCardColor(WidgetTester tester) => tester
        .widget<AppCard>(
          find
              .descendant(
                of: find.byType(VerificationResultCard),
                matching: find.byType(AppCard),
              )
              .first,
        )
        .color;

    uiTest('TC-UI-227 checked: the Genuine card is pale yellow', (
      tester,
      _,
    ) async {
      expect(AppColors.checkedBackground, const Color(0xFFFFFDE0));
      await resultWith(tester, consumerTimes: 3);
      expect(topCardColor(tester), AppColors.checkedBackground);
      expect(tester.widget<AppPill>(consumerPill).tone, PillTone.danger);
    });

    uiTest('TC-UI-228 not checked, not said, or Invalid: as before', (
      tester,
      _,
    ) async {
      for (final consumer in <Object?>[
        #keep, // checked: false
        #missing,
        const {'checked': 'yes'},
      ]) {
        await resultWith(tester, consumer: consumer);
        expect(
          topCardColor(tester),
          AppColors.successBackground,
          reason: '$consumer',
        );
      }
      await resultWith(
        tester,
        result: 'warning',
        reasons: ['recalled'],
        consumerTimes: 2,
      );
      expect(topCardColor(tester), AppColors.dangerBackground);
    });

    // TC-UI-229 … -231: Scanner Mode's live card follows the same rule, from
    // the same card (the user's decision of 2026-12-01, final.md §19 N16).
    final live = find.byKey(const Key('session.latest'));

    /// A scan in Scanner Mode answered [result] with `consumer.checked`
    /// [checked] (app API guide §4.3: the lookup, `repeat` and `session`).
    Answer scanned({
      String result = 'valid',
      bool checked = true,
      String ref = 'MA-2026-004103',
      String serial = '1000311',
      Object? consumer,
    }) =>
        (request) => ok({
          'ref': ref,
          'result': result,
          'reasons': result == 'warning' ? ['recalled'] : <String>[],
          'at': '2026-11-25T03:20:41Z',
          'city': 'Dhaka',
          'consumer':
              consumer ??
              {
                'checked': checked,
                'times': checked ? 2 : 0,
                'first_at': checked ? '2026-11-02T08:40:00Z' : null,
                'last_at': checked ? '2026-11-20T14:05:12Z' : null,
              },
          'item': {
            'serial': serial,
            'code': '*****7K2',
            'product': {
              'name': 'Paracetamol 500',
              'generic_name': 'Paracetamol',
              'short_name': 'PCM500',
              'picture_url': null,
            },
            'batch': {
              'number': 'B-2291',
              'made': '2026-01-10',
              'expires': '2027-09-30',
            },
          },
          'repeat': false,
          'session': {
            'id': (request.data as Map)['session_id'],
            'scanned': 1,
            'valid': result == 'valid' ? 1 : 0,
            'warning': result == 'warning' ? 1 : 0,
            'not_found': 0,
            'unassigned': 0,
            'left': 4999,
          },
        });

    /// Scanner Mode, one QR scanned and answered [answer].
    Future<FlowApp> scannerScan(WidgetTester tester, Answer answer) async {
      final app = await start(
        tester,
        profile: Roles.only(['item:lookup', 'item:bulk_lookup']),
        overrides: {'POST lookups': answer},
      );
      await app.tap(find.byKey(const Key('verify.tool.bulk')));
      app.scanner.scan('https://example.test/q/Q8F2KD91XA7M');
      await tester.pumpAndSettle();
      return app;
    }

    Color liveCardColor(WidgetTester tester) => tester
        .widget<AppCard>(
          find.descendant(of: live, matching: find.byType(AppCard)).first,
        )
        .color;

    uiTest('TC-UI-229 Scanner Mode: a checked scan is pale yellow', (
      tester,
      shot,
    ) async {
      await scannerScan(tester, scanned());
      expect(live, findsOneWidget);
      expect(liveCardColor(tester), AppColors.checkedBackground);
      await shot('scanner_live_checked');
      // Out of Scanner Mode: the session ends (and its idle timer).
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    });

    uiTest('TC-UI-230 Scanner Mode: green, red, and the same result page', (
      tester,
      _,
    ) async {
      await scannerScan(tester, scanned(checked: false));
      expect(liveCardColor(tester), AppColors.successBackground);

      await scannerScan(tester, scanned(result: 'warning'));
      expect(liveCardColor(tester), AppColors.dangerBackground);

      // The yellow live card opens a result page that is yellow too.
      final app = await scannerScan(tester, scanned());
      await app.tap(live);
      final page = find.byType(LookupResultScreen);
      expect(page, findsOneWidget);
      expect(
        tester
            .widget<AppCard>(
              find
                  .descendant(
                    of: find.descendant(
                      of: page,
                      matching: find.byType(VerificationResultCard),
                    ),
                    matching: find.byType(AppCard),
                  )
                  .first,
            )
            .color,
        AppColors.checkedBackground,
      );
      // Back to Scanner Mode, then out of it: the session ends (and its
      // idle timer with it).
      for (var i = 0; i < 2; i++) {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
    });

    test('TC-UI-231 the checked rule in one place', () {
      const widgets = 'lib/features/verification/presentation/widgets/';
      const tokens = 'lib/shared/design_system/tokens/app_colors.dart';
      final code = sources();
      List<String> using(String text) => [
        for (final MapEntry(key: path, value: source) in code.entries)
          if (source.contains(text)) path,
      ]..sort();
      // The rule is written once: the result's getter.
      expect(using('consumerChecked == true'), [
        'lib/features/verification/domain/entities/lookup.dart',
      ]);
      // The big cards fill pale yellow; the rows and the banner keep their
      // colours and take a gold border (the user's decisions of
      // 2026-12-01).
      expect(using('checkedBackground'), [
        '${widgets}verification_result_card.dart',
        tokens,
      ]);
      // One rule picks the frame's colour for the rows and the banner
      // (`resultFrameColor`, 2026-12-03).
      expect(using('checkedBorder'), [
        '${widgets}verification_result_card.dart',
        tokens,
      ]);
      expect(using('checkedText'), isEmpty);
      expect(
        code['${widgets}session_scan_row.dart'],
        isNot(contains('tileColor')),
      );
      // Every display asks the rule.
      for (final path in [
        '${widgets}serial_stack_results.dart',
        '${widgets}session_rows_sliver.dart',
        '${widgets}session_summary_view.dart',
        '${widgets}verification_result_card.dart',
        '${widgets}scan_camera_area.dart',
      ]) {
        expect(code[path], contains('checkedByConsumers'), reason: path);
      }
      expect(
        code['${widgets}verification_result_card.dart'],
        isNot(contains('this.background')),
      );
    });

    // TC-UI-232 … -234: the rows and the camera banner keep their colours
    // and show a checked hidden code by a gold border (the user's
    // decisions of 2026-12-01, final.md §19 N16).
    ListTile row(WidgetTester tester, Key key) => tester.widget<ListTile>(
      find.descendant(of: find.byKey(key), matching: find.byType(ListTile)),
    );

    /// The colour the row's status line ("Genuine Product · …") is drawn in.
    Color? statusColor(WidgetTester tester, Key key) => drawnStyle(
      tester,
      find
          .descendant(
            of: find.byKey(key),
            matching: find.textContaining(' Product'),
          )
          .first,
    ).color;

    /// The colour of a row's frame: every row has one since 2026-12-03.
    Color? rowBorder(WidgetTester tester, Key key) {
      final box = find.descendant(
        of: find.byKey(key),
        matching: find.byKey(const Key('row.frame')),
      );
      if (box.evaluate().isEmpty) return null;
      final decoration =
          tester.widget<DecoratedBox>(box).decoration as BoxDecoration;
      return (decoration.border! as Border).top.color;
    }

    final banner = find.byKey(const Key('session.live'));
    Color bannerFill(WidgetTester tester) =>
        tester.widget<Material>(banner).color!;
    Color? bannerTitle(WidgetTester tester, String title) => drawnStyle(
      tester,
      find.descendant(of: banner, matching: find.text(title)),
    ).color;
    Color bannerBorder(WidgetTester tester) {
      final box =
          tester
                  .widget<Container>(
                    find
                        .descendant(
                          of: banner,
                          matching: find.byType(Container),
                        )
                        .first,
                  )
                  .decoration!
              as BoxDecoration;
      return (box.border! as Border).top.color;
    }

    uiTest('TC-UI-232 Scanner Mode: the banner and the rows', (
      tester,
      shot,
    ) async {
      expect(AppColors.checkedBorder, const Color(0xFFEAB308));
      var scans = 0;
      final app = await scannerScan(tester, (request) async {
        scans++;
        return scans == 1
            ? scanned(ref: 'MA-CHECKED')(request)
            : scanned(
                ref: 'MA-PLAIN',
                serial: '1000312',
                checked: false,
              )(request);
      });
      final genuine = l10n.resultValidTitle;
      // The banner keeps its colours; its border turns gold.
      expect(bannerFill(tester), AppColors.successBackground);
      expect(bannerTitle(tester, genuine), AppColors.success);
      expect(bannerBorder(tester), AppColors.checkedBorder);
      app.scanner.scan('https://example.test/q/A1B2C3D4E5F6');
      await tester.pumpAndSettle();
      expect(bannerFill(tester), AppColors.successBackground);
      expect(bannerTitle(tester, genuine), AppColors.success);
      expect(bannerBorder(tester), AppColors.success);

      await app.tap(find.byKey(const Key('session.finish')));
      expect(find.byKey(const Key('session.summary')), findsOneWidget);
      const checked = ValueKey('summary.MA-CHECKED');
      const plain = ValueKey('summary.MA-PLAIN');
      for (final key in [checked, plain]) {
        expect(row(tester, key).tileColor, isNull);
        expect(statusColor(tester, key), AppColors.success);
      }
      expect(rowBorder(tester, checked), AppColors.checkedBorder);
      expect(rowBorder(tester, plain), AppColors.success);
      await shot('scanner_summary_checked');
      await app.tap(find.byKey(const Key('session.done')));
    });

    uiTest('TC-UI-233 Serial Stack: only a checked Genuine row is bordered', (
      tester,
      shot,
    ) async {
      Map<String, Object?> item(
        String serial,
        String result, {
        required bool checked,
      }) => {
        'serial': serial,
        'ref': 'MA-$serial',
        'result': result,
        'reasons': result == 'warning' ? ['recalled'] : <String>[],
        'at': '2026-11-25T03:14:09Z',
        'city': 'Dhaka',
        'consumer': {
          'checked': checked,
          'times': checked ? 1 : 0,
          'first_at': null,
          'last_at': null,
        },
        'item': {
          'serial': serial,
          'code': '*****7K2',
          'product': {
            'name': 'Paracetamol 500',
            'generic_name': null,
            'short_name': null,
            'picture_url': null,
          },
          'batch': {'number': 'B-1042', 'made': null, 'expires': null},
        },
      };
      final app = await start(
        tester,
        profile: Roles.supervisor,
        overrides: {
          'POST lookups/serials': always(
            ok({
              'session': {
                'id': '7f3c2a10-5b1e-4c8e-9d4a-2e6f0b9c1d33',
                'scanned': 3,
                'valid': 2,
                'warning': 1,
                'not_found': 0,
                'unassigned': 0,
                'left': 4997,
              },
              'items': [
                item('1', 'valid', checked: true),
                item('2', 'valid', checked: false),
                item('3', 'warning', checked: true),
              ],
            }),
          ),
        },
      );
      await openTile(app, const Key('verify.tool.serials'));
      await app.enter(const Key('serials.input'), '1, 2, 3');
      await app.tap(find.byKey(const Key('serials.submit')));
      for (final (n, colour, border) in [
        ('1', AppColors.success, AppColors.checkedBorder),
        ('2', AppColors.success, AppColors.success),
        // Invalid: a red frame, never gold, checked or not.
        ('3', AppColors.danger, AppColors.danger),
      ]) {
        final key = Key('serials.row.$n');
        expect(row(tester, key).tileColor, isNull, reason: n);
        expect(statusColor(tester, key), colour, reason: n);
        expect(rowBorder(tester, key), border, reason: n);
      }
      await shot('serial_stack_checked');
    });

    uiTest('TC-UI-234 Invalid, odd or unknown: never gold', (tester, _) async {
      var app = await scannerScan(tester, scanned(result: 'warning'));
      expect(bannerFill(tester), AppColors.dangerBackground);
      expect(bannerTitle(tester, l10n.resultInvalidTitle), AppColors.danger);
      expect(bannerBorder(tester), AppColors.danger);
      await app.tap(find.byKey(const Key('session.finish')));
      const invalid = ValueKey('summary.MA-2026-004103');
      expect(statusColor(tester, invalid), AppColors.danger);
      expect(rowBorder(tester, invalid), AppColors.danger);
      await app.tap(find.byKey(const Key('session.done')));

      app = await scannerScan(
        tester,
        scanned(consumer: const {'checked': 'yes'}),
      );
      expect(bannerTitle(tester, l10n.resultValidTitle), AppColors.success);
      expect(bannerBorder(tester), AppColors.success);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // A row with no answer from this run (a session resumed from the
      // server): the app cannot know, so a Genuine one is green.
      await pumpUi(
        tester,
        const SessionScanRow(
          key: Key('resumed'),
          row: RecoveredScan(
            ref: 'MA-R1',
            outcome: LookupOutcome.valid,
            serial: '1000001',
            product: 'Paracetamol 500',
          ),
        ),
      );
      expect(statusColor(tester, const Key('resumed')), AppColors.success);
      expect(rowBorder(tester, const Key('resumed')), AppColors.success);
    });

    // TC-UI-235 … -237: Chinese (Simplified) as a third language, chosen
    // on Profile or with the button on every logged-out screen (the user's
    // decision of 2026-12-01, final.md §19 N17).
    final zh = lookupAppLocalizations(const Locale('zh'));
    final languageButton = find.byKey(const Key('auth.language'));

    Future<void> pickLanguage(FlowApp app, String code) async {
      await app.tap(languageButton);
      await app.tap(find.byKey(Key('language.$code')));
    }

    uiTest('TC-UI-235 Chinese from Login and from Profile', (
      tester,
      shot,
    ) async {
      final preferences = FakePreferencesService();
      var app = await startApp(
        tester,
        loggedIn: false,
        preferences: preferences,
      );
      await atOneX(tester);
      // At the top right, on the logo's row, not over the logo.
      final button = tester.getRect(languageButton);
      final logo = tester.getRect(find.byType(AppLogo));
      expect(button.right, phone.width - AppSpacing.screen);
      expect(button.left, greaterThan(logo.right));
      expect(button.height, greaterThanOrEqualTo(kMinInteractiveDimension));
      expect(
        tester.getSemantics(languageButton).getSemanticsData().label,
        contains('English'),
      );

      // The sheet lists the three languages, each in its own language.
      await app.tap(languageButton);
      for (final (code, name) in [
        ('en', 'English'),
        ('bn', 'বাংলা'),
        ('zh', '中文'),
      ]) {
        expect(
          find.descendant(
            of: find.byKey(Key('language.$code')),
            matching: find.text(name),
          ),
          findsOneWidget,
        );
      }
      await app.tap(find.byKey(const Key('language.zh')));
      // Login switches at once, and the choice is kept.
      expect(find.text(zh.loginTitle), findsOneWidget);
      expect(find.text(zh.loginButton), findsOneWidget);
      expect(preferences.language, 'zh');
      await shot('zh_login');

      // A restart opens in Chinese.
      app = await startApp(tester, loggedIn: false, preferences: preferences);
      await atOneX(tester);
      expect(find.text(zh.loginTitle), findsOneWidget);

      // Profile's sheet, logged in: back to English, then Chinese again.
      app = await startApp(tester, preferences: preferences);
      await atOneX(tester);
      await app.tap(tab(zh.tabProfile));
      await tester.scrollUntilVisible(
        find.byKey(const Key('profile.language')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await app.tap(find.byKey(const Key('profile.language')));
      await app.tap(find.byKey(const Key('language.en')));
      // Profile's language row names the language in its own language.
      expect(find.text(l10n.languageRow), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(preferences.language, 'en');
      await app.tap(find.byKey(const Key('profile.language')));
      await app.tap(find.byKey(const Key('language.zh')));
      expect(find.text(zh.languageRow), findsOneWidget);
      expect(find.text('中文'), findsOneWidget);
      expect(find.text(zh.tabProfile), findsWidgets);
      await tester.scrollUntilVisible(
        find.text(zh.tabProfile),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await shot('zh_profile');
    });

    uiTest('TC-UI-236 every logged-out screen; Chinese fits; Chinese dates', (
      tester,
      shot,
    ) async {
      // The button on every logged-out screen, the back arrow at the left.
      var app = await start(tester, loggedIn: false);
      Future<void> hasButton(String screen) async {
        expect(languageButton, findsOneWidget, reason: screen);
        final button = tester.getRect(languageButton);
        expect(button.right, phone.width - AppSpacing.screen, reason: screen);
      }

      await hasButton('Login');
      await app.tapText('Sign Up');
      await hasButton('Sign Up');
      expect(find.byIcon(LucideIcons.arrowLeft), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await app.tapText(l10n.forgotPassword);
      await hasButton('Forgot Password');
      await app.enter(const Key('forgot.email'), 'official@example.com');
      await app.tap(find.byKey(const Key('forgot.submit')));
      await hasButton('Reset Password');
      app = await start(tester, loggedIn: false);
      await logInToCode(app);
      await hasButton('Check Your Email');

      // Chinese chosen on a later screen switches that screen at once.
      await pickLanguage(app, 'zh');
      expect(find.text(zh.verifyCodeTitle), findsOneWidget);

      // Chinese at font 2x on the smallest phone: nothing over an edge.
      Future<void> small() async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        await tester.pumpAndSettle();
      }

      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.reset);
      app = await start(tester, loggedIn: false, language: 'zh');
      await small();
      expectFits(tester);
      expectNothingCut(tester, 'zh login');
      app = await start(tester, language: 'zh');
      await small();
      expectFits(tester);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      tester.view.reset();

      // A Chinese Genuine result: its texts and its date in Chinese.
      app = await start(
        tester,
        language: 'zh',
        overrides: {'POST lookups': always(lookup(consumerTimes: 1))},
      );
      await lookUp(app);
      expect(find.text(zh.resultValidTitle), findsWidgets);
      final checkedAt = textOf(
        tester,
        find.byKey(const Key('result.checkedAt')),
      );
      expect(checkedAt.data, contains('2026年'));
      expectFits(tester);
      await shot('zh_result');
    });

    test('TC-UI-237 the languages written once; Profile has no list', () {
      final code = sources();
      const languages = 'lib/core/locale/app_languages.dart';
      for (final name in ["'বাংলা'", "'中文'"]) {
        expect(
          [
            for (final MapEntry(key: path, value: text) in code.entries)
              if (text.contains(name)) path,
          ],
          [languages],
          reason: name,
        );
      }
      expect(
        code['lib/features/profile/presentation/screens/profile_screen.dart'],
        isNot(contains('static const _languages')),
      );
      expect(
        code['lib/features/authentication/presentation/widgets/auth_page.dart'],
        contains('LanguageButton('),
      );
    });
  });

  group('E. Text and fit', () {
    uiTest('TC-UI-142 key screens at font size 2×', (tester, shot) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      var app = await start(tester, loggedIn: false);
      expectFits(tester);
      expectNothingCut(tester, 'login');
      await shot('font2x_login');

      app = await start(tester);
      expectFits(tester);
      expectNothingCut(tester, 'verify');
      await shot('font2x_verify');
      await lookUp(app);
      expectFits(tester);
      expect(find.byType(VerificationResultCard), findsOneWidget);
      expectNothingCut(tester, 'result');
      await shot('font2x_result');

      app = await start(tester);
      await app.tap(tab(l10n.tabHistory));
      expectFits(tester);
      expectNothingCut(tester, 'history');
      await shot('font2x_history');
      await app.tap(tab(l10n.tabProfile));
      expectFits(tester);
      expectNothingCut(tester, 'profile');
      await shot('font2x_profile');
    });

    for (final scale in [1.0, 2.0]) {
      final name = scale == 1 ? 'bn' : 'bn_font2x';
      uiTest('TC-PROF-031 key screens in Bangla at font size ${scale}x', (
        tester,
        shot,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final bn = lookupAppLocalizations(const Locale('bn'));

        var app = await start(tester, loggedIn: false, language: 'bn');
        expect(find.text(bn.loginTitle), findsOneWidget);
        expectFits(tester);
        expectNothingCut(tester, 'login');
        await shot('${name}_login');

        app = await start(tester, language: 'bn');
        expectFits(tester);
        expectNothingCut(tester, 'check');
        await shot('${name}_check');
        await lookUp(app);
        expect(find.byType(VerificationResultCard), findsOneWidget);
        expectFits(tester);
        expectNothingCut(tester, 'result');
        await shot('${name}_result');

        app = await start(tester, language: 'bn');
        await app.tap(tab(bn.tabProfile));
        expectFits(tester);
        expectNothingCut(tester, 'profile');
        await shot('${name}_profile');
      });
    }

    uiTest('TC-UI-143 long texts', (tester, shot) async {
      final longName =
          ('Paracetamol and Caffeine Extended Release Film Coated '
                      'Tablets for Adults ' *
                  4)
              .substring(0, 200);
      var app = await start(
        tester,
        overrides: {
          'POST lookups': always(lookup(product: {'name': longName})),
        },
      );
      await lookUp(app);
      expectFits(tester);
      expect(find.text(longName), findsOneWidget);
      await shot('long_result');

      final longShop = ('Rahim Store and Pharmacy, Mirpur Road, Dhanmondi ' * 3)
          .substring(0, 100);
      app = await start(
        tester,
        profile: Roles.supervisor,
        overrides: {
          'GET retail-users': always(
            ok({
              'retail_users': [
                {'id': '1', 'name': longShop, 'email': 'ra***@gmail.com'},
              ],
              'next_cursor': null,
            }),
          ),
        },
      );
      await openTile(app, const Key('verify.tool.report'));
      await app.tap(find.byKey(const Key('report.retailUser')));
      expectFits(tester);
      await shot('long_retail_users');

      final longNote = ('The seal is cut and the label is blurred. ' * 30)
          .substring(0, 1000);
      app = await start(
        tester,
        overrides: {
          'GET incidents': always(
            ok({
              'reports': [
                {
                  'id': 1042,
                  'at': '2026-11-12T04:30:00Z',
                  'note': longNote,
                  'photos': 3,
                  'check_ref': 'MA-2026-000777',
                  'retail_user': {'id': '1', 'name': longShop},
                },
              ],
              'next_cursor': null,
            }),
          ),
        },
      );
      await openTile(app, const Key('verify.tool.myReports'));
      expectFits(tester);
      await shot('long_my_reports');
    });

    uiTest('TC-UI-144 missing values', (tester, shot) async {
      var app = await start(
        tester,
        overrides: {
          'POST lookups': always(
            lookup(
              product: {'generic_name': null, 'short_name': null},
              batch: {'made': null, 'expires': null},
            ),
          ),
        },
      );
      await lookUp(app);
      expectFits(tester);
      // SRS FR-LKP-06: every field appears; a missing one is blank ("—").
      for (final label in [
        l10n.genericLabel,
        l10n.shortNameLabel,
        l10n.madeLabel,
        l10n.expiresLabel,
      ]) {
        await tester.scrollUntilVisible(
          find.text(label),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('—'), findsNWidgets(4));
      expect(find.text(l10n.batchLabel), findsOneWidget);
      await shot('missing_result');

      app = await start(
        tester,
        overrides: {
          'GET checks': always(
            checks(
              check: {
                'serial': null,
                'product': null,
                'batch': null,
                'reasons': <String>[],
                'result': 'not_found',
              },
            ),
          ),
        },
      );
      await app.tap(tab(l10n.tabHistory));
      expectFits(tester);
      await shot('missing_history');
    });

    uiTest('TC-UI-145 large numbers', (tester, shot) async {
      var app = await start(
        tester,
        overrides: {
          'GET checks': always(
            checks(
              totals: {
                'total': 999999,
                'valid': 999999,
                'warning': 999999,
                'not_found': 999999,
                'unassigned': 999999,
              },
            ),
          ),
        },
      );
      await app.tap(tab(l10n.tabHistory));
      expectFits(tester);
      expect(historyChipCount(tester, 'all'), 999999);
      // All and Genuine; Invalid adds three of them up.
      expect(find.text('999999'), findsNWidgets(2));
      expect(historyChipCount(tester, 'invalid'), 2999997);
      await shot('big_history');

      app = await start(
        tester,
        overrides: {
          'POST lookups': always(
            lookup(
              result: 'warning',
              reasons: const ['expired'],
              consumerTimes: 99999,
            ),
          ),
        },
      );
      await lookUp(app);
      expectFits(tester);
      await shot('big_result');

      app = await start(tester);
      await openTile(app, const Key('verify.tool.serials'));
      await app.enter(
        const Key('serials.input'),
        List.generate(50, (i) => '${i + 1}').join(','),
      );
      await app.tap(find.byKey(const Key('serials.submit')));
      expectFits(tester);
      expect(find.bySemanticsLabel('Scanned: 50'), findsOneWidget);
      await shot('big_serial_stack');
    });

    uiTest('TC-UI-146 the smallest width', (tester, shot) async {
      Future<void> narrow() async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        await tester.pumpAndSettle();
      }

      await start(tester, loggedIn: false);
      await narrow();
      expectFits(tester);
      await shot('narrow_login');

      final app = await start(
        tester,
        overrides: {
          'POST lookups': always(
            lookup(
              result: 'warning',
              reasons: const ['expired', 'recalled'],
            ),
          ),
        },
      );
      await narrow();
      await lookUp(app);
      expectFits(tester);
      // A problem item is Invalid, its reasons not shown.
      expect(find.text(l10n.resultInvalidTitle), findsWidgets);
      expect(find.text('Expired'), findsNothing);
      await shot('narrow_result_warning');
    });
  });

  test('TC-UI-159 components of §14.1 exist', () {
    final spec = File('final.md').readAsStringSync();
    final table = spec.substring(
      spec.indexOf('### 14.1 Reusable Components'),
      spec.indexOf('### 14.2 UI States'),
    );
    final names = {
      for (final row in table.split('\n').where((l) => l.startsWith('| `')))
        for (final m in RegExp(
          '`([A-Z][A-Za-z]+)(<T>)?`',
        ).allMatches(row.split('|')[1]))
          m.group(1)!,
    };
    expect(names, contains('AppButton'));
    final code = sources().values.join('\n');
    final missing = {
      for (final n in names)
        if (!RegExp('class $n\\b').hasMatch(code)) n,
    };

    // Each component not built by its name is recorded in decision sheet
    // Q20 (built under another name, or not built).
    final sheet = File('docs/decision-sheet.md').readAsStringSync();
    final q20 = sheet.substring(
      sheet.indexOf('### Q20.'),
      sheet.indexOf('### Q21.'),
    );
    expect([
      for (final n in missing)
        if (!q20.contains('`$n`')) n,
    ], isEmpty);
    // And Q20 lists nothing that is built now.
    final listed = RegExp(r'not built \(([^)]*)\)').firstMatch(q20)!.group(1)!;
    final built = [
      for (final m in RegExp('`([A-Za-z]+)`').allMatches(listed))
        if (!missing.contains(m.group(1))) m.group(1),
    ];
    expect(built, isEmpty);
  });
}
