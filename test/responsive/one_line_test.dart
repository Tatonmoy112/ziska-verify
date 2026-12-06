import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ziska_verify/shared/design_system/theme/app_theme.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

import '../flow/harness.dart';
import '../ui/ui_helpers.dart';
import 'sweep_support.dart';

/// TC-UI-241 (docs/test-cases/15-ui.md): the large phone's one line, kept
/// on every phone. Group 1 of production audit step 9 (P-94, P-98, P-100,
/// P-102, P-103, P-105, P-107): a search or field hint, an app bar title,
/// the role dropdown's hint, a list row, a row title, Profile's counts, a
/// Sessions row, and a page's, sheet's, dialog's or empty state's title
/// that is one line on a 430 dp phone is one line on every phone down to
/// 320 dp, at font sizes up to 1.3x, in English, Bangla and Chinese, and
/// is never cut (final.md §19 N19).
const _widths = [430.0, 412.0, 393.0, 360.0, 320.0];
const _sizes = [1.0, 1.15, 1.3];

void main() {
  setUpAll(loadUiFonts);

  const widths = _widths;
  const sizes = _sizes;
  const pages = {
    'history',
    'history-refused',
    'retail-picker',
    'check-picker',
    'sign-up',
    'scanner',
    'stack-form',
    'stack-results',
    'scanner-summary',
    'profile',
    'check-tools',
    'sessions',
    'login',
    'change-password',
    'profile-logout-dialog',
  };

  _oneLineCase('TC-UI-241', pages, _guarded);

  // TC-UI-245 (P-101, P-104, P-109): the texts that a badge, a button or an
  // icon squeezed, and the camera's, keep their one line: History's rows,
  // the result page's Checked By, Consumer Check, time and place, the
  // distributor, the item's details, Profile's name, My Reports' dates and
  // the camera's hint and pill (the user's layouts of 2026-12-02).
  const layoutPages = {
    'history',
    'check-picker',
    'result-genuine',
    'result-genuine-checked',
    'result-invalid',
    'result-bottom',
    'profile',
    'check',
    'scanner',
    'my-reports',
  };
  _oneLineCase('TC-UI-245', layoutPages, _laidOut);

  // TC-UI-248 (P-108, P-110): a button's or a link's label, Scanner Mode's
  // live card and the Add Photo tile keep their one line; Report's links
  // carry "(optional)" on a small line of their own (the user's choice of
  // 2026-12-03).
  const actionPages = {
    'result-genuine',
    'result-invalid',
    'result-not-found-serial',
    'result-bottom',
    'stack-results',
    'scanner-summary',
    'scanner-live',
    'report',
    'report-photos',
  };
  _oneLineCase('TC-UI-248', actionPages, _action);

  testWidgets('TC-UI-248 "(optional)" sits under its link', (tester) async {
    await scenes
        .firstWhere((s) => s.name == 'report')
        .open(SceneCtx(tester, 'en'));
    for (final key in ['report.retailUser', 'report.check']) {
      final link = find.byKey(Key(key));
      final note = find.descendant(of: link, matching: find.text('(optional)'));
      expect(note, findsOneWidget, reason: key);
      final label = find.descendant(
        of: link,
        matching: find.textContaining(
          key == 'report.check' ? 'Link One of Your Checks' : 'Retail User',
        ),
      );
      expect(
        tester.getTopLeft(note).dy,
        greaterThan(tester.getTopLeft(label).dy),
        reason: key,
      );
    }
  });

  // TC-UI-250: a number on the result page (the WeChat number, the serial,
  // the batch, the hidden code) is always one line, drawn as small as it
  // must be, on every phone and at every font size (the user's choice of
  // 2026-12-03). The longest a serial can be (19 digits) and a long batch.
  const longSerial = '1234567890123456789';
  const longBatch = 'BATCH-2026-0001-ABCDEF';
  for (final lang in ['en', 'bn', 'zh']) {
    testWidgets('TC-UI-250 ($lang): every number on the result page keeps '
        'one line', (tester) async {
      final c = SceneCtx(tester, lang);
      await c.start(
        overrides: {
          'POST lookups': always(
            ok(
              lookupBody('200 valid: genuine', (d) {
                final item = d['item'] as Map<String, dynamic>;
                item['serial'] = longSerial;
                (item['batch'] as Map<String, dynamic>)['number'] = longBatch;
              })['data'],
            ),
          ),
        },
      );
      await c.lookUp(longSerial);
      const numbers = [
        longSerial,
        longBatch,
        '*****7K2',
        // The distributor's phone and WhatsApp (the same in the example) and
        // email (N25).
        '+8801712345678',
        'orders@dhakapharma.example',
      ];
      final view = tester.view;
      final ratio = view.devicePixelRatio;
      final problems = <String>{};
      try {
        for (final width in _widths) {
          for (final size in const [1.0, 1.15, 1.3, 2.0, 3.0]) {
            final errors = <FlutterErrorDetails>[];
            final previous = FlutterError.onError;
            FlutterError.onError = errors.add;
            try {
              // Tall enough that the whole page is laid out at once.
              view.physicalSize = Size(width, 6000) * ratio;
              tester.platformDispatcher.textScaleFactorTestValue = size;
              await tester.pump();
              await tester.pump();
            } finally {
              FlutterError.onError = previous;
            }
            tester.takeException();
            for (final e in errors) {
              problems.add(
                '${e.exceptionAsString().split('\n').first} at $width dp, '
                '${size}x',
              );
            }
            for (final number in numbers) {
              final shown = [
                for (final p in visibleParagraphs(tester))
                  if (p.text.toPlainText().contains(number)) p,
              ];
              if (shown.isEmpty) problems.add('$number not shown');
              for (final p in shown) {
                if (linesOf(p) > 1 || p.didExceedMaxLines) {
                  problems.add(
                    '"${p.text.toPlainText()}" on ${linesOf(p)} lines at '
                    '$width dp, ${size}x',
                  );
                }
              }
            }
          }
        }
      } finally {
        tester.platformDispatcher.clearTextScaleFactorTestValue();
        view.reset();
        await tester.pump();
      }
      expect(problems, isEmpty);
    });
  }

  // TC-UI-251: the consumer check's badge ("Checked" / "Not Checked")
  // sits beside "Hidden Code Check", on the same line, on every phone and
  // at every font size; up to 1.3x the label keeps one line (the user's
  // choice of 2026-12-03, with their Bangla screenshot).
  const consumerLabel = {
    'en': 'Hidden Code Check',
    'bn': 'গোপন কোড যাচাই',
    'zh': '隐藏码查验',
  };
  for (final lang in ['en', 'bn', 'zh']) {
    for (final scene in ['result-genuine', 'result-genuine-checked']) {
      testWidgets('TC-UI-251 $scene ($lang): the badge beside Hidden Code '
          'Check', (tester) async {
        await scenes
            .firstWhere((s) => s.name == scene)
            .open(SceneCtx(tester, lang));
        final view = tester.view;
        final ratio = view.devicePixelRatio;
        final label = find.text(consumerLabel[lang]!);
        final badge = find.byKey(const Key('result.consumer'));
        final problems = <String>{};
        try {
          for (final width in _widths) {
            for (final size in const [1.0, 1.15, 1.3, 2.0, 3.0]) {
              final errors = <FlutterErrorDetails>[];
              final previous = FlutterError.onError;
              FlutterError.onError = errors.add;
              try {
                view.physicalSize = Size(width, 6000) * ratio;
                tester.platformDispatcher.textScaleFactorTestValue = size;
                await tester.pump();
                await tester.pump();
              } finally {
                FlutterError.onError = previous;
              }
              tester.takeException();
              final at = '$width dp, ${size}x';
              for (final e in errors) {
                problems.add(
                  '${e.exceptionAsString().split('\n').first} at $at',
                );
              }
              final l = tester.getRect(label);
              final b = tester.getRect(badge);
              if (b.center.dy < l.top || b.center.dy > l.bottom) {
                problems.add("the badge is not on the label's line at $at");
              }
              if (b.left < l.right - 0.5) {
                problems.add('the badge is not beside the label at $at');
              }
              final text = tester.renderObject<RenderParagraph>(
                find.descendant(of: label, matching: find.byType(RichText)),
              );
              if (text.didExceedMaxLines) problems.add('label cut at $at');
              if (size <= OneLineText.largestOneLineFont && linesOf(text) > 1) {
                problems.add('label on ${linesOf(text)} lines at $at');
              }
            }
          }
        } finally {
          tester.platformDispatcher.clearTextScaleFactorTestValue();
          view.reset();
          await tester.pump();
          await closeScene(tester, scene);
        }
        expect(problems, isEmpty);
      });
    }
  }

  testWidgets('TC-UI-245 the role and the city on their own lines; the '
      'badge beside its label', (tester) async {
    final c = SceneCtx(tester, 'en');
    await scenes.firstWhere((s) => s.name == 'result-genuine').open(c);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    // The role under the name, in the Checked By box.
    expect(top('Supervisor'), greaterThan(top('Karim Supervisor')));
    // The city under the time.
    expect(
      tester.getTopLeft(find.byKey(const Key('result.checkedPlace'))).dy,
      greaterThan(
        tester.getTopLeft(find.byKey(const Key('result.checkedAt'))).dy,
      ),
    );
    // The consumers' badge beside "Hidden Code Check", on its line (the
    // user's choice of 2026-12-03, TC-UI-251).
    final badge = tester.getRect(find.byKey(const Key('result.consumer')));
    final label = tester.getRect(find.text('Hidden Code Check'));
    expect(badge.center.dy, inInclusiveRange(label.top, label.bottom));
    expect(badge.left, greaterThanOrEqualTo(label.right - 0.5));
  });

  // TC-UI-243 (P-95, P-96, P-97, P-112): a group of chips that is one row
  // on a 430 dp phone stays one row on every phone, unless it would need
  // to be drawn under 80% (then it may wrap: the user's choice for
  // History's chips); nothing scrolls sideways; the Report page's photo
  // tiles stay one row.
  const groupPages = {
    'history',
    'history-filters',
    'scanner',
    'stack-results',
    'scanner-summary',
    'sessions',
    'my-reports',
    'my-reports-detail',
    'report-photos',
  };
  for (final lang in ['en', 'bn', 'zh']) {
    for (final scene in scenes.where((s) => groupPages.contains(s.name))) {
      testWidgets('TC-UI-243 ${scene.name} ($lang): a group stays one '
          'row', (tester) async {
        await scene.open(SceneCtx(tester, lang));
        final view = tester.view;
        final ratio = view.devicePixelRatio;
        final wrapped = <String>[];
        final sideways = <String>{};
        final tiles = <String>{};
        try {
          for (final size in sizes) {
            final rows = <String, Map<double, ({int rows, double fit})>>{};
            for (final width in widths) {
              view.physicalSize = Size(width, width * 2.05) * ratio;
              tester.platformDispatcher.textScaleFactorTestValue = size;
              await tester.pump();
              await tester.pump();
              for (final r in tester.allRenderObjects.whereType<RenderWrap>()) {
                final creator = r.debugCreator;
                if (!r.attached || !r.hasSize || creator is! DebugCreator) {
                  continue;
                }
                if (!isShown(creator.element)) continue;
                final id = pathOf(creator.element);
                (rows[id] ??= {})[width] = (rows: _rows(r), fit: _fit(r));
              }
              for (final s in visibleScrollables(tester)) {
                final position = s.position;
                if (position.axis != Axis.horizontal ||
                    !position.hasContentDimensions ||
                    position.maxScrollExtent <= 0.5 ||
                    s.context.findAncestorWidgetOfExactType<EditableText>() !=
                        null) {
                  continue;
                }
                sideways.add('${pathOf(s.context as Element)} at $width dp');
              }
              if (scene.name == 'report-photos') {
                final tops = {
                  for (final e in find.byType(Image).evaluate())
                    tester.getTopLeft(find.byWidget(e.widget)).dy.round(),
                };
                if (tops.length > 1) tiles.add('$width dp, ${size}x');
              }
            }
            for (final MapEntry(key: id, value: at) in rows.entries) {
              if (at[430]?.rows != 1) continue;
              for (final MapEntry(key: width, value: v) in at.entries) {
                if (v.rows > 1 && v.fit >= 0.8) {
                  wrapped.add(
                    '$id: ${v.rows} rows at $width dp, ${size}x '
                    '(fits at ${(v.fit * 100).floor()}%)',
                  );
                }
              }
            }
          }
        } finally {
          tester.platformDispatcher.clearTextScaleFactorTestValue();
          view.reset();
          await tester.pump();
          await closeScene(tester, scene.name);
        }
        expect(wrapped, isEmpty, reason: 'one row on 430 dp, more here');
        expect(sideways, isEmpty, reason: 'cut at the edge');
        expect(tiles, isEmpty, reason: 'photo tiles on more than one row');
      });
    }
  }

  // TC-UI-249 (P-111): at the large font sizes (1.5x, 2x, 3x) text may
  // wrap but is never cut and never overflows, on every page, on the
  // narrowest phones, in three languages. My Reports' two-line note preview
  // is the one text cut on purpose (the user's choice of 2026-12-03): the
  // whole note opens in its sheet.
  for (final lang in ['en', 'bn', 'zh']) {
    for (final scene in scenes) {
      testWidgets('TC-UI-249 ${scene.name} ($lang): nothing cut or over an '
          'edge at a large font', (tester) async {
        await scene.open(SceneCtx(tester, lang));
        final view = tester.view;
        final ratio = view.devicePixelRatio;
        final problems = <String>{};
        try {
          for (final width in const [320.0, 360.0]) {
            for (final size in const [1.5, 2.0, 3.0]) {
              final errors = <FlutterErrorDetails>[];
              final previous = FlutterError.onError;
              FlutterError.onError = errors.add;
              try {
                view.physicalSize = Size(width, width * 2.05) * ratio;
                tester.platformDispatcher.textScaleFactorTestValue = size;
                await tester.pump();
                await tester.pump();
              } finally {
                FlutterError.onError = previous;
              }
              tester.takeException();
              for (final e in errors) {
                final text = e.exceptionAsString().split('\n').first;
                problems.add('$text at $width dp, ${size}x');
              }
              for (final p in visibleParagraphs(tester)) {
                // A paragraph waiting for layout is not on screen.
                if (p.debugNeedsLayout) continue;
                if (!p.didExceedMaxLines || isNotePreview(p)) continue;
                final text = p.text.toPlainText().trim();
                problems.add(
                  '"$text" [${pathOf(_element(p))}] cut at $width dp, '
                  '${size}x',
                );
              }
            }
          }
        } finally {
          tester.platformDispatcher.clearTextScaleFactorTestValue();
          view.reset();
          await tester.pump();
          await closeScene(tester, scene.name);
        }
        expect(problems, isEmpty);
      });
    }
  }

  // TC-UI-244 (P-99): a field's error is a sentence: it gets the lines it
  // needs, at every phone width and every font size, and is never cut.
  test("TC-UI-244 the theme gives a field's error its lines", () {
    expect(
      AppTheme.light().inputDecorationTheme.errorMaxLines,
      greaterThanOrEqualTo(10),
    );
  });
  const errorPages = {'check-refused', 'login-failed', 'fields-errors'};
  for (final lang in ['en', 'bn', 'zh']) {
    for (final scene in scenes.where((s) => errorPages.contains(s.name))) {
      testWidgets('TC-UI-244 ${scene.name} ($lang): an error is never cut', (
        tester,
      ) async {
        await scene.open(SceneCtx(tester, lang));
        final view = tester.view;
        final ratio = view.devicePixelRatio;
        final cut = <String>{};
        try {
          for (final size in [1.0, 1.15, 1.3, 1.5, 2.0, 3.0]) {
            for (final width in widths) {
              view.physicalSize = Size(width, width * 2.05) * ratio;
              tester.platformDispatcher.textScaleFactorTestValue = size;
              await tester.pump();
              await tester.pump();
              for (final p in visibleParagraphs(tester)) {
                if (!p.didExceedMaxLines || !_inFieldNotHint(p)) continue;
                cut.add(
                  '${p.text.toPlainText()} at $width dp, ${size}x',
                );
              }
            }
          }
        } finally {
          tester.platformDispatcher.clearTextScaleFactorTestValue();
          view.reset();
          await tester.pump();
        }
        expect(cut, isEmpty, reason: 'a field error cut');
      });
    }
  }

  // P-94: History's filter button is inside its search box (the user's
  // choice of 2026-12-02), so the hint has the room for one line.
  testWidgets('TC-UI-241 the filter is inside the History search box', (
    tester,
  ) async {
    final scene = scenes.firstWhere((s) => s.name == 'history');
    await scene.open(SceneCtx(tester, 'en'));
    expect(
      find.ancestor(
        of: find.byKey(const Key('history.filters')),
        matching: find.byKey(const Key('history.search')),
      ),
      findsOneWidget,
    );
  });
}

