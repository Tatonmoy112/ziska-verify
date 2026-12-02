@Tags(['sweep'])
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/app/router/route_paths.dart';

import '../fakes/fake_preferences_service.dart';
import '../fakes/postman_examples.dart';
import '../fakes/roles.dart';
import '../flow/harness.dart';
import '../ui/ui_helpers.dart';

/// Step 9 of docs/production-audit.md: every page, at every phone width
/// from 320 to 430 dp, at every font size, in English, Bangla and Chinese,
/// read for text that overflows, is cut, or takes a second line where one
/// is meant (the user's rules of 2026-12-02). It finds and reports only:
/// `build/responsive/findings.md`, with screenshots; it never fails.
///
/// Run only when asked, as it takes minutes:
/// `SWEEP=1 flutter test test/responsive` (bash), or set `SWEEP=1` first.
void main() {
  final asked = Platform.environment['SWEEP'] == '1';
  setUpAll(loadUiFonts);
  tearDownAll(() {
    if (asked) _writeReport();
  });

  for (final lang in _langs) {
    for (final scene in _scenes) {
      testWidgets('sweep $lang ${scene.name}', skip: !asked, (tester) async {
        try {
          await scene.open(_Ctx(tester, lang));
        } on Object catch (e) {
          _unreached.add('${scene.name} ($lang): ${_short('$e', 160)}');
          tester.takeException();
          return;
        }
        await _sweep(tester, scene.name, lang);
      });
    }
  }
}

// ---------------------------------------------------------------- matrix --

const _widths = [430.0, 412.0, 393.0, 360.0, 320.0];
const _scales = [1.0, 1.15, 1.3, 1.5, 2.0, 3.0];

/// Up to this font size, one line is one line (the user's rule).
const _strict = 1.3;
const _tablets = [Size(600, 960), Size(960, 600), Size(800, 1280)];
const _langs = ['en', 'bn', 'zh'];

/// A phone's height for its width: a 19.5:9 screen, as most are.
double _height(double width) => (width * 2.05).roundToDouble();

/// Widgets whose text is meant to stay on one line, nearest first.
const _oneLine = {
  'InputDecorator': 'field hint or label',
  'CountChip': 'chip',
  'AppPill': 'badge',
  'ResultBadge': 'badge',
  'AppButton': 'button',
  'FilledButton': 'button',
  'OutlinedButton': 'button',
  'TextButton': 'link button',
  'NavyAppBar': 'app bar title',
  'AppBar': 'app bar title',
  'NavigationBar': 'bottom tab',
  'SegmentedButton': 'segment',
  'IconActionTile': 'row title',
  'SectionLabel': 'section label',
  'LabelValueRow': 'label and value',
};

final _out = Directory('build/responsive');

// -------------------------------------------------------------- findings --

class _Finding {
  _Finding(this.detector, this.role, this.text, this.where);

  final String detector;
  final String role;
  final String text;

  /// The widgets around it, nearest first.
  final String where;
  final scenes = <String>{};
  final langs = <String>{};
  final configs = <String>{};
  String? shot;
  String? compare;

  /// The smallest share of the text's one line (or the row) that has room,
  /// at the smallest phone: 0.85 means it needs shrinking to 85%.
  double? fit;

  /// The widest phone it wraps on, in dp.
  double? from;

  /// The share with room, per font size (1.0, 1.15, 1.3).
  final fits = <double, double>{};

  /// The font size whose pictures it waits for.
  double? pending;

  /// How it is fixed: shrunk (80% or more is enough), or reworded.
  String get fits3 => [
    for (final s in [1.0, 1.15, 1.3])
      fits[s] == null ? '—' : '${(fits[s]! * 100).floor()}%',
  ].join(' / ');

  String get fix => switch (fit) {
    null => '',
    final f when f >= 0.8 => 'shrink to ${(f * 100).floor()}%',
    final f => 'shorten (needs ${(f * 100).floor()}%)',
  };
}

final _findings = <String, _Finding>{};
final _unreached = <String>[];
var _configsRun = 0;

