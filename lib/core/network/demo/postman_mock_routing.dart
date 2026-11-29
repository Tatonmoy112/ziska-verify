import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:ziska_verify/core/network/api_routes.dart';

/// **Mock build only.** Lets the Postman mock (build guide §6) serve the
/// flows a fixed mock cannot tell apart, so the whole app can be tried on
/// it (docs/postman-mock-setup.md). Never in staging or live: the real
/// backend needs none of this.
///
/// - A single check and a scanner-mode scan share `POST lookups`: the
///   `x-mock-response-name` header picks the example. The result follows
///   the value's last character (1 valid, 2 a warning, 3 not found, 4 not
///   in a batch; anything else valid): shown Genuine for 1 and the rest,
///   Invalid for 2 to 4.
/// - Scanner mode as a real server runs it: each different QR of a
///   session gets its own reference and serial, the same QR again is a
///   repeat with its first answer, and the session's counts add up (the
///   examples carry one fixed item and fixed counts).
/// - The examples carry one fixed session ID: a session's path asks for it,
///   and the answer gets the app's own session ID back.
/// - History's next page has the same query as the first: its cursor asks
///   for the "later page" example.
/// - Every other route names its success example, as the mock may score a
///   body unlike the saved one closer to an error example. The code
///   `111111` logs in to a forced password change (only the change
///   screen and Log out: there is no "Not now", backend D65).
/// - Every photo answers "photo 1": each report's photos are numbered here.
/// - The examples' passes are shortened with "…", which no HTTP header may
///   carry (the app could send nothing after logging in): each is replaced
///   by a numbered stand-in, new on every renewal as a real pass is.
class PostmanMockRouting extends Interceptor {
  PostmanMockRouting();

  /// Stand-in passes given so far.
  int _passes = 0;

  /// Visible ASCII only, as an HTTP header value must be.
  static final _headerSafe = RegExp(r'^[!-~]+$');

  /// The photos numbered so far, per report.
  final _photos = <String, int>{};

  /// Scanner sessions so far, by the app's session ID.
  final _sessions = <String, _MockSession>{};

  /// References handed out to scans so far.
  int _refs = 0;

  static const _scanSession = 'postman_mock_scan_session';
  static const _scanValue = 'postman_mock_scan_value';

  static final _photoPath = RegExp(r'^incidents/(\d+)/photos$');

  /// The success example of each route with a fixed answer.
  static const _pinned = {
    'POST auth/login': '200 New phone: a code was emailed',
    'POST auth/resend-code': '200 A new code was emailed',
    'GET me': '200 The profile',
    'POST me/password': '200 Changed: a new access pass',
    'POST auth/refresh': '200 Renewed: two new passes',
    'POST auth/logout': '200 Logged out',
    'POST auth/password/forgot': '200 Always the same answer',
    'POST auth/password/reset': '200 Changed: log in again',
    'GET roles/requestable': '200 The roles',
    'POST auth/access/code': '200 Always the same answer',
    'POST auth/access': '200 Sent: waiting for the office',
    'GET formats': '200 The formats',
    'POST lookups/serials': '200 Three serials, one sent twice',
    'GET lookups/sessions': '200 Sessions',
    'POST incidents': '201 Filed',
    'GET incidents': '200 The reports',
    'GET retail-users': '200 The retail users',
  };

  /// The session ID in the collection's examples.
  static const exampleSessionId = '7f3c2a10-5b1e-4c8e-9d4a-2e6f0b9c1d33';

