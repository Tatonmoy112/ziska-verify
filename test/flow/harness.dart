import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:ziska_verify/app/app.dart';
import 'package:ziska_verify/app/bootstrap.dart';
import 'package:ziska_verify/app/config/app_config.dart';
import 'package:ziska_verify/app/di/platform_services.dart';
import 'package:ziska_verify/app/di/register.dart';
import 'package:ziska_verify/core/services/connectivity/connectivity_service.dart';
import 'package:ziska_verify/core/services/device/app_info_service.dart';
import 'package:ziska_verify/core/services/launcher/launcher_service.dart';
import 'package:ziska_verify/core/services/media/photo_service.dart';
import 'package:ziska_verify/core/services/permission/permission_service.dart';
import 'package:ziska_verify/core/services/scanner/scanner_service.dart';
import 'package:ziska_verify/core/services/screenshot/screenshot_service.dart';
import 'package:ziska_verify/core/services/storage/secure_storage_service.dart';
import 'package:ziska_verify/core/utils/reference_display.dart';
import 'package:ziska_verify/shared/design_system/components/chips/count_chip.dart';

import '../fakes/fake_logger_service.dart';
import '../fakes/fake_picture_image_service.dart';
import '../fakes/fake_preferences_service.dart';
import '../fakes/fake_screen_privacy_service.dart';
import '../fakes/fake_secure_storage_service.dart';
import '../fakes/postman_examples.dart';
import '../fakes/roles.dart';
import '../fakes/scripted_adapter.dart';

/// Answers one request; may throw a [DioException] to simulate no network,
/// or wait to simulate a slow server.
typedef Answer = FutureOr<ScriptedAnswer> Function(RequestOptions request);

/// A backend that answers every route with its Postman example
/// (`docs/protectb-api/`), like the Postman mock, unless a test overrides
/// the route.
class FakeBackend {
  FakeBackend({required this.profile});

  Map<String, dynamic> profile;

  /// Overrides by `"METHOD path"`, for example `"POST lookups"`.
  final Map<String, Answer> overrides = {};

  final List<RequestOptions> requests = [];

  List<RequestOptions> sent(String method, String path) => [
    for (final r in requests)
      if (r.method == method && r.path == path) r,
  ];

  static ScriptedAnswer example(
    int status,
    String request,
    String name, {
    Map<String, List<String>> headers = const {},
  }) => ScriptedAnswer(
    status,
    postmanExample(request: request, example: name),
    headers: headers,
  );

  ScriptedAnswer _scan(RequestOptions request) {
    final body = postmanExample(
      request: '1. A scan in the session',
      example: '200 first scan of an item: warning',
    );
    ((body['data'] as Map)['session'] as Map)['id'] =
        (request.data as Map)['session_id'];
    return ScriptedAnswer(200, body);
  }