_Finding _record({
  required String detector,
  required String role,
  required String text,
  required String where,
  required String scene,
  required String lang,
  required String config,
}) {
  final key = '$detector|$role|$text|$where';
  final f = _findings.putIfAbsent(
    key,
    () => _Finding(detector, role, text, where),
  );
  f.scenes.add(scene);
  f.langs.add(lang);
  f.configs.add(config);
  return f;
}

// ----------------------------------------------------------------- sweep --

Future<void> _sweep(WidgetTester tester, String scene, String lang) async {
  final view = tester.view;
  final ratio = view.devicePixelRatio;

  /// Per font size, per text: its lines and fit at each phone width.
  final seen = <double, Map<String, Map<double, ({int lines, double fit})>>>{};
  final roles = <String, String>{};

  Future<void> show(Size size, double scale) async {
    view.physicalSize = size * ratio;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    await tester.pump();
    await tester.pump();
  }

  Future<void> check(Size size, double scale, {required bool phone}) async {
    final config = '${size.width.toInt()}×${size.height.toInt()} @${scale}x';
    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      await show(size, scale);
    } finally {
      FlutterError.onError = previous;
    }
    tester.takeException();
    _configsRun++;
    final newShots = <_Finding>[];

    // 1. Overflow, or any layout error.
    for (final e in errors) {
      final f = _record(
        detector: 'overflow',
        role: 'layout',
        text: _short(e.exceptionAsString(), 90),
        where: _creator(e),
        scene: scene,
        lang: lang,
        config: config,
      );
      if (f.shot == null) newShots.add(f);
    }

    for (final p in _visibleParagraphs(tester)) {
      final text = p.text.toPlainText().trim();
      if (text.isEmpty) continue;
      final (role, where) = _roleOf(p);
      // 2. Cut: ends in "…" or stops at its line limit.
      if (p.didExceedMaxLines) {
        final f = _record(
          detector: 'cut',
          role: role ?? 'text',
          text: _short(text, 80),
          where: where,
          scene: scene,
          lang: lang,
          config: config,
        );
        if (f.shot == null) newShots.add(f);
      }
      if (!phone || scale > _strict) continue;
      final id = '$text|$where';
      roles[id] = role ?? 'text';
      ((seen[scale] ??= {})[id] ??= {})[size.width] = (
        lines: _lines(p),
        fit: _fit(p),
      );
    }

    // 6. A group that wraps (chips, counters): its rows, counted like a
    // text's lines, to compare with the large phone.
    if (phone && scale <= _strict) {
      for (final r in tester.allRenderObjects.whereType<RenderWrap>()) {
        if (!r.attached || !r.hasSize) continue;
        final creator = r.debugCreator;
        if (creator is! DebugCreator || !_shown(creator.element)) continue;
        final tops = <double>{};
        r.visitChildren((c) {
          final data = c.parentData;
          if (data is WrapParentData) tops.add(data.offset.dy);
        });
        if (tops.isEmpty) continue;
        final texts = find
            .descendant(
              of: find.byWidget(creator.element.widget),
              matching: find.byType(RichText),
            )
            .evaluate()
            .map((e) => (e.widget as RichText).text.toPlainText())
            .join(' · ');
        final id = '${_short(texts, 70)}|${_path(creator.element)} (Wrap)';
        roles[id] = 'group of chips';
        ((seen[scale] ??= {})[id] ??= {})[size.width] = (
          lines: tops.length,
          fit: 1,
        );
      }
    }

    // 5. Cut sideways: a row that scrolls past the screen's edge.
    if (phone && scale <= _strict) {
      for (final s in _visibleScrollables(tester)) {
        final position = s.position;
        if (position.axis != Axis.horizontal) continue;
        if (!position.hasContentDimensions) continue;
        if (position.maxScrollExtent <= 0.5) continue;
        // A text field scrolls its own long text: not a row of things.
        if (s.context.findAncestorWidgetOfExactType<EditableText>() != null) {
          continue;
        }
        final texts = find
            .descendant(
              of: find.byWidget(s.widget),
              matching: find.byType(RichText),
            )
            .evaluate()
            .map((e) => (e.widget as RichText).text.toPlainText())
            .join(' · ');
        final shown =
            position.viewportDimension /
            (position.viewportDimension + position.maxScrollExtent);
        final f = _record(
          detector: 'cut sideways',
          role: 'scrolling row',
          text: _short(texts, 80),
          where: _path(s.context as Element),
          scene: scene,
          lang: lang,
          config: config,
        );
        f.fit = math.min(f.fit ?? 1, shown);
        if (f.shot == null) newShots.add(f);
      }
    }

    for (final f in newShots) {
      f.shot = await _picture(tester, 'findings', '${scene}_${lang}_$config');
    }
  }

  try {
    for (final scale in _scales) {
      for (final width in _widths) {
        await check(Size(width, _height(width)), scale, phone: true);
      }
    }
    for (final size in _tablets) {
      await check(size, 1, phone: false);
    }

    // 4. The large phone's one line, kept on every phone: one line at
    // 430 dp, more at a narrower width, at the same font size.
    final pictured = <double>{};
    for (final MapEntry(key: scale, value: texts) in seen.entries) {
      for (final MapEntry(key: id, value: at) in texts.entries) {
        if (at[430]?.lines != 1) continue;
        final wrapped = [
          for (final w in _widths.skip(1))
            if ((at[w]?.lines ?? 1) > 1) w,
        ];
        if (wrapped.isEmpty) continue;
        final narrowest = wrapped.last;
        final i = id.lastIndexOf('|');
        final f = _record(
          detector: 'wraps on narrow',
          role: roles[id]!,
          text: id.substring(0, i),
          where: id.substring(i + 1),
          scene: scene,
          lang: lang,
          config: '${wrapped.first.toInt()} dp @${scale}x',
        );
        final fit = at[_widths.last]?.fit ?? at[narrowest]!.fit;
        f
          ..fit = math.min(f.fit ?? 1, fit)
          ..fits[scale] = math.min(f.fits[scale] ?? 1, fit)
          ..from = math.max(f.from ?? 0, wrapped.first);
        if (f.shot == null) {
          f.pending = scale;
          pictured.add(scale);
        }
      }
    }
    // A pair of pictures for each font size that has one: the large phone
    // and the smallest, side by side in the report.
    for (final scale in pictured) {
      await show(Size(_widths.first, _height(_widths.first)), scale);
      final large = await _picture(
        tester,
        'pairs',
        '${scene}_${lang}_430@$scale',
      );
      await show(Size(_widths.last, _height(_widths.last)), scale);
      final small = await _picture(
        tester,
        'pairs',
        '${scene}_${lang}_320@$scale',
      );
      for (final f in _findings.values) {
        if (f.pending == scale && f.shot == null) {
          f
            ..shot = small
            ..compare = large
            ..pending = null;
        }
      }
    }
  } finally {
    await show(const Size(390, 844), 1);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    view.reset();
    await tester.pump();
    // Scanner Mode is left, so its timers end with the page.
    if (scene.startsWith('scanner')) {
      for (var i = 0; i < 3; i++) {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
    }
  }
}