  static const header = 'x-mock-response-name';
  static const _realId = 'postman_mock_real_session_id';
  static final _sessionPath = RegExp(r'^lookups/sessions/([^/?]+)(/end)?$');

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final body = options.data;
    final session = _sessionPath.firstMatch(options.path);
    if (options.method == 'POST' &&
        options.path == ApiRoutes.lookups.path &&
        body is Map) {
      final value = '${body['value'] ?? ''}';
      final last = value.isEmpty ? '' : value.substring(value.length - 1);
      final session = body['session_id'];
      if (session is String) {
        options.extra[_scanSession] = session;
        options.extra[_scanValue] = value;
      }
      options.headers[header] = switch (last) {
        '2' when session is String => '200 first scan of an item: warning',
        '2' => '200 warning: expired',
        '3' => '200 not_found',
        '4' => '200 unassigned',
        _ => '200 valid: genuine, first check',
      };
    } else if (options.method == 'GET' &&
        options.path == ApiRoutes.checks.path) {
      options.headers[header] = options.queryParameters['cursor'] != null
          ? '200 A later page'
          : '200 First page';
    } else if (options.method == 'POST' &&
        options.path == ApiRoutes.verifyPhone.path) {
      options.headers[header] = body is Map && body['code'] == '111111'
          ? '200 Logged in, a new password must be set'
          : '200 Logged in, the phone is now trusted';
    } else if (session != null) {
      options.headers[header] = session.group(2) == null
          ? '200 Session'
          : '200 Session ended';
      if (session.group(1) != exampleSessionId) {
        options.extra[_realId] = session.group(1);
        options.path = session.group(2) == null
            ? ApiRoutes.session(exampleSessionId).path
            : ApiRoutes.endSession(exampleSessionId).path;
      }
    } else if (_photoPath.hasMatch(options.path)) {
      options.headers[header] = '201 Uploaded as photo 1';
    } else if (_pinned['${options.method} ${options.path}'] case final name?) {
      options.headers[header] = name;
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<Object?> response,
    ResponseInterceptorHandler handler,
  ) {
    final options = response.requestOptions;
    final body = response.data;
    final data = body is Map<String, dynamic> ? body['data'] : null;
    if (data is Map<String, dynamic>) {
      final session = options.extra[_scanSession];
      final value = options.extra[_scanValue];
      if (session is String && value is String) {
        _tally(session, value, data);
      } else if (options.path == ApiRoutes.lookups.path &&
          data['result'] != null) {
        // Each check is made now (backend DEC-431: its own time); the
        // examples carry one fixed time.
        data['at'] = _now();
      } else if (options.path == ApiRoutes.serials.path &&
          data['items'] is List) {
        for (final item in data['items'] as List) {
          if (item is Map<String, dynamic>) item['at'] = _now();
        }
      }
      final realId = options.extra[_realId];
      if (realId is String && data['id'] is String) {
        data['id'] = realId;
        _sessions[realId]?.countsInto(data);
      }
      for (final key in const ['access_token', 'refresh_token']) {
        final pass = data[key];
        if (pass is String && !_headerSafe.hasMatch(pass)) {
          data[key] = 'mock-${key.split('_').first}-${++_passes}';
        }
      }
      final report = _photoPath.firstMatch(options.path)?.group(1);
      if (report != null && data['n'] is int) {
        data['n'] = _photos[report] = (_photos[report] ?? 0) + 1;
      }
    }
    handler.next(response);
  }

  /// A scan's answer as a real session gives it (guide section 4.3).
  void _tally(String id, String value, Map<String, dynamic> data) {
    final session = _sessions.putIfAbsent(id, _MockSession.new);
    final first = session.answers[value];
    if (first != null) {
      data
        ..clear()
        ..addAll(_copy(first))
        ..['repeat'] = true;
    } else {
      final n = ++_refs;
      data['ref'] = 'MA-MOCK-${n.toString().padLeft(6, '0')}';
      // Its own time; a repeat keeps this first scan's (guide section 4.3).
      data['at'] = _now();
      final item = data['item'];
      if (item is Map<String, dynamic>) item['serial'] = '${4100000 + n}';
      data
        ..remove('session')
        ..['repeat'] = false;
      session.add(value, data['result'], _copy(data));
    }
    data['session'] = session.json(id);
  }

  static String _now() => clock.now().toUtc().toIso8601String();

  static Map<String, dynamic> _copy(Map<String, dynamic> data) =>
      jsonDecode(jsonEncode(data)) as Map<String, dynamic>;
}

/// One scanner session of the mock build: each QR's first answer and the
/// counts by result.
class _MockSession {
  final answers = <String, Map<String, dynamic>>{};
  final counts = <String, int>{
    'valid': 0,
    'warning': 0,
    'not_found': 0,
    'unassigned': 0,
  };

  void add(String value, Object? result, Map<String, dynamic> answer) {
    answers[value] = answer;
    if (result is String && counts.containsKey(result)) {
      counts[result] = counts[result]! + 1;
    }
  }

  /// The counts in a session answer: `scanned` is the different QRs.
  void countsInto(Map<String, dynamic> data) {
    data['scanned'] = answers.length;
    data.addAll(counts);
  }

  Map<String, dynamic> json(String id) {
    final data = <String, dynamic>{'id': id};
    countsInto(data);
    data['left'] = 5000 - answers.length;
    return data;
  }
}