  Future<ScriptedAnswer> answer(RequestOptions r) async {
    requests.add(r);
    final key = '${r.method} ${r.path}';
    final override = overrides[key];
    if (override != null) return override(r);
    return switch (key) {
      'POST auth/login' => example(
        200,
        '1. Log in',
        '200 New phone: a code was emailed',
      ),
      'POST auth/verify-phone' => example(
        200,
        '2. Verify the phone with the emailed code',
        '200 Logged in, the phone is now trusted',
      ),
      'POST auth/resend-code' => example(
        200,
        '3. Send the code again',
        '200 A new code was emailed',
      ),
      'POST auth/refresh' => example(
        200,
        'Renew the passes',
        '200 Renewed: two new passes',
      ),
      'POST auth/logout' => example(
        200,
        'Log out (this phone)',
        '200 Logged out',
      ),
      'POST auth/password/forgot' => example(
        200,
        '1. Email a reset code',
        '200 Always the same answer',
      ),
      'POST auth/password/reset' => example(
        200,
        '2. Set a new password with the code',
        '200 Changed: log in again',
      ),
      'GET me' => ScriptedAnswer(200, okBody(profile)),
      'POST me/password' => example(
        200,
        'Change the password',
        '200 Changed: a new access pass',
      ),
      'GET formats' => example(200, 'Input formats', '200 The formats'),
      'POST lookups' =>
        r.data is Map && (r.data as Map).containsKey('session_id')
            ? _scan(r)
            : example(
                200,
                'Look up one item',
                '200 valid: genuine',
              ),
      'GET roles/requestable' => example(
        200,
        '1. The roles that can be requested',
        '200 The roles',
      ),
      'POST auth/access/code' => example(
        200,
        '2. Email a code',
        '200 Always the same answer',
      ),
      'POST auth/access' => example(
        200,
        '3. Send the request',
        '200 Sent: waiting for the office',
      ),
      'GET lookups/sessions' => example(200, '3. My sessions', '200 Sessions'),
      'GET checks' =>
        r.queryParameters['cursor'] == null
            ? example(200, 'History of checks', '200 First page')
            : example(200, 'History of checks', '200 A later page'),
      'POST incidents' => example(201, 'File a report', '201 Filed'),
      'GET incidents' => example(200, 'My own reports', '200 The reports'),
      'GET retail-users' => example(
        200,
        'Pick a retail user',
        '200 The retail users',
      ),
      _ when key.startsWith('POST incidents/') => example(
        201,
        'Add a photo to the report',
        '201 Uploaded as photo 1',
      ),
      _ when key.startsWith('POST lookups/sessions/') => ok(null),
      _ when key.startsWith('GET lookups/sessions/') => example(
        200,
        '4. One session',
        '200 Session',
      ),
      _ => throw StateError('No fake answer for $key'),
    };
  }
}

/// No connection: the request never reaches a server.
Answer offline() =>
    (r) => throw DioException(
      requestOptions: r,
      type: DioExceptionType.connectionError,
    );

/// No answer in time.
Answer timedOut() =>
    (r) => throw DioException(
      requestOptions: r,
      type: DioExceptionType.receiveTimeout,
    );

/// An error envelope (app API guide §1), with `Retry-After` when given.
ScriptedAnswer apiError(
  int status,
  String code, {
  int? retryAfter,
  String requestId = 'req-1',
  String? message,
}) => ScriptedAnswer(
  status,
  {
    ...errorBody(code, requestId: requestId),
    if (message != null)
      'error': {'code': code, 'message': message, 'request_id': requestId},
  },
  headers: {
    if (retryAfter != null) 'retry-after': ['$retryAfter'],
  },
);

/// A success envelope around [data].
ScriptedAnswer ok(Object? data, {int status = 200}) =>
    ScriptedAnswer(status, okBody(data));

/// Answers like [answer], after [delay]: a slow server.
Answer slow(Answer answer, [Duration delay = const Duration(seconds: 2)]) =>
    (r) async {
      await Future<void>.delayed(delay);
      return answer(r);
    };

/// The same answer every time.
Answer always(ScriptedAnswer a) =>
    (_) => a;

/// The phone's gallery: keeps each picture saved, answers as told.
class FakeScreenshots implements ScreenshotService {
  final saved = <({Uint8List png, String name})>[];

  /// What the next saves answer; `saved` by default.
  ScreenshotSave answer = ScreenshotSave.saved;

  @override
  Future<ScreenshotSave> save(Uint8List png, {required String name}) async {
    if (answer == ScreenshotSave.saved) saved.add((png: png, name: name));
    return answer;
  }
}

class FakeLauncher implements LauncherService {
  final emails = <({String to, String subject, String body})>[];
  final calls = <String>[];
  final whatsApps = <String>[];

  /// False: the phone has no mail app / no phone app / no WhatsApp.
  bool hasMailApp = true;
  bool hasDialler = true;
  bool hasWhatsApp = true;

  @override
  Future<bool> email({
    required String to,
    String subject = '',
    String body = '',
  }) async {
    emails.add((to: to, subject: subject, body: body));
    return hasMailApp;
  }

  @override
  Future<bool> call(String phone) async {
    calls.add(phone);
    return hasDialler;
  }

  @override
  Future<bool> whatsApp(String number) async {
    whatsApps.add(number);
    return hasWhatsApp;
  }
}

