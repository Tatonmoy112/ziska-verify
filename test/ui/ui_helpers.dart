import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/theme/app_theme.dart';

/// The phone frame of every UI test and golden (docs/test-cases/15-ui.md).
const phone = Size(390, 844);

bool _fontsLoaded = false;

/// Loads real fonts, so goldens show letters and icons instead of the test
/// font's square boxes: Roboto (the Material default, copied from the
/// Flutter SDK into `test/fonts/`, Apache 2.0), Noto Sans Bengali (from the
/// Noto project into `test/fonts/`, OFL 1.1), and every font of the asset
/// manifest (Lucide and Material icons). Called in `setUpAll` of golden
/// files only: each test file runs on its own, so other tests keep the
/// test font their layout checks were written for.
Future<void> loadUiFonts() async {
  if (_fontsLoaded) return;
  final roboto = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium', 'Bold']) {
    final bytes = File('test/fonts/Roboto-$weight.ttf').readAsBytesSync();
    roboto.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await roboto.load();

  // Bangla letters (the theme's fallback font; Noto Sans Bengali, OFL 1.1).
  final bangla = FontLoader('Noto Sans Bengali');
  for (final weight in ['Regular', 'Bold']) {
    final bytes = File(
      'test/fonts/NotoSansBengali-$weight.ttf',
    ).readAsBytesSync();
    bangla.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await bangla.load();

  // Chinese letters (the theme's second fallback; Noto Sans SC, OFL 1.1),
  // cut to the characters of app_zh.arb and of Chinese dates. A new
  // Chinese text with a new character needs the files cut again (see
  // test/fonts/LICENSE-NotoSansSC.txt for the source).
  final chinese = FontLoader('Noto Sans SC');
  for (final weight in ['Regular', 'Bold']) {
    final bytes = File('test/fonts/NotoSansSC-$weight.otf').readAsBytesSync();
    chinese.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await chinese.load();

  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json'))
          as List<dynamic>;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
  _fontsLoaded = true;
}

/// Shows [child] as the app would: the app theme, the localizations, on a
/// [size] phone with [textScale]. [child] is placed in a [Scaffold] body
/// unless [scaffold] is false (for a widget that is a whole screen).
Future<void> pumpUi(
  WidgetTester tester,
  Widget child, {
  Size size = phone,
  double textScale = 1,
  bool scaffold = true,
  Locale locale = const Locale('en'),
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: scaffold ? Scaffold(body: child) : child,
    ),
  );
  // A spinner or a skeleton never settles: one frame is drawn instead.
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// The golden file of [name], in `test/ui/goldens/`.
String golden(String name) => 'goldens/$name.png';

/// A golden of what is on screen now.
Future<void> expectGolden(WidgetTester tester, String name) =>
    expectLater(find.byType(MaterialApp), matchesGoldenFile(golden(name)));

/// Takes the golden [name] of what is on screen now, in the golden run only.
typedef Shot = Future<void> Function(String name);

/// One UI case, registered twice: its assertions alone (run everywhere, CI
/// too), and the same assertions with its goldens (tag `golden`, run on the
/// development PC; docs/test-cases/15-ui.md). The file calls
/// `setUpAll(loadUiFonts)`, so sizes are measured with the real fonts in
/// both.
void uiTest(
  String description,
  Future<void> Function(WidgetTester tester, Shot shot) body,
) {
  testWidgets(
    description,
    // With FULL_SHOTS_DIR set, a page's shot is also saved full length
    // (tool/screenshots/README.md); otherwise this run takes none.
    (tester) => atFixedTime(
      () => body(tester, (name) => fullShot(tester, name)),
    ),
  );
  testWidgets(
    '$description (golden)',
    tags: ['golden'],
    (tester) =>
        atFixedTime(() => body(tester, (name) => expectGolden(tester, name))),
  );
}

/// The time every UI test starts at: 15 Nov 2026, 12:23 in Dhaka.
final uiTestStart = DateTime.utc(2026, 11, 15, 6, 23);

/// Runs [body] on a clock that starts at [uiTestStart] and moves with the
/// test clock, so a shown time (a check time, "today") is the same on
/// every run and a golden never depends on the day it is made.
Future<T> atFixedTime<T>(Future<T> Function() body) {
  final testClock = clock;
  final start = testClock.now();
  return withClock(
    Clock(() => uiTestStart.add(testClock.now().difference(start))),
    body,
  );
}

/// For a file whose goldens show screens started with the flow harness:
/// hides the flavour ribbon (mock, staging), which would cover the top
/// corner. Called in `main` before the tests.
void hideFlavourRibbon() {
  setUpAll(() => WidgetsApp.debugAllowBannerOverride = false);
  tearDownAll(() => WidgetsApp.debugAllowBannerOverride = true);
}

/// The flow harness draws at 3 × (1170 × 2532); goldens are 390 × 844 at 1 ×,
/// like the other UI goldens. The layout stays 390 × 844.
Future<void> atOneX(WidgetTester tester) async {
  tester.view.physicalSize = phone;
  tester.view.devicePixelRatio = 1;
  await tester.pumpAndSettle();
}

/// The style a [Text] is drawn with, after the inherited styles are merged.
TextStyle drawnStyle(WidgetTester tester, Finder text) {
  final paragraph = find.descendant(
    of: text,
    matching: find.byType(RichText),
    matchRoot: true,
  );
  final span = tester.widget<RichText>(paragraph.first).text as TextSpan;
  return span.style!;
}

/// Where full-length page shots go: the `FULL_SHOTS_DIR` environment
/// variable, or none (the normal runs).
final String? fullShotsDir = Platform.environment['FULL_SHOTS_DIR'];

/// The folder of a page shot by its name; `null` for a shot that is not a
/// whole page in English at the normal size (a component, a translation,
/// a large font, a small phone).
String? fullShotFolder(String name) {
  const variants = [
    'bn_',
    'zh_',
    'font2x_',
    'narrow_',
    'big_',
    'long_',
    'missing_',
  ];
  if (variants.any(name.startsWith) || name.endsWith('_2x')) return null;
  final page =
      name.startsWith('screen_') ||
      name.startsWith('scanner_') ||
      name.startsWith('serial_stack_') ||
      name.startsWith('page_');
  if (!page) return null;
  final n = name.replaceFirst(RegExp('^(screen|page)_'), '');
  bool any(List<String> starts) => starts.any(n.startsWith);
  if (any(['not_available', 'offline', 'change_forced', 'change_refused'])) {
    return '07-system';
  }
  if (any([
    'login',
    'request_access',
    'access',
    'forgot',
    'reset',
    'code',
    'splash',
    'auth_',
  ])) {
    return '01-login-and-sign-up';
  }
  if (any(['check', 'verify', 'verifying', 'result'])) {
    return '02-check-and-results';
  }
  if (any(['scanner', 'serial_stack', 'stack'])) {
    return '03-scanner-and-serial-stack';
  }
  if (any(['history', 'sessions', 'session'])) {
    return '04-history-and-sessions';
  }
  if (any(['report', 'my_reports', 'picker'])) return '05-reports';
  if (any(['profile', 'change', 'language'])) return '06-profile';
  return '08-other';
}

/// Saves the page on screen, full length, to [fullShotsDir]: the view grows
/// until no vertical list has anything left to scroll, and the picture is
/// drawn from the app's layer at 3 x (1170 px wide) without changing the
/// view's pixel ratio. An open sheet, dialog or menu is taken as it is, the
/// view untouched (resizing would close a menu). The view is put back
/// afterwards, so the test goes on unchanged.
Future<void> fullShot(WidgetTester tester, String name) async {
  final dir = fullShotsDir;
  final folder = fullShotFolder(name);
  if (dir == null || folder == null) return;
  final view = tester.view;
  final physical = view.physicalSize;
  final ratio = view.devicePixelRatio;
  final width = physical.width / ratio;
  var height = physical.height / ratio;
  final overlay = [
    BottomSheet,
    Dialog,
    AlertDialog,
    MenuItemButton,
  ].any((type) => find.byType(type).evaluate().isNotEmpty);

  /// What is left to scroll on the page, at the current view size.
  double leftToScroll() {
    var extra = 0.0;
    // Only lists that can be touched: one hidden under a loader that
    // covers the page does not set the picture's length either.
    for (final element in find.byType(Scrollable).hitTestable().evaluate()) {
      final state = (element as StatefulElement).state;
      if (state is! ScrollableState) continue;
      // Only the screen on top: a page under a loader or a pushed route
      // does not set the picture's length.
      if (ModalRoute.of(element)?.isCurrent == false) continue;
      final position = state.position;
      if (position.axis != Axis.vertical || !position.hasContentDimensions) {
        continue;
      }
      extra = math.max(extra, position.maxScrollExtent);
    }
    return extra;
  }

  Future<void> resize(double logical) async {
    view.physicalSize = Size(width * ratio, logical * ratio);
    await _frames(tester);
  }

  if (!overlay) {
    // Grow until nothing scrolls (a lazy list's length is an estimate
    // that settles as it grows)...
    final base = height;
    for (var round = 0; round < 8; round++) {
      final extra = leftToScroll();
      if (extra < 1 || height >= 12000) break;
      height = math.min(height + extra, 12000);
      await resize(height);
    }
    // ...then cut back to the shortest height at which nothing scrolls,
    // so the picture ends where the page does.
    if (height > base) {
      var low = base;
      var high = height;
      while (high - low > 4) {
        final middle = (low + high) / 2;
        await resize(middle);
        if (leftToScroll() < 1) {
          high = middle;
        } else {
          low = middle;
        }
      }
      height = high.ceilToDouble();
      await resize(height);
    }
  }
  var boundary = find.byType(MaterialApp).evaluate().first.renderObject!;
  while (!boundary.isRepaintBoundary) {
    boundary = boundary.parent!;
  }
  final layer = boundary.debugLayer! as OffsetLayer;
  final bounds = boundary.paintBounds;
  await tester.runAsync(() async {
    final image = await layer.toImage(bounds, pixelRatio: 3);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    File('$dir/$folder/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  if (view.physicalSize != physical) {
    view.physicalSize = physical;
    await _frames(tester);
  }
}

/// Frames for a new view size to take effect, with no time passing: the
/// page stays in the very state the test left it in (a loader stays a
/// loader). Not `pumpAndSettle`: a page with a spinner never settles.
Future<void> _frames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}
