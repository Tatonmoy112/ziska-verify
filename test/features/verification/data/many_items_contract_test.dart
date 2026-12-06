import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:ziska_verify/core/errors/app_exception.dart';
import 'package:ziska_verify/core/errors/result.dart';
import 'package:ziska_verify/core/network/api_client.dart';
import 'package:ziska_verify/core/pagination/cursor_page.dart';
import 'package:ziska_verify/core/pagination/local_day_pages.dart';
import 'package:ziska_verify/core/pagination/page_request.dart';
import 'package:ziska_verify/features/verification/data/repositories/verification_repository_impl.dart';
import 'package:ziska_verify/features/verification/data/services/verification_api_service.dart';
import 'package:ziska_verify/features/verification/domain/entities/scan_session.dart';
import '../../../fakes/fake_session_service.dart';
import '../../../fakes/postman_examples.dart';
import '../../../fakes/scripted_adapter.dart';

void main() {
  setUpAll(tz_data.initializeTimeZones);
  late ScriptedAdapter adapter;
  late VerificationRepositoryImpl repository;
  late ScriptedAnswer next;
  // An answer per request, when a test reads more than one page.
  ScriptedAnswer Function(RequestOptions request)? byRequest;
  const id = '7f3c2a10-5b1e-4c8e-9d4a-2e6f0b9c1d33';
  setUp(() {
    final session = FakeSessionService();
    byRequest = null;
    adapter = ScriptedAdapter((r) async => byRequest?.call(r) ?? next);
    final dio = Dio(DioFactory.options('https://example.test/v1/clients/x/'))
      ..httpClientAdapter = adapter;
    repository = VerificationRepositoryImpl(
      DioVerificationApiService(ApiClient(dio)),
      session,
    );
    addTearDown(repository.dispose);
    addTearDown(session.dispose);
  });
  ScriptedAnswer example(String request, String name, [int status = 200]) =>
      ScriptedAnswer(status, postmanExample(request: request, example: name));

  for (final name in [
    '200 first scan of an item: warning',
    '200 the same QR again in the session (repeat)',
    '200 not_found',
  ]) {
    test('scan contract: $name', () async {
      next = example('1. A scan in the session', name);
      final result = await repository.scan('Q8F2KD91XA7M', id);
      expect(result, isA<Success<ScanResult>>());
      final scan = (result as Success<ScanResult>).value;
      expect(scan.session.id, id);
      expect(scan.repeat, name.contains('(repeat)'));
      expect(scan.result.ref, isNotEmpty);
      expect(adapter.requests.single.data, {
        'way': 'qr',
        'value': 'Q8F2KD91XA7M',
        'session_id': id,
      });
    });
  }
  for (final code in ['session_full', 'session_ended', 'session_not_yours']) {
    test('typed session conflict: $code', () async {
      next = ScriptedAnswer(409, errorBody(code));
      final result =
          await repository.scan('Q8F2KD91XA7M', id) as Err<ScanResult>;
      expect(result.failure.exception, isA<ScanSessionException>());
      expect(result.failure.exception.code, code);
      expect(result.failure.requestId, 'req-1');
    });
  }
  test('a scan with another session ID fails closed', () async {
    next = example('1. A scan in the session', '200 not_found');
    expect(
      await repository.scan('Q8F2KD91XA7M', 'other'),
      isA<Err<ScanResult>>(),
    );
  });
  // TC-MIG-026: Scanner sessions browse with status/date filters.
  test('session list accepts kind and sends only documented filters', () async {
    next = example('3. My sessions', '200 Sessions');
    final result = await repository.sessions(
      SessionQuery(
        status: ScanStatus.ended,
        from: DateTime(2026, 11),
        to: DateTime(2026, 11, 16),
      ),
      const PageRequest(cursor: 'opaque'),
    );
    expect(result, isA<Success<Object>>());
    expect(adapter.requests.single.queryParameters, {
      'limit': 50,
      'cursor': 'opaque',
      'status': 'ended',
      // The UTC days the Dhaka days overlap (TC-HIST-051).
      'from': '2026-10-31',
      'to': '2026-11-16',
    });
  });
  // TC-MIG-101 … -103: Sessions lists scanner sessions only; an old
  // serial stack (`kind: serial`) is hidden, and a page of stacks alone is
  // read through (the user's decision of 2026-12-06: QR only).
  group('old serial-stack sessions are hidden', () {
    Map<String, Object?> session(String id, String kind) => {
      'id': id,
      'kind': kind,
      'status': 'ended',
      'started_at': '2026-11-10T10:15:02Z',
      'last_scan_at': '2026-11-10T10:32:41Z',
      'scanned': 3,
      'valid': 1,
      'warning': 1,
      'not_found': 1,
      'unassigned': 0,
    };
    ScriptedAnswer page(List<Map<String, Object?>> rows, String? cursor) =>
        ScriptedAnswer(
          200,
          okBody({'sessions': rows, 'next_cursor': cursor}),
        );
    List<String> ids(Result<Object?> result) => [
      for (final s
          in (result as Success<CursorPage<ScanSessionSummary>>).value.items)
        s.totals.id,
    ];
    final day = DateTime(2026, 11, 10);

    test('TC-MIG-101 a page of both kinds keeps the scanner sessions, in '
        'order', () async {
      next = page([
        session('q-1', 'qr'),
        session('s-1', 'serial'),
        session('q-2', 'qr'),
      ], 'c-2');
      final result = await repository.sessions(
        const SessionQuery(),
        const PageRequest(),
      );
      expect(ids(result), ['q-1', 'q-2']);
      expect(
        (result as Success<CursorPage<ScanSessionSummary>>).value.nextCursor,
        'c-2',
      );
      expect(adapter.requests, hasLength(1));
    });

    for (final (name, query) in [
      ('no dates', const SessionQuery()),
      ('a day', SessionQuery(from: day, to: day)),
    ]) {
      test('TC-MIG-102 a page of stacks alone reads on: $name', () async {
        byRequest = (r) => switch (r.queryParameters['cursor']) {
          null => page([session('s-1', 'serial')], 'c-2'),
          'c-2' => page([session('s-2', 'serial')], 'c-3'),
          _ => page([session('q-1', 'qr')], null),
        };
        final result = await repository.sessions(query, const PageRequest());
        expect(ids(result), ['q-1']);
        expect(
          [for (final r in adapter.requests) r.queryParameters['cursor']],
          [null, 'c-2', 'c-3'],
        );
      });
    }

    test(
      'TC-MIG-103 stacks on page after page stop at the cap, with the '
      'cursor to go on; stacks to the end: an empty list that ends',
      () async {
        var n = 0;
        byRequest = (_) => page([session('s-${n++}', 'serial')], 'c-$n');
        final capped = await repository.sessions(
          const SessionQuery(),
          const PageRequest(),
        );
        expect(ids(capped), isEmpty);
        expect(adapter.requests, hasLength(localDayPagesCap));
        expect(
          (capped as Success<CursorPage<ScanSessionSummary>>).value.nextCursor,
          isNotNull,
          reason: 'the list may go on',
        );

        byRequest = (_) => page([session('s-last', 'serial')], null);
        final last = await repository.sessions(
          const SessionQuery(),
          const PageRequest(cursor: 'c-end'),
        );
        expect(ids(last), isEmpty);
        expect(
          (last as Success<CursorPage<ScanSessionSummary>>).value.nextCursor,
          isNull,
        );
      },
    );
  });
  test('session detail and end have no scope or body', () async {
    next = example('4. One session', '200 Session');
    final result = await repository.session(id) as Success<ScanSessionSummary>;
    expect(result.value.kind, SessionKind.qr);
    next = ScriptedAnswer(200, okBody(null));
    await repository.endSession(id);
    expect(adapter.requests.last.path, 'lookups/sessions/$id/end');
    expect(adapter.requests.last.data, isNull);
  });
}