/// A camera stand-in: tests "show" a QR code with [scan].
class FakeScanner implements ScannerService {
  /// The newest camera made.
  FakeScannerSession? session;
  final sessions = <FakeScannerSession>[];

  /// The camera fails with this problem (access denied, say) when set;
  /// a camera already made shows it the next time it is drawn.
  ScannerProblem? get problem => _problem;
  set problem(ScannerProblem? value) {
    _problem = value;
    for (final s in sessions) {
      s.problem = value;
    }
  }

  ScannerProblem? _problem;

  /// The session holding the phone's one camera. As in the plugin
  /// (mobile_scanner: one native camera per app), a start while another
  /// session holds it is refused ("The camera could not start."), and only
  /// the holder's stop or dispose lets it go (emulator run, finding F-2).
  FakeScannerSession? holder;

  /// Shows [raw] to the camera that is running (the newest one, as only
  /// one camera runs at a time); a stopped camera reads nothing.
  void scan(String raw) {
    for (final s in sessions.reversed) {
      if (s.running && s.onCode != null) return s.onCode!(raw);
    }
  }

  @override
  ScannerSession createSession() {
    final made = FakeScannerSession(this, problem: problem);
    sessions.add(made);
    return session = made;
  }

  bool _claim(FakeScannerSession s) {
    if (holder != null && !identical(holder, s)) return false;
    holder = s;
    return true;
  }

  void _release(FakeScannerSession s) {
    if (identical(holder, s)) holder = null;
  }
}

class FakeScannerSession implements ScannerSession {
  /// The plugin's camera starts by itself when its preview is shown; here
  /// as soon as it is made, if the camera is free.
  FakeScannerSession(this._device, {this.problem}) {
    running = _device._claim(this);
    if (!running) refusals++;
    _refused.value = !running;
  }

  final FakeScanner _device;
  ScannerProblem? problem;
  void Function(String raw)? onCode;

  /// Whether the last start was refused, the camera being held by another
  /// session; the preview then shows the plugin's error.
  final _refused = ValueNotifier<bool>(false);

  @override
  Widget preview({
    required void Function(String raw) onCode,
    required Widget Function(BuildContext context, ScannerProblem problem)
    errorBuilder,
  }) {
    this.onCode = onCode;
    if (problem case final problem?) {
      return Builder(builder: (context) => errorBuilder(context, problem));
    }
    return ValueListenableBuilder<bool>(
      valueListenable: _refused,
      builder: (context, refused, _) => refused
          ? errorBuilder(context, ScannerProblem.other)
          : const ColoredBox(
              key: Key('fake.camera'),
              color: Colors.black,
              child: SizedBox.expand(),
            ),
    );
  }

  late bool running;
  int starts = 0;
  int stops = 0;

  /// Starts refused because another session held the camera.
  int refusals = 0;

  @override
  Future<void> start() async {
    starts++;
    if (running) return;
    running = _device._claim(this);
    if (!running) refusals++;
    _refused.value = !running;
  }

  @override
  Future<void> stop() async {
    running = false;
    stops++;
    _device._release(this);
  }

  /// How many times the torch was switched.
  int torchToggles = 0;

  @override
  Future<void> toggleTorch() async => torchToggles++;
  @override
  Future<void> dispose() async {
    running = false;
    _device._release(this);
  }
}

/// A 1×1 PNG, so photo thumbnails decode in tests.
final Uint8List onePixelPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNoaGj4'
  'DwAFhAKAjM1mJgAAAABJRU5ErkJggg==',
);

class FakePhotos implements PhotoService {
  int picked = 0;

  /// The next pick fails with this problem.
  PhotoProblem? problem;

  /// The next pick is cancelled by the official.
  bool cancel = false;

  @override
  Future<PreparedPhoto?> pick(PhotoSource source) async {
    picked++;
    if (cancel) return null;
    if (problem != null) throw PhotoException(problem!);
    return PreparedPhoto(Uint8List.fromList(onePixelPng));
  }
}

/// The phone's link, set by the test: online at the start.
class FakeConnectivityService implements ConnectivityService {
  final _changes = StreamController<bool>.broadcast();
  bool _online = true;

  bool get current => _online;