Element _element(RenderParagraph p) =>
    (p.debugCreator! as DebugCreator).element;

/// A full sentence (a message, a hint, an error): P-106 and P-99, not this
/// group.
bool _sentence(String text) => RegExp(r'[.।。!?！？]$').hasMatch(text);

/// Group 1's own: inside one of its components, or a title.
bool _guarded(RenderParagraph p) {
  var guarded = false;
  final style = p.text.style;
  final big = (style?.fontSize ?? 0) >= 17;
  _element(p).visitAncestorElements((a) {
    final type = a.widget.runtimeType.toString();
    final key = a.widget.key;
    final keyed = key is ValueKey<String> ? key.value : '';
    if (_components.contains(type) ||
        keyed == 'profile.stats' ||
        keyed.startsWith('sessions.row.')) {
      guarded = true;
    } else if (_titled.contains(type) && big) {
      guarded = true;
    }
    return !guarded;
  });
  return guarded || (big && _headline(p));
}

/// A page's headline: the largest text on a page with no other frame.
bool _headline(RenderParagraph p) => (p.text.style?.fontSize ?? 0) >= 22;

const _components = {
  'AppSearchField',
  'NavyAppBar',
  'AppDropdownField<int>',
  'ScanResultRow',
  'IconActionTile',
  'AppTextField',
};

