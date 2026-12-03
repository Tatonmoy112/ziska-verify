@Tags(['sweep'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

import '../ui/ui_helpers.dart';
import 'sweep_support.dart';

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
    for (final scene in scenes) {
      testWidgets('sweep $lang ${scene.name}', skip: !asked, (tester) async {
        try {
          await scene.open(SceneCtx(tester, lang));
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

/// What the sweep lists apart, by the user's choices: not findings.
const _sentence = 'sentence';
const _allowedGroup = 'group, two rows';
const Set<String> _allowed = {_sentence, _allowedGroup};

/// The role of a group inside a `OneLineGroup`.
const _oneLineGroup = 'one-line group';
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

    for (final p in visibleParagraphs(tester)) {
      final text = p.text.toPlainText().trim();
      if (text.isEmpty) continue;
      final (role, where) = _roleOf(p);
      // 2. Cut: ends in "…" or stops at its line limit. My Reports' note
      // preview is cut on purpose.
      if (p.didExceedMaxLines && !isNotePreview(p)) {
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
        lines: linesOf(p),
        fit: fitOf(p),
      );
    }

    // 6. A group that wraps (chips, counters): its rows, counted like a
    // text's lines, to compare with the large phone.
    if (phone && scale <= _strict) {
      for (final r in tester.allRenderObjects.whereType<RenderWrap>()) {
        if (!r.attached || !r.hasSize) continue;
        final creator = r.debugCreator;
        if (creator is! DebugCreator || !isShown(creator.element)) continue;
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
        final id = '${_short(texts, 70)}|${pathOf(creator.element)} (Wrap)';
        // A `OneLineGroup` takes two rows only where one row would need
        // less than 80% (the user's choice, final.md §19 N19); a plain
        // `Wrap` has no such rule.
        roles[id] =
            creator.element.findAncestorWidgetOfExactType<OneLineGroup>() ==
                null
            ? 'group of chips'
            : _oneLineGroup;
        ((seen[scale] ??= {})[id] ??= {})[size.width] = (
          lines: tops.length,
          fit: 1,
        );
      }
    }

    // 5. Cut sideways: a row that scrolls past the screen's edge.
    if (phone && scale <= _strict) {
      for (final s in visibleScrollables(tester)) {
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
          where: pathOf(s.context as Element),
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
        final text = id.substring(0, i);
        final group = roles[id] == 'group of chips';
        final f = _record(
          // Listed apart, not findings: a full sentence may wrap on a small
          // phone (P-106), and a `OneLineGroup` takes two rows past 80%
          // (N19). A plain group's chips are never a sentence.
          detector: switch (roles[id]) {
            _oneLineGroup => _allowedGroup,
            _ when !group && isSentence(text) => _sentence,
            _ => 'wraps on narrow',
          },
          role: roles[id]!,
          text: text,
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
    await closeScene(tester, scene);
  }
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
  return (role, pathOf(element));
}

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
  final all =
      _findings.values.where((f) => !_allowed.contains(f.detector)).toList()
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
      '${scenes.length} scenes × ${_langs.length} languages; '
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
    _writeSection(md, '## $detector (${some.length})', some);
  }
  // Allowed by the user's choices, so not counted (final.md §19 N19).
  for (final (detector, why) in [
    (_sentence, 'a full sentence wraps on a small phone'),
    (_allowedGroup, 'one row would need less than 80%: two rows'),
  ]) {
    final some = _findings.values.where((f) => f.detector == detector).toList()
      ..sort((a, b) => a.text.compareTo(b.text));
    _writeSection(md, '## $detector (${some.length}; allowed: $why)', some);
  }
  File('${_out.path}/findings.md').writeAsStringSync(md.toString());
}

void _writeSection(StringBuffer md, String heading, List<_Finding> some) {
  md
    ..writeln(heading)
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