  /// Turns the link on or off, as airplane mode would.
  void set({required bool online}) {
    _online = online;
    _changes.add(online);
  }

  @override
  Future<bool> isOnline() async => _online;

  @override
  Stream<bool> get online => _changes.stream;
}

class _FakeAppInfo implements AppInfoService {
  @override
  Future<({String build, String version})> versionInfo() async =>
      (version: '0.1.0', build: '1');
}

/// The phone's settings: counts each time the app opens them.
class FakePermission implements PermissionService {
  int opened = 0;

  @override
  Future<bool> openSettings() async {
    opened++;
    return true;
  }
}

/// A running app under test.
class FlowApp {
  FlowApp({
    required this.tester,
    required this.backend,
    required this.storage,
    required this.launcher,
    required this.scanner,
    required this.photos,
    required this.pictures,
    required this.logger,
    required this.connectivity,
    required this.preferences,
    required this.privacy,
    required this.screenshots,
    required this.permission,
  });

  final WidgetTester tester;
  final FakeBackend backend;
  final FakeSecureStorageService storage;
  final FakeLauncher launcher;
  final FakeScanner scanner;
  final FakePhotos photos;
  final FakePictureImageService pictures;
  final FakeLoggerService logger;
  final FakeConnectivityService connectivity;
  final FakePreferencesService preferences;

  /// Whether the screen is hidden from screenshots and the recent apps.
  final FakeScreenPrivacyService privacy;

  /// The pictures saved to the gallery (N18).
  final FakeScreenshots screenshots;

  /// The phone's settings, opened after a refused permission.
  final FakePermission permission;

  /// Whether the [FilledButton] inside [key] can be pressed.
  bool enabled(Key key) =>
      tester
          .widget<FilledButton>(
            find.descendant(
              of: find.byKey(key),
              matching: find.byType(FilledButton),
            ),
          )
          .onPressed !=
      null;

  /// The text now in the field with [key].
  String fieldText(Key key) =>
      tester.widget<TextField>(find.byKey(key)).controller!.text;