const _titled = {
  'AuthPage',
  'AlertDialog',
  'AppDialog',
  'AppEmptyState',
};

/// A group's rows, by its children's tops.
int _rows(RenderWrap r) {
  final tops = <double>{};
  r.visitChildren((c) {
    final data = c.parentData;
    if (data is WrapParentData) tops.add(data.offset.dy);
  });
  return tops.length;
}

/// The share of the group's one row that has room: the nearest width
/// limit above it over its one-row width. A `RenderWrap`'s intrinsic width
/// leaves out the spacing between its children, so it is added here.
double _fit(RenderWrap r) {
  var children = 0;
  r.visitChildren((_) => children++);
  final needed =
      r.getMaxIntrinsicWidth(double.infinity) +
      r.spacing * (children > 0 ? children - 1 : 0);
  RenderObject? box = r;
  while (box is RenderBox) {
    final room = box.constraints.maxWidth;
    if (room.isFinite) return needed <= 0 ? 1 : room / needed;
    box = box.parent;
  }
  return 1;
}

/// Inside a field's decoration (its error or helper), not its hint, which
/// is `OneLineText` and the large-font group's (P-111).
bool _inFieldNotHint(RenderParagraph p) {
  var field = false;
  var hint = false;
  _element(p).visitAncestorElements((a) {
    if (a.widget is OneLineText) hint = true;
    if (a.widget is InputDecorator) {
      field = true;
      return false;
    }
    return true;
  });
  return field && !hint;
}