/// How much of its one line [p] has room for: its width over the width it
/// would need on one line (1 or more: it fits).
double _fit(RenderParagraph p) {
  final room = p.constraints.maxWidth;
  final needed = p.getMaxIntrinsicWidth(double.infinity);
  if (needed <= 0 || room.isInfinite) return 1;
  return room / needed;
}

/// How many lines [p] takes: its height over one line's.
int _lines(RenderParagraph p) {
  final one = TextPainter(
    text: p.text,
    textDirection: p.textDirection,
    textScaler: p.textScaler,
    maxLines: 1,
  )..layout();
  final n = (p.size.height / one.height).round();
  one.dispose();
  return n < 1 ? 1 : n;
}

/// The texts painted on the page on top: not in a tab or a route that is
/// hidden.
Iterable<RenderParagraph> _visibleParagraphs(WidgetTester tester) sync* {
  for (final r in tester.allRenderObjects) {
    if (r is! RenderParagraph || !r.attached || !r.hasSize) continue;
    if (r.size.isEmpty) continue;
    final creator = r.debugCreator;
    if (creator is! DebugCreator) continue;
    if (!_shown(creator.element)) continue;
    yield r;
  }
}

Iterable<ScrollableState> _visibleScrollables(WidgetTester tester) sync* {
  for (final e in find.byType(Scrollable).evaluate()) {
    if (e is! StatefulElement) continue;
    final state = e.state;
    if (state is ScrollableState && _shown(e)) yield state;
  }
}