  Future<void> tap(Finder finder) async {
    // A floating message can cover the button for a few seconds; a person
    // waits it out, the test dismisses it.
    final messengers = find.byType(ScaffoldMessenger);
    if (messengers.evaluate().isNotEmpty) {
      tester.state<ScaffoldMessengerState>(messengers.first).clearSnackBars();
      await tester.pumpAndSettle();
    }
    await _build(finder);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    // Still covered (by the tab bar, say): centre it, as a person would
    // scroll it into plain view.
    if (finder.hitTestable().evaluate().isEmpty) {
      unawaited(
        Scrollable.ensureVisible(tester.element(finder), alignment: 0.5),
      );
      await tester.pumpAndSettle();
    }
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// A lazy list builds only what is near the screen (a large font pushes
  /// a button further down): scroll the screen's list until it exists.
  Future<void> _build(Finder finder) async {
    // `.last` and `.first` throw on nothing found (tryEvaluate too).
    bool missing() {
      try {
        return finder.evaluate().isEmpty;
        // ignore: avoid_catching_errors, the finder signals "none" this way.
      } on StateError {
        return true;
      }
    }

    if (!missing()) return;
    // Every list on screen, innermost first; one in another tab is skipped.
    final lists = find.byType(Scrollable).hitTestable().evaluate().toList();
    for (final list in lists.reversed) {
      final target = find.byElementPredicate((e) => identical(e, list));
      for (var i = 0; i < 20 && missing(); i++) {
        try {
          await tester.drag(target, const Offset(0, -300), warnIfMissed: false);
        } on Object {
          break;
        }
        await tester.pumpAndSettle();
      }
      if (!missing()) return;
    }
  }

  Future<void> tapText(String text) => tap(find.text(text).last);

  Future<void> enter(Key key, String text) async {
    final field = find.byKey(key);
    await _build(field);
    await tester.ensureVisible(field);
    await tester.enterText(field, text);
    await tester.pumpAndSettle();
  }

  /// Shows [raw] to the Check tab's camera and waits for the answer: how
  /// an item is checked (QR only, the user's decision of 2026-12-06).
  Future<void> scan([String raw = productQr]) async {
    scanNow(raw);
    await tester.pumpAndSettle();
  }

  /// [scan] without waiting: the request is still out (the loader tests).
  Future<void> scanNoSettle([String raw = productQr]) async {
    scanNow(raw);
    await tester.pump();
  }

  /// Shows [raw] to the running camera; a test that scans with no camera
  /// running fails here, not later on a missing result.
  void scanNow(String raw) {
    expect(
      scanner.sessions.any((s) => s.running && s.onCode != null),
      isTrue,
      reason: 'no camera is running to read the QR code',
    );
    scanner.scan(raw);
  }

  /// Types [serial] into the Check tab's serial card and presses Verify.
  /// The card is off in every build (`SHOW_SERIAL_FORM`); a test using it
  /// starts the app with `showSerialForm: true`, and goes with the card
  /// (QR only, the user's decision of 2026-12-06).
  Future<void> typeSerial(String serial) async {
    await enter(const Key('verify.input'), serial);
    await tap(find.byKey(const Key('verify.submit')));
  }

  /// After a failed scan: Scan Again starts the camera again.
  Future<void> scanAgain() => tap(find.byKey(const Key('scanner.scanAgain')));

  /// Waits for a debounce (search) and the answer.
  Future<void> settleAfter(Duration duration) async {
    await tester.pump(duration);
    await tester.pumpAndSettle();
  }
}

/// The value a product's QR code sends: its 12 characters after `/q/`.
const productQrValue = 'Q8F2KD91XA7M';

/// The QR code of the item value [value] (12 characters, A–Z and 0–9).
String qrOf(String value) => 'https://www.ziskaverify.com/q/$value';

/// A product's QR code: how a test checks an item.
const productQr = 'https://www.ziskaverify.com/q/$productQrValue';

/// Other products' QR codes, for a test that checks twice in a row: the
/// same code is not read again for a while (`QrReadFilter`).
const productQrs = <String>[
  productQr,
  'https://www.ziskaverify.com/q/R3M7PX45KD2C',
  'https://www.ziskaverify.com/q/T9W4ZH62LB8N',
  'https://www.ziskaverify.com/q/V5C8NJ31QE6F',
];

/// The tests' build: the serial card on, so a flow can type a serial on
/// the Check tab (every real build has it off: `SHOW_SERIAL_FORM`).
const testConfig = AppConfig(
  flavor: AppFlavor.mock,
  baseUrl: 'https://api.example.test',
  clientSlug: 'ziska',
  officeEmail: 'office@example.com',
  officePhone: '+8800000000000',
  showSerialForm: true,
);

/// [testConfig] as every real build has it: no serial card.
const testConfigNoSerialForm = AppConfig(
  flavor: AppFlavor.mock,
  baseUrl: 'https://api.example.test',
  clientSlug: 'ziska',
  officeEmail: 'office@example.com',
  officePhone: '+8800000000000',
);

bool _timezonesLoaded = false;

/// Starts the real app (router, screens, BLoCs, wiring) on [FakeBackend].
/// [loggedIn] starts with stored passes, as after an earlier login.
Future<FlowApp> startApp(
  WidgetTester tester, {
  Map<String, dynamic>? profile,
  bool loggedIn = true,
  FakeSecureStorageService? storage,

  /// The phone's preferences; the same one again is a restart.
  FakePreferencesService? preferences,
  Map<String, Answer> overrides = const {},

  /// The Check tab's serial card (`SHOW_SERIAL_FORM`): off, as in every
  /// build; on only for the card's own tests.
  bool showSerialForm = false,

  /// The distributor card (`AppConfig.showDistributor`); on in the tests,
  /// as in a real backend's build. Off: the mock build (N25).
  bool showDistributor = true,

  /// The office's contacts on Sign Up; [testConfig]'s when not given, and
  /// empty for none.
  String? officeEmail,
  String? officePhone,
}) async {
  if (!_timezonesLoaded) {
    tz_data.initializeTimeZones();
    _timezonesLoaded = true;
  }
  // A phone-sized screen (390 × 844).
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  // As with the phone's "Remove animations": endless decoration (the
  // scanner's scan line) holds still, so every pumpAndSettle can settle.
  // TC-UI-174 checks the line moves when animations are on.
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

  final locator = GetIt.instance;
  await locator.reset();

  final backend = FakeBackend(profile: profile ?? Roles.fieldInspector);
  backend.overrides.addAll(overrides);
  final store = storage ?? FakeSecureStorageService();
  if (loggedIn && storage == null) {
    store.values[SecureKeys.accessToken] = 'access-1';
    store.values[SecureKeys.refreshToken] = 'refresh-1';
  }
  final launcher = FakeLauncher();
  final scanner = FakeScanner();
  final photos = FakePhotos();
  final permission = FakePermission();
  final connectivity = FakeConnectivityService();
  final pictures = FakePictureImageService();
  final logger = FakeLoggerService();
  final prefs = preferences ?? FakePreferencesService();
  final privacy = FakeScreenPrivacyService();
  final screenshots = FakeScreenshots();

  registerCore(
    config: AppConfig(
      flavor: AppFlavor.mock,
      baseUrl: testConfig.baseUrl,
      clientSlug: testConfig.clientSlug,
      officeEmail: officeEmail ?? testConfig.officeEmail,
      officePhone: officePhone ?? testConfig.officePhone,
      showSerialForm: showSerialForm,
      showDistributor: showDistributor,
    ),
    logger: logger,
    // The fakes are handed in; no registration is replaced (P-35).
    platform: PlatformServices(
      storage: store,
      launcher: launcher,
      scanner: scanner,
      photos: photos,
      pictures: pictures,
      appInfo: _FakeAppInfo(),
      connectivity: connectivity,
      preferences: prefs,
      privacy: privacy,
      permission: permission,
      screenshots: screenshots,
    ),
    httpAdapter: ScriptedAdapter(backend.answer),
  );
  registerFeatures();

  // The app's own start: the phone ID and the stored login.
  await prepareSession();
  final language = await readLanguage();
  // The test product picture, decoded once in real time (no network).
  await tester.runAsync(FakePictureImageService.prepare);

  // A copy to the clipboard succeeds, as on a phone.
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async => call.method == 'Clipboard.getData'
        ? <String, dynamic>{'text': ''}
        : null,
  );

