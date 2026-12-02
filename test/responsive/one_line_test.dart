import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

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