/// Registers, per language and page, a test that every [guarded] text that
/// is one line on a 430 dp phone stays one line on every narrower phone, at
/// 1.0x to 1.3x, and is never cut.
void _oneLineCase(
  String id,
  Set<String> pages,
  bool Function(RenderParagraph p) guarded,
) {
  for (final lang in ['en', 'bn', 'zh']) {
    for (final scene in scenes.where((s) => pages.contains(s.name))) {
      testWidgets('$id ${scene.name} ($lang): one line stays one line', (
        tester,
      ) async {
        await scene.open(SceneCtx(tester, lang));
        final view = tester.view;
        final ratio = view.devicePixelRatio;
        final wrapped = <String>[];
        final cut = <String>{};
        try {
          for (final size in _sizes) {
            final lines = <String, Map<double, int>>{};
            for (final width in _widths) {
              view.physicalSize = Size(width, width * 2.05) * ratio;
              tester.platformDispatcher.textScaleFactorTestValue = size;
              await tester.pump();
              await tester.pump();
              for (final p in visibleParagraphs(tester)) {
                final text = p.text.toPlainText().trim();
                if (text.isEmpty || _sentence(text) || !guarded(p)) continue;
                final key = '$text  [${pathOf(_element(p))}]';
                if (p.didExceedMaxLines) cut.add('$key at $width dp, ${size}x');
                (lines[key] ??= {})[width] = linesOf(p);
              }
            }
            for (final MapEntry(:key, value: at) in lines.entries) {
              if (at[430] != 1) continue;
              for (final MapEntry(key: width, value: n) in at.entries) {
                if (n > 1) wrapped.add('$key: $n lines at $width dp, ${size}x');
              }
            }
          }
        } finally {
          tester.platformDispatcher.clearTextScaleFactorTestValue();
          view.reset();
          await tester.pump();
          await closeScene(tester, scene.name);
        }
        expect(wrapped, isEmpty, reason: 'one line on 430 dp, more here');
        expect(cut, isEmpty, reason: 'cut');
      });
    }
  }
}