  // A new key: a second start in one test is a new app, not an update.
  await tester.pumpWidget(
    App(key: UniqueKey(), locator: locator, initialLocale: language),
  );
  await tester.pumpAndSettle();

  return FlowApp(
    tester: tester,
    backend: backend,
    storage: store,
    launcher: launcher,
    scanner: scanner,
    photos: photos,
    pictures: pictures,
    logger: logger,
    connectivity: connectivity,
    preferences: prefs,
    privacy: privacy,
    screenshots: screenshots,
    permission: permission,
  );
}

/// Logs in up to the code screen.
Future<void> logInToCode(FlowApp app, {String password = 'secret-pass'}) async {
  await app.enter(const Key('login.email'), 'official@example.com');
  await app.enter(const Key('login.password'), password);
  await app.tap(find.byKey(const Key('login.submit')));
}

/// The `logged_in` answer of a login or a code, with or without a forced
/// password change.
ScriptedAnswer loggedIn({bool mustChange = false}) => ok({
  'status': 'logged_in',
  'access_token': 'access-new',
  'access_expires_in': 900,
  'refresh_token': 'refresh-new',
  'refresh_expires_in': 2592000,
  'must_change_password': mustChange,
});

/// Logs in through the screens: email, password, emailed code.
Future<void> logInWithCode(FlowApp app) async {
  await app.enter(const Key('login.email'), 'official@example.com');
  await app.enter(const Key('login.password'), 'secret-pass');
  await app.tap(find.byKey(const Key('login.submit')));
  await app.enter(const Key('verify.code'), '123456');
  await app.tap(find.byKey(const Key('verify.submit')));
}

/// The `Text` a keyed line shows: itself, or the one inside its
/// `OneLineText` (final.md §19 N19).
Text textOf(WidgetTester tester, Finder line) => tester.widget<Text>(
  find.descendant(of: line, matching: find.byType(Text), matchRoot: true).first,
);