/// Not under a hidden tab (`Offstage`), not on a route below the top one
/// (a sheet or a dialog counts as the top).
bool _shown(Element element) {
  var shown = true;
  element.visitAncestorElements((a) {
    final w = a.widget;
    if (w is Offstage && w.offstage) shown = false;
    if (w is Visibility && !w.visible) shown = false;
    return shown;
  });
  if (!shown) return false;
  final route = ModalRoute.of(element);
  return route == null || route.isCurrent;
}

/// The one-line role of [p], if one of [_oneLine] holds it, and the widgets
/// around it.
(String?, String) _roleOf(RenderParagraph p) {
  final element = (p.debugCreator! as DebugCreator).element;
  String? role;
  element.visitAncestorElements((a) {
    role = _oneLine[a.widget.runtimeType.toString()];
    return role == null;
  });
  return (role, _path(element));
}

/// The nearest named widgets above [element], for a reader to find it.
String _path(Element element) {
  final names = <String>[];
  element.visitAncestorElements((a) {
    final name = a.widget.runtimeType.toString();
    final key = a.widget.key;
    if (key is ValueKey<String>) names.add("$name('${key.value}')");
    if (_named.contains(name) || name.startsWith('App')) names.add(name);
    return names.length < 4;
  });
  return names.join(' ← ');
}

const _named = {
  'CountChip',
  'AppPill',
  'ResultBadge',
  'AppButton',
  'NavyAppBar',
  'NavigationBar',
  'SegmentedButton',
  'IconActionTile',
  'SectionLabel',
  'LabelValueRow',
  'TextButton',
  'ListTile',
  'TextField',
  'AlertDialog',
  'CheckTile',
  'ScanResultRow',
  'InfoPanel',
  'Row',
  'Column',
};

/// Where a layout error happened: its creator chain, shortened.
String _creator(FlutterErrorDetails e) {
  for (final node in e.informationCollector?.call() ?? <DiagnosticsNode>[]) {
    final line = node.toString();
    final i = line.indexOf('debugCreator:');
    if (i >= 0) {
      return line
          .substring(i + 'debugCreator:'.length)
          .split('←')
          .take(7)
          .map((s) => s.trim())
          .join(' ← ');
    }
  }
  return _short(e.library ?? '', 40);
}

String _short(String s, int n) {
  final one = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  return one.length <= n ? one : '${one.substring(0, n)}…';
}

