import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/errors/app_exception.dart';
import 'package:ziska_verify/core/network/api_client.dart';
import 'package:ziska_verify/features/verification/data/mappers/verification_mappers.dart';
import 'package:ziska_verify/features/verification/data/models/verification_dtos.dart';
import 'package:ziska_verify/features/verification/data/services/verification_api_service.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';

import '../../../fakes/postman_examples.dart';
import '../../../fakes/scripted_adapter.dart';

/// API contract tests on the backend's Postman examples
/// (final.md §18).
void main() {
  late ScriptedAdapter adapter;
  late DioVerificationApiService service;
  late ScriptedAnswer next;

  setUp(() {
    adapter = ScriptedAdapter((_) async => next);
    final dio = Dio(
      DioFactory.options('https://api.example.test/v1/clients/x/'),
    )..httpClientAdapter = adapter;
    service = DioVerificationApiService(ApiClient(dio));
  });

  ScriptedAnswer example(int status, String request, String name) =>
      ScriptedAnswer(status, postmanExample(request: request, example: name));

  Future<LookupResult> lookup(String name) async {
    next = example(200, 'Look up one item', name);
    return (await service.lookup('Q8F2KD91XA7M')).toEntity();
  }

  // TC-MIG-001: formats parses without hidden_code; the app reads the QR
  // format only (QR only, 2026-12-06), the serial's is not needed.
  test('GET formats', () async {
    next = example(200, 'Input formats', '200 The formats');
    final formats = (await service.getFormats()).toEntity();
    expect(formats.qr.length, 12);
    expect(formats.qr.characters, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789');
  });

  test('POST lookups sends the way qr and the value', () async {
    await lookup('200 valid: genuine');
    expect(adapter.requests.single.path, 'lookups');
    expect(adapter.requests.single.data, {
      'way': 'qr',
      'value': 'Q8F2KD91XA7M',
    });
  });

  test('valid: item details, no reasons', () async {
    final r = await lookup('200 valid: genuine');
    expect(r.outcome, LookupOutcome.valid);
    expect(r.ref, 'MA-2026-000123');
    expect(r.reasons, isEmpty);
    expect(r.item!.maskedCode, '*****7K2');
    expect(r.item!.batch.expires, DateTime(2027, 9, 30));
  });

  test('warning: its reasons', () async {
    final r = await lookup('200 warning: expired');
    expect(r.outcome, LookupOutcome.warning);
    expect(r.reasons, [LookupReason.expired]);
  });

  test('not_found and unassigned carry no item', () async {
    for (final (name, outcome) in [
      ('200 not_found', LookupOutcome.notFound),
      ('200 unassigned', LookupOutcome.unassigned),
    ]) {
      final r = await lookup(name);
      expect(r.outcome, outcome);
      expect(r.ref, isNotEmpty);
      expect(r.item, isNull);
    }
  });

  // TC-LOOK-014: App being prepared.
  test('503 app_preparing is its own error', () async {
    next = example(
      503,
      'Look up one item',
      "503 The client's app is being prepared",
    );
    await expectLater(
      service.lookup('Q8F2KD91XA7M'),
      throwsA(isA<AppPreparingException>()),
    );
  });

  group('fail-safe (final.md Section 13.1.5)', () {
    // TC-LOOK-009: Unknown result is never genuine.
    test('an unknown result is never valid', () {
      const dto = LookupResultDto(
        ref: 'R',
        result: 'counterfeit',
        at: '2026-11-25T03:14:09Z',
      );
      expect(dto.toEntity().outcome, LookupOutcome.unknown);
    });

    test('an unknown reason becomes a generic warning', () {
      const dto = LookupResultDto(
        ref: 'R',
        result: 'warning',
        at: '2026-11-25T03:14:09Z',
        reasons: ['stolen'],
      );
      expect(dto.toEntity().reasons, [LookupReason.unknown]);
    });

    test('unknown fields are ignored', () {
      final dto = LookupResultDto.fromJson({
        'ref': 'R',
        'result': 'not_found',
        'at': '2026-11-25T03:14:09Z',
        'new_field': {'x': 1},
      });
      expect(dto.toEntity().outcome, LookupOutcome.notFound);
    });
  });
}
