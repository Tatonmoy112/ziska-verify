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

/// TC-LOOK-136 … -138 (docs/test-cases/04-lookup.md): the lookup answer of
/// backend DEC-431 (D66): a genuine item is valid on every check; every
/// answer has the check's time and city; `count` is gone (app API guide
/// §4.2, §4.3, §4.7). What consumers did (`consumer`) is not read: the app
/// does not show it (the user's decision of 2026-11-29).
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
      final r = await lookup('200 valid: genuine, first check');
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

    test('no time, or a time without its zone', () async {
      await refused({'ref': 'R', 'result': 'not_found', 'city': 'Dhaka'});
      await refused({
        'ref': 'R',
        'result': 'not_found',
        'at': '2026-11-25T03:14:09',
      });
    });

    test('consumers of any shape are not read, never a refusal', () async {
      for (final consumer in [
        {'checked': true},
        {'checked': 'yes', 'times': 3},
        {'checked': true, 'times': 3, 'first_at': 'yesterday'},
        'not an object',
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
      }
    });
  });
}