/// What is on screen now, at 2 px per dp, saved under `build/responsive`.
Future<String> _picture(
  WidgetTester tester,
  String folder,
  String name,
) async {
  final file = File(
    '${_out.path}/$folder/${name.replaceAll(RegExp(r'[^\w.@×-]'), '_')}.png',
  );
  var boundary = find.byType(MaterialApp).evaluate().first.renderObject!;
  while (!boundary.isRepaintBoundary) {
    boundary = boundary.parent!;
  }
  final layer = boundary.debugLayer! as OffsetLayer;
  final bounds = boundary.paintBounds;
  await tester.runAsync(() async {
    // The bounds are the view's pixels: 2 px per dp whatever its ratio.
    final image = await layer.toImage(
      bounds,
      pixelRatio: 2 / tester.view.devicePixelRatio,
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    file
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  return file.path;
}

void _writeReport() {
  _out.createSync(recursive: true);
  final all = _findings.values.toList()
    ..sort(
      (a, b) => '${a.detector}${a.role}${a.text}'.compareTo(
        '${b.detector}${b.role}${b.text}',
      ),
    );
  File('${_out.path}/findings.json').writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert([
      for (final f in all)
        {
          'detector': f.detector,
          'role': f.role,
          'text': f.text,
          'where': f.where,
          'scenes': f.scenes.toList(),
          'langs': f.langs.toList(),
          'configs': f.configs.toList(),
          'from': f.from,
          'fit': f.fit,
          'fix': f.fix,
          'fits': {for (final e in f.fits.entries) '${e.key}': e.value},
          'shot': f.shot,
          'compare': f.compare,
        },
    ]),
  );
  final md = StringBuffer()
    ..writeln('# Responsive sweep')
    ..writeln()
    ..writeln(
      '${_scenes.length} scenes × ${_langs.length} languages; '
      '$_configsRun configurations; ${all.length} findings.',
    )
    ..writeln();
  if (_unreached.isNotEmpty) {
    md
      ..writeln('## Scenes not reached')
      ..writeln();
    for (final u in _unreached) {
      md.writeln('- $u');
    }
    md.writeln();
  }
  for (final detector in [
    'overflow',
    'cut',
    'wraps on narrow',
    'cut sideways',
  ]) {
    final some = all.where((f) => f.detector == detector).toList();
    md
      ..writeln('## $detector (${some.length})')
      ..writeln()
      ..writeln(
        '| Role | Text | Where | Scenes | Langs | From | Fix | Fit 1.0 / 1.15 '
        '/ 1.3 | Configs | Shot | Large |',
      )
      ..writeln('|---|---|---|---|---|---|---|---|---|---|---|');
    for (final f in some) {
      final configs = f.configs.take(4).join(', ');
      md.writeln(
        '| ${f.role} | ${f.text.replaceAll('|', '/')} | '
        '${f.where.replaceAll('|', '/')} | ${f.scenes.join(', ')} | '
        '${f.langs.join(' ')} | ${f.from?.toInt() ?? ''} | ${f.fix} | '
        '${f.fits3} | '
        '$configs | ${f.shot ?? ''} | ${f.compare ?? ''} |',
      );
    }
    md.writeln();
  }
  File('${_out.path}/findings.md').writeAsStringSync(md.toString());
}

// ---------------------------------------------------------------- scenes --

typedef _Scene = ({String name, Future<void> Function(_Ctx c) open});

class _Ctx {
  _Ctx(this.tester, this.lang);

  final WidgetTester tester;
  final String lang;
  late FlowApp app;

  Future<FlowApp> start({
    Map<String, dynamic>? profile,
    bool loggedIn = true,
    Map<String, Answer> overrides = const {},
  }) async => app = await startApp(
    tester,
    profile: profile ?? Roles.supervisor,
    loggedIn: loggedIn,
    overrides: overrides,
    preferences: FakePreferencesService(language: lang == 'en' ? null : lang),
  );

  Future<void> push(String path) async {
    final context = tester.element(find.byType(Scaffold).last);
    unawaited(GoRouter.of(context).push(path));
    await tester.pumpAndSettle();
  }

  Future<void> tool(String key) async {
    final tile = find.byKey(Key(key));
    await tester.scrollUntilVisible(
      tile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await app.tap(tile);
  }

  Future<void> tab(IconData icon) => app.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.byIcon(icon),
    ),
  );

  Future<void> lookUp(String value) async {
    await app.enter(const Key('verify.input'), value);
    await app.tap(find.byKey(const Key('verify.submit')));
  }

  Future<void> wait([int ms = 600]) async {
    await tester.pump(Duration(milliseconds: ms));
    await tester.pumpAndSettle();
  }
}

Map<String, dynamic> _lookup(
  String example, [
  void Function(Map<String, dynamic> data)? change,
]) {
  final body = postmanExample(request: 'Look up one item', example: example);
  change?.call(body['data'] as Map<String, dynamic>);
  return body;
}

const _qr = 'https://www.ziskaverify.com/q/Q8F2KD91XA7M';

final List<_Scene> _scenes = [
  // Logged out.
  (name: 'login', open: (c) => c.start(loggedIn: false)),
  (
    name: 'login-failed',
    open: (c) async {
      await c.start(
        loggedIn: false,
        overrides: {
          'POST auth/login': always(apiError(401, 'invalid_credentials')),
        },
      );
      await logInToCode(c.app);
    },
  ),
  (
    name: 'language-sheet',
    open: (c) async {
      await c.start(loggedIn: false);
      await c.app.tap(find.byKey(const Key('auth.language')));
    },
  ),
  (
    name: 'verify-code',
    open: (c) async {
      await c.start(loggedIn: false);
      await logInToCode(c.app);
    },
  ),
  (
    name: 'forgot',
    open: (c) async {
      await c.start(loggedIn: false);
      await c.push(RoutePaths.forgotPassword);
    },
  ),
  (
    name: 'reset',
    open: (c) async {
      await c.start(loggedIn: false);
      await c.push(RoutePaths.forgotPassword);
      await c.app.enter(const Key('forgot.email'), 'official@example.com');
      await c.app.tap(find.byKey(const Key('forgot.submit')));
    },
  ),
  (
    name: 'sign-up',
    open: (c) async {
      await c.start(loggedIn: false);
      await c.push(RoutePaths.requestAccess);
    },
  ),
  (
    name: 'sign-up-code',
    open: (c) async {
      await c.start(loggedIn: false);
      await c.push(RoutePaths.requestAccess);
      await c.app.enter(const Key('access.name'), 'Rahim Store');
      await c.app.enter(const Key('access.password'), 'chosen-pass-1');
      await c.app.enter(const Key('access.email'), 'person@example.com');
      await c.app.tap(find.byKey(const Key('access.sendCode')));
    },
  ),
  // The Check tab.
  (name: 'check', open: (c) => c.start()),
  (
    name: 'check-tools',
    open: (c) async {
      await c.start();
      await c.tester.drag(
        find.byType(Scrollable).first,
        const Offset(0, -3000),
      );
      await c.tester.pumpAndSettle();
    },
  ),
  (
    name: 'check-refused',
    open: (c) async {
      await c.start();
      await c.lookUp('12ab');
    },
  ),
  (name: 'check-trainee', open: (c) => c.start(profile: Roles.trainee)),
  (
    name: 'check-offline',
    open: (c) async {
      await c.start();
      c.app.connectivity.set(online: false);
      await c.wait(1200);
    },
  ),
  // Results.
  (
    name: 'result-genuine',
    open: (c) async {
      await c.start();
      await c.lookUp('1000001');
    },
  ),
  (
    name: 'result-genuine-checked',
    open: (c) async {
      await c.start(
        overrides: {
          'POST lookups': always(
            ok(
              _lookup('200 valid: genuine', (d) {
                d['consumer'] = {'checked': true};
              })['data'],
            ),
          ),
        },
      );
      await c.lookUp('1000001');
    },
  ),
  (
    name: 'result-invalid',
    open: (c) async {
      await c.start(
        overrides: {
          'POST lookups': always(ok(_lookup('200 warning: expired')['data'])),
        },
      );
      await c.lookUp('1000001');
    },
  ),
  (
    name: 'result-not-found-serial',
    open: (c) async {
      await c.start(
        overrides: {
          'POST lookups': always(ok(_lookup('200 not_found')['data'])),
        },
      );
      await c.lookUp('1000999');
    },
  ),
  (
    name: 'result-not-found-qr',
    open: (c) async {
      await c.start(
        overrides: {
          'POST lookups': always(ok(_lookup('200 not_found')['data'])),
        },
      );
      c.app.scanner.scan(_qr);
      await c.wait();
    },
  ),
  (
    name: 'result-bottom',
    open: (c) async {
      await c.start();
      await c.lookUp('1000001');
      await c.tester.drag(find.byType(Scrollable).last, const Offset(0, -4000));
      await c.tester.pumpAndSettle();
    },
  ),
  // Scanner Mode.
  (
    name: 'scanner',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.bulk');
    },
  ),
  (
    name: 'scanner-live',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.bulk');
      c.app.scanner.scan(_qr);
      await c.wait();
    },
  ),
  (
    name: 'scanner-wrong-qr',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.bulk');
      c.app.scanner.scan('https://www.google.com');
      await c.wait();
    },
  ),
  (
    name: 'scanner-summary',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.bulk');
      c.app.scanner.scan(_qr);
      await c.wait();
      await c.app.tap(find.byKey(const Key('session.finish')));
    },
  ),
  // Serial Stack.
  (
    name: 'stack-form',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.serials');
      await c.app.enter(
        const Key('serials.input'),
        '1000001 1000002 1000003 1000002',
      );
    },
  ),
  (
    name: 'stack-results',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.serials');
      await c.app.enter(
        const Key('serials.input'),
        '1000001 1000002 1000003',
      );
      await c.app.tap(find.byKey(const Key('serials.submit')));
    },
  ),
  // Reports.
  (
    name: 'report',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.report');
    },
  ),
  (
    name: 'report-photo-sheet',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.report');
      await c.app.tap(find.byKey(const Key('report.addPhoto')));
    },
  ),
  (
    name: 'report-photos',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.report');
      for (var i = 0; i < 2; i++) {
        await c.app.tap(find.byKey(const Key('report.addPhoto')));
        await c.app.tap(find.byIcon(LucideIcons.image).last);
      }
    },
  ),
  (
    name: 'retail-picker',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.report');
      await c.app.tap(find.byKey(const Key('report.retailUser')));
    },
  ),
  (
    name: 'check-picker',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.report');
      await c.app.tap(find.byKey(const Key('report.check')));
    },
  ),
  (
    name: 'my-reports',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.myReports');
    },
  ),
  (
    name: 'my-reports-detail',
    open: (c) async {
      await c.start();
      await c.tool('verify.tool.myReports');
      final row = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('reports.row.'),
      );
      await c.app.tap(row.first);
    },
  ),
  // History.
  (
    name: 'history',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.clock);
    },
  ),
  (
    name: 'history-filters',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.clock);
      await c.app.tap(find.byKey(const Key('history.filters')));
    },
  ),
  (
    name: 'history-tracking',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.clock);
      await c.app.enter(const Key('history.search'), '1000001');
      await c.wait();
    },
  ),
  (
    name: 'history-refused',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.clock);
      await c.app.enter(const Key('history.search'), 'abc');
      await c.wait();
    },
  ),
  (
    name: 'sessions',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.clock);
      await c.app.tap(find.byKey(const Key('history.view.sessions')));
    },
  ),
  (
    name: 'session-checks',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.clock);
      await c.app.tap(find.byKey(const Key('history.view.sessions')));
      await c.app.tap(
        find
            .descendant(
              of: find.byKey(const Key('sessions.list')),
              matching: find.byType(InkWell),
            )
            .first,
      );
    },
  ),
  // Profile.
  (
    name: 'profile',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.user);
    },
  ),
  (
    name: 'profile-bottom',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.user);
      await c.tester.drag(find.byType(Scrollable).last, const Offset(0, -3000));
      await c.tester.pumpAndSettle();
    },
  ),
  (
    name: 'profile-logout-dialog',
    open: (c) async {
      await c.start();
      await c.tab(LucideIcons.user);
      final logout = find.byKey(const Key('profile.logout'));
      await c.tester.scrollUntilVisible(
        logout,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await c.app.tap(logout);
    },
  ),
  (
    name: 'change-password',
    open: (c) async {
      await c.start();
      await c.push(RoutePaths.changePassword);
    },
  ),
  (
    name: 'not-available',
    open: (c) async {
      await c.start();
      await c.push('/no-such-page');
    },
  ),
];
