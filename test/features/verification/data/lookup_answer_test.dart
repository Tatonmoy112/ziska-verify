import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/errors/app_exception.dart';
import 'package:ziska_verify/core/errors/failure_reason.dart';
import 'package:ziska_verify/core/errors/result.dart';
import 'package:ziska_verify/core/network/api_client.dart';
import 'package:ziska_verify/features/verification/data/mappers/verification_mappers.dart';
import 'package:ziska_verify/features/verification/data/models/verification_dtos.dart';
import 'package:ziska_verify/features/verification/data/repositories/verification_repository_impl.dart';
import 'package:ziska_verify/features/verification/data/services/verification_api_service.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/domain/entities/scan_session.dart';
import 'package:ziska_verify/features/verification/domain/entities/serial_stack.dart';

import '../../../fakes/fake_session_service.dart';
import '../../../fakes/postman_examples.dart';
import '../../../fakes/scripted_adapter.dart';

/// TC-LOOK-136 … -138, -151 … -153 (docs/test-cases/04-lookup.md): the
/// lookup answer of backend DEC-431 (D66): a genuine item is valid on every
/// check; an answer has the check's time and city; `count` is gone (app API
/// guide §4.2, §4.3, §4.7). Of what consumers did (`consumer`) only
/// `checked` is read, leniently (the user's decision of 2026-11-30, N14).
/// Until the change reaches the test server, its answers come without `at` and
/// `city` (the notice of 2026-11-25): accepted, with no time (the user's
/// decision of 2026-11-30).
void main() {
  late ScriptedAdapter adapter;
  late VerificationRepositoryImpl repository;
  late ScriptedAnswer next;
  const sessionId = '7f3c2a10-5b1e-4c8e-9d4a-2e6f0b9c1d33';

  setUp(() {
    final session = FakeSessionService();
    adapter = ScriptedAdapter((_) async => next);
    final dio = Dio(DioFactory.options('https://example.test/v1/clients/x/'))
      ..httpClientAdapter = adapter;
    repository = VerificationRepositoryImpl(
      DioVerificationApiService(ApiClient(dio)),
      session,
    );
    addTearDown(repository.dispose);
    addTearDown(session.dispose);
  });

  ScriptedAnswer example(String request, String name) =>
      ScriptedAnswer(200, postmanExample(request: request, example: name));

  Future<LookupResult> lookup(String name) async {
    next = example('Look up one item', name);
    final result = await repository.lookup(LookupWay.qr, 'Q8F2KD91XA7M');
    return (result as Success<LookupResult>).value;
  }

  final at = DateTime.utc(2026, 11, 25, 3, 14, 9, 512);

  group('TC-LOOK-136 normal: the answer of every check', () {
    test('valid: its time and its city; no count', () async {
      final r = await lookup('200 valid: genuine');
      expect(r.outcome, LookupOutcome.valid);
      expect(r.reasons, isEmpty);
      expect(r.at, at);
      expect(r.city, 'Dhaka');
      expect(r.item!.serial, '1000001');
    });

    test('warning: its real reason only', () async {
      final r = await lookup('200 warning: expired');
      expect(r.outcome, LookupOutcome.warning);
      expect(r.reasons, [LookupReason.expired]);
      expect(r.at, at);
    });

    test('not found and not in a batch: time and city, nothing else', () async {
      for (final name in ['200 not_found', '200 unassigned']) {
        final r = await lookup(name);
        expect(r.at, at, reason: name);
        expect(r.city, 'Dhaka', reason: name);
        expect(r.item, isNull, reason: name);
      }
    });

    test('a scan and each serial of a stack carry the same', () async {
      next = example('1. A scan in the session', '200 not_found');
      final scan = await repository.scan('Q8F2KD91XA7M', sessionId);
      final scanned = (scan as Success<ScanResult>).value.result;
      expect(scanned.at, at);
      expect(scanned.city, 'Dhaka');

      next = example('A stack of serials', '200 Three serials, one sent twice');
      final stack = await repository.serials([
        '1000001',
        '1000002',
        '1000003',
      ]);
      final rows = (stack as Success<SerialStackResult>).value.items;
      expect(rows.map((r) => r.result.at), everyElement(isNotNull));
    });
  });

  group('TC-LOOK-137 edge: what the answer may leave out', () {
    LookupResult read(Map<String, Object?> data) =>
        LookupResultDto.fromJson(data).toEntity();

    test('a city not known is null', () {
      final r = read({
        'ref': 'R',
        'result': 'valid',
        'at': '2026-11-25T03:14:09Z',
        'city': null,
      });
      expect(r.city, isNull);
    });

    test('an older answer: count not read; checked_before an old repeat', () {
      final r = read({
        'ref': 'R',
        'result': 'warning',
        'at': '2026-11-25T03:14:09Z',
        'reasons': ['checked_before'],
        'count': {'this_check': 3, 'last_at': '2026-10-12T09:14:00Z'},
      });
      expect(r.reasons, [LookupReason.checkedBefore]);
      // Shown Genuine, as any repeat (the user's decision, 2026-11-29).
      expect(r.look, ResultLook.genuine);
    });
  });

  group('TC-LOOK-138 worst: an answer of the wrong shape is refused', () {
    Future<void> refused(Map<String, Object?> data) async {
      next = ScriptedAnswer(200, {
        'success': true,
        'message': 'Lookup done.',
        'data': data,
      });
      final result = await repository.lookup(LookupWay.qr, 'Q8F2KD91XA7M');
      expect(result, isA<Err<LookupResult>>(), reason: '$data');
      final failure = (result as Err<LookupResult>).failure;
      expect(failure.exception, isA<InternalErrorException>());
      expect(failure.exception.reason, CoreReason.answerShape);
    }

    test('a time without its zone, or no time at all in it', () async {
      await refused({
        'ref': 'R',
        'result': 'not_found',
        'at': '2026-11-25T03:14:09',
      });
      await refused({'ref': 'R', 'result': 'valid', 'at': 'yesterday'});
      await refused({'ref': 'R', 'result': 'valid', 'at': 20261125});
    });

    test(
      'consumers: only `checked`, read leniently, never a refusal',
      () async {
        for (final (consumer, checked) in <(Object?, bool?)>[
          ({'checked': true, 'times': 3, 'first_at': 'yesterday'}, true),
          ({'checked': false, 'times': 0}, false),
          ({'checked': 'yes', 'times': 3}, null),
          ({'times': 2}, null),
          ('not an object', null),
          (<Object?>[], null),
          (null, null),
        ]) {
          next = ScriptedAnswer(200, {
            'success': true,
            'message': 'Lookup done.',
            'data': {
              'ref': 'R',
              'result': 'valid',
              'at': '2026-11-25T03:14:09Z',
              'consumer': consumer,
            },
          });
          final result = await repository.lookup(LookupWay.qr, 'Q8F2KD91XA7M');
          expect(result, isA<Success<LookupResult>>(), reason: '$consumer');
          final value = (result as Success<LookupResult>).value;
          expect(value.consumerChecked, checked, reason: '$consumer');
          // The one rule every display asks (N16): Genuine and checked.
          expect(
            value.checkedByConsumers,
            checked ?? false,
            reason: '$consumer',
          );
        }
      },
    );

    test('the pale yellow rule: Genuine and checked only', () {
      LookupResult of(LookupOutcome outcome, {bool? checked}) => LookupResult(
        ref: 'R',
        outcome: outcome,
        reasons: outcome == LookupOutcome.warning
            ? const [LookupReason.recalled]
            : const [],
        consumerChecked: checked,
      );
      expect(of(LookupOutcome.valid, checked: true).checkedByConsumers, isTrue);
      expect(
        of(LookupOutcome.valid, checked: false).checkedByConsumers,
        isFalse,
      );
      expect(
        of(LookupOutcome.valid).checkedByConsumers,
        isFalse,
      );
      // Invalid is never yellow.
      expect(
        of(LookupOutcome.warning, checked: true).checkedByConsumers,
        isFalse,
      );
      expect(
        of(LookupOutcome.notFound, checked: true).checkedByConsumers,
        isFalse,
      );
    });
  });

  // The test server's answer until the change reaches it (the notice of
  // 2026-11-25): no `at`, no `city`, a `count`, a repeat as
  // `checked_before`.
  Map<String, Object?> today({
    String result = 'valid',
    List<String> reasons = const [],
  }) => {
    'ref': 'MA-2026-000123',
    'result': result,
    'reasons': reasons,
    'count': {'this_check': 1, 'last_at': null},
    'item': {
      'serial': '1000001',
      'code': '*****7K2',
      'product': {'name': 'Paracetamol 500'},
      'batch': {'number': 'B-1042', 'made': null, 'expires': null},
    },
  };

  ScriptedAnswer answer(Map<String, Object?> data) => ScriptedAnswer(200, {
    'success': true,
    'message': 'Lookup done.',
    'data': data,
  });

  group('TC-LOOK-151 normal: the test server answer of today is read', () {
    test('genuine, with no time and no city', () async {
      next = answer(today());
      final result = await repository.lookup(LookupWay.qr, 'Q8F2KD91XA7M');
      final r = (result as Success<LookupResult>).value;
      expect(r.look, ResultLook.genuine);
      expect(r.at, isNull);
      expect(r.city, isNull);
      expect(r.item!.serial, '1000001');
    });
  });

  group('TC-LOOK-152 edge: an old answer, each part', () {
    LookupResult read(Map<String, Object?> data) =>
        LookupResultDto.fromJson(data).toEntity();

    test('an old repeat is Genuine; a real reason Invalid', () {
      expect(
        read(today(result: 'warning', reasons: ['checked_before'])).look,
        ResultLook.genuine,
      );
      expect(
        read(today(result: 'warning', reasons: ['expired'])).look,
        ResultLook.invalid,
      );
    });

    test('a time given without a city; a null time', () {
      final r = read({...today(), 'at': '2026-11-25T03:14:09Z'});
      expect(r.at, DateTime.utc(2026, 11, 25, 3, 14, 9));
      expect(r.city, isNull);
      expect(read({...today(), 'at': null}).at, isNull);
    });
  });

  group('TC-LOOK-153 worst: a scan and a stack of today', () {
    test('a scan without a time is answered and counted', () async {
      next = answer({
        ...today(),
        'repeat': false,
        'session': {
          'id': sessionId,
          'scanned': 1,
          'valid': 1,
          'warning': 0,
          'not_found': 0,
          'unassigned': 0,
          'left': 4999,
        },
      });
      final scan = await repository.scan('Q8F2KD91XA7M', sessionId);
      final scanned = (scan as Success<ScanResult>).value;
      expect(scanned.result.at, isNull);
      expect(scanned.result.look, ResultLook.genuine);
    });

    test('each serial of a stack without a time', () async {
      next = answer({
        'session': {
          'id': sessionId,
          'scanned': 2,
          'valid': 1,
          'warning': 0,
          'not_found': 1,
          'unassigned': 0,
        },
        'items': [
          {'serial': '1000001', ...today()},
          {
            'serial': '1000002',
            'ref': 'MA-2026-000124',
            'result': 'not_found',
          },
        ],
      });
      final stack = await repository.serials(['1000001', '1000002']);
      final rows = (stack as Success<SerialStackResult>).value.items;
      expect(rows.map((r) => r.result.at), everyElement(isNull));
      expect(rows.first.result.look, ResultLook.genuine);
      expect(rows.last.result.look, ResultLook.invalid);
    });
  });
}