/// Group 4's own (P-101, P-104, P-109).
bool _laidOut(RenderParagraph p) {
  var found = false;
  _element(p).visitAncestorElements((a) {
    final type = a.widget.runtimeType.toString();
    final key = a.widget.key;
    final keyed = key is ValueKey<String> ? key.value : '';
    found =
        _layouts.contains(type) ||
        _layoutKeys.contains(keyed) ||
        keyed.startsWith('reports.row.');
    return !found;
  });
  return found;
}

/// Group 5's own (P-108, P-110): buttons, links, the live card and the
/// Add Photo tile.
bool _action(RenderParagraph p) {
  var found = false;
  _element(p).visitAncestorElements((a) {
    final type = a.widget.runtimeType.toString();
    final key = a.widget.key;
    final keyed = key is ValueKey<String> ? key.value : '';
    found =
        _actions.contains(type) ||
        keyed == 'session.live' ||
        keyed == 'report.addPhoto';
    return !found;
  });
  return found;
}

const _actions = {'AppButton', 'TextButton'};

const _layouts = {
  'CheckTile',
  'CheckedByCard',
  'ConsumerCheckCard',
  'DistributorCard',
  'LabelValueRow',
  'VerificationResultCard',
};

const _layoutKeys = {
  'profile.identity',
  'scanner.hint',
  'session.hint',
  'scanner.status',
};
