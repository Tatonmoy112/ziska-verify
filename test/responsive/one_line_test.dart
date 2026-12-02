import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ziska_verify/shared/design_system/theme/app_theme.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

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
void main() {
  setUpAll(loadUiFonts);

  const widths = [430.0, 412.0, 393.0, 360.0, 320.0];
  const sizes = [1.0, 1.15, 1.3];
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

  for (final lang in ['en', 'bn', 'zh']) {
    for (final scene in scenes.where((s) => pages.contains(s.name))) {
      testWidgets('TC-UI-241 ${scene.name} ($lang): one line stays one '
          'line', (tester) async {
        final c = SceneCtx(tester, lang);
        await scene.open(c);
        final view = tester.view;
        final ratio = view.devicePixelRatio;
        final wrapped = <String>[];
        final cut = <String>{};
        try {
          for (final size in sizes) {
            final lines = <String, Map<double, int>>{};
            for (final width in widths) {
              view.physicalSize = Size(width, width * 2.05) * ratio;
              tester.platformDispatcher.textScaleFactorTestValue = size;
              await tester.pump();
              await tester.pump();
              for (final p in visibleParagraphs(tester)) {
                final text = p.text.toPlainText().trim();
                if (text.isEmpty || _sentence(text) || !_guarded(p)) continue;
                final id = '$text  [${pathOf(_element(p))}]';
                if (p.didExceedMaxLines) cut.add('$id at $width dp, ${size}x');
                (lines[id] ??= {})[width] = linesOf(p);
              }
            }
            for (final MapEntry(key: id, value: at) in lines.entries) {
              if (at[430] != 1) continue;
              for (final MapEntry(key: width, value: n) in at.entries) {
                if (n > 1) wrapped.add('$id: $n lines at $width dp, ${size}x');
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

const _titled = {'AuthPage', 'AppBottomSheet', 'AlertDialog', 'AppEmptyState'};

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