/// [textOf] each of the lines [lines] finds.
List<Text> textsOf(WidgetTester tester, Finder lines) => [
  for (final element in lines.evaluate())
    textOf(tester, find.byElementPredicate((e) => identical(e, element))),
];

/// A tab of the bottom bar.
Finder tab(String label) => find.descendant(
  of: find.byType(NavigationBar),
  matching: find.text(label),
);

const tiles = {
  'scanner': Key('verify.tool.bulk'),
  'report': Key('verify.tool.report'),
  'myReports': Key('verify.tool.myReports'),
};

/// Checks the tabs, the camera, and the MORE tiles of a role.
Future<void> expectRole(
  WidgetTester tester, {
  required bool history,
  required bool camera,
  required Set<String> tileNames,
  bool noFeatures = false,
}) async {
  expect(tab('Check'), findsOneWidget);
  expect(tab('Profile'), findsOneWidget);
  expect(tab('History'), history ? findsOneWidget : findsNothing);
  expect(
    find.byKey(const Key('verify.camera')),
    camera ? findsOneWidget : findsNothing,
  );
  // The MORE tiles are below the fold: scroll to the end first.
  final list = find.byType(Scrollable);
  if (list.evaluate().isNotEmpty) {
    await tester.drag(list.first, const Offset(0, -3000));
    await tester.pumpAndSettle();
  }
  for (final MapEntry(:key, :value) in tiles.entries) {
    expect(
      find.byKey(value),
      tileNames.contains(key) ? findsOneWidget : findsNothing,
      reason: key,
    );
  }
  expect(
    find.text('No Features Yet'),
    noFeatures ? findsOneWidget : findsNothing,
  );
}

/// History's chip count of [look]: `all`, `genuine` or `invalid`; `null`
/// while unknown.
int? historyChipCount(WidgetTester tester, String look) =>
    tester.widget<CountChip>(find.byKey(Key('history.chip.$look'))).count;

/// History's chips count the fake backend's totals: 120 checks, 80 valid
/// (Genuine), 30 warning, 9 not found and 1 not in a batch (Invalid 40).
void expectHistoryChipCounts(WidgetTester tester) {
  expect(historyChipCount(tester, 'all'), 120);
  expect(historyChipCount(tester, 'genuine'), 104);
  expect(historyChipCount(tester, 'invalid'), 16);
}

/// History shows the tracking log of [serial]: the item card with the
/// serial, then the numbered log (final.md §13.4).
void expectTrackingLog(String serial) {
  final card = find.byKey(const Key('history.itemCard'));
  expect(card, findsOneWidget);
  expect(
    find.descendant(of: card, matching: find.text(serial)),
    findsOneWidget,
  );
  expect(find.byKey(const Key('history.trackingLog')), findsOneWidget);
  expect(find.byKey(const Key('checkTile.number')), findsWidgets);
}

/// Fill the public access form without sending its code yet.
Future<void> fillAccessForm(
  FlowApp app, {
  String email = 'person@example.com',
}) async {
  await app.enter(const Key('access.name'), 'Rahim Store');
  await app.tap(find.byKey(const Key('access.role')));
  await app.tap(find.text('Retail seller').last);
  await app.enter(const Key('access.password'), 'chosen-pass-1');
  await app.enter(const Key('access.email'), email);
}

/// What a finder for a check's reference number (`MA-…`) finds: [shown]
/// while the switch shows it, nothing while it is off (final.md §19 N20).
Matcher whileReferenceShown(Matcher shown) =>
    ReferenceDisplay.shown ? shown : findsNothing;

/// A check's row in History or the check picker, by its reference, which
/// may not be shown (N20).
Finder checkRow(String ref) => find.byKey(Key('check.$ref'));

/// The references of the check rows on the page, top to bottom.
List<String> checkRowRefs(WidgetTester tester) => [
  for (final w in tester.widgetList(
    find.byWidgetPredicate(
      (w) => switch (w.key) {
        ValueKey<String>(:final value) => value.startsWith('check.MA-'),
        _ => false,
      },
    ),
  ))
    (w.key! as ValueKey<String>).value.substring('check.'.length),
];
