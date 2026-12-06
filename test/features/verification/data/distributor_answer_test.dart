import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/errors/result.dart';
import 'package:ziska_verify/core/network/api_client.dart';
import 'package:ziska_verify/features/verification/data/mappers/verification_mappers.dart';
import 'package:ziska_verify/features/verification/data/models/verification_dtos.dart';
import 'package:ziska_verify/features/verification/data/repositories/verification_repository_impl.dart';
import 'package:ziska_verify/features/verification/data/services/verification_api_service.dart';
import 'package:ziska_verify/features/verification/domain/entities/distributor.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/domain/entities/scan_session.dart';
import 'package:ziska_verify/features/verification/domain/entities/serial_stack.dart';

import '../../../fakes/fake_session_service.dart';
import '../../../fakes/postman_examples.dart';
import '../../../fakes/scripted_adapter.dart';

/// TC-LOOK-157 … -159 (docs/test-cases/04-lookup.md): who the client gave
/// a found item to (app API guide §4.2, §4.3, §4.7; backend D67, DEC-432;
/// final.md §19 N25). Read from every lookup kind: the name, WhatsApp and
/// WeChat, the parts the result page shows (the user's decision of
/// 2026-12-06); read leniently: a distributor that is missing or malformed
/// is `null`, never a refusal.
void main() {
  late VerificationRepositoryImpl repository;
  late ScriptedAnswer next;
  const sessionId = '7f3c2a10-5b1e-4c8e-9d4a-2e6f0b9c1d33';

  setUp(() {
    final session = FakeSessionService();
    final dio = Dio(DioFactory.options('https://example.test/v1/clients/x/'))
      ..httpClientAdapter = ScriptedAdapter((_) async => next);
    repository = VerificationRepositoryImpl(
      DioVerificationApiService(ApiClient(dio)),
      session,
    );
    addTearDown(repository.dispose);
    addTearDown(session.dispose);
  });

  ScriptedAnswer example(String request, String name) =>
      ScriptedAnswer(200, postmanExample(request: request, example: name));

  Future<LookupResult> lookup(ScriptedAnswer answer) async {
    next = answer;
    final result = await repository.lookup(LookupWay.qr, 'Q8F2KD91XA7M');
    expect(result, isA<Success<LookupResult>>());
    return (result as Success<LookupResult>).value;
  }

  const dhaka = Distributor(
    name: 'Dhaka Pharma Ltd',
    whatsApp: '+8801712345678',
  );

  group('TC-LOOK-157 normal: every lookup kind carries its distributor', () {
    test('one item: its name and WhatsApp', () async {
      final r = await lookup(example('Look up one item', '200 valid: genuine'));
      expect(r.distributor, dhaka);
    });

    test('given to nobody, or nothing found: none', () async {
      for (final name in [
        '200 warning: expired',
        '200 not_found',
        '200 unassigned',
      ]) {
        final r = await lookup(example('Look up one item', name));
        expect(r.distributor, isNull, reason: name);
      }
    });

    test('a scan, its repeat, and each serial of a stack', () async {
      for (final name in [
        '200 first scan of an item: warning',
        '200 the same QR again in the session (repeat)',
      ]) {
        next = example('1. A scan in the session', name);
        final scan = await repository.scan('Q8F2KD91XA7M', sessionId);
        expect(
          (scan as Success<ScanResult>).value.result.distributor,
          isNull,
          reason: name,
        );
      }

      next = example('A stack of serials', '200 Three serials, one sent twice');
      final stack = await repository.serials(['1000001', '1000002', '1000003']);
      final rows = (stack as Success<SerialStackResult>).value.items;
      expect(rows.map((r) => r.result.distributor), [dhaka, null, null]);
    });

    test('a scan of a given item has it too', () async {
      final body = postmanExample(
        request: '1. A scan in the session',
        example: '200 first scan of an item: warning',
      );
      (body['data'] as Map<String, dynamic>)['distributor'] = {
        'name': 'Shenzhen Med Co',
        'phone': '+8613800138000',
        'email': 'sales@szmed.example',
        'wechat': 'szmed_01',
      };
      next = ScriptedAnswer(200, body);
      final scan = await repository.scan('Q8F2KD91XA7M', sessionId);
      expect(
        (scan as Success<ScanResult>).value.result.distributor,
        const Distributor(name: 'Shenzhen Med Co', weChat: 'szmed_01'),
      );
    });
  });

  group('TC-LOOK-158 edge: what the distributor may leave out', () {
    Distributor? read(Object? distributor) => LookupResultDto.fromJson({
      'ref': 'R',
      'result': 'valid',
      'distributor': distributor,
    }).toEntity().distributor;

    test('one way to reach them: WeChat first, else WhatsApp', () {
      for (final (whatsapp, wechat, shown)
          in <(String?, String?, DistributorContact?)>[
            (null, 'szmed_01', const WeChatContact('szmed_01')),
            ('+8613800138000', null, const WhatsAppContact('+8613800138000')),
            // Both: WeChat only (the user's decision of 2026-12-06).
            ('+8613800138000', 'szmed_01', const WeChatContact('szmed_01')),
            (null, null, null),
          ]) {
        final contact = read({
          'name': 'Shenzhen Med Co',
          'whatsapp': whatsapp,
          'wechat': wechat,
        })!.contact;
        expect(contact, shown, reason: '$whatsapp $wechat');
      }
    });

    test('a blank part is none; text is trimmed', () {
      final d = read({
        'name': '  Dhaka Pharma Ltd ',
        'whatsapp': ' ',
        'wechat': ' dhakapharma_01 ',
      })!;
      expect(
        d,
        const Distributor(name: 'Dhaka Pharma Ltd', weChat: 'dhakapharma_01'),
      );
      expect(read({'name': 'Dhaka Pharma Ltd', 'wechat': ''})!.weChat, isNull);
    });

    test('the test server today sends none: no distributor', () {
      for (final name in [
        'lookup_serial_valid_200.json',
        'lookup_serial_checked_before_200.json',
      ]) {
        final json =
            jsonDecode(
                  File('test/fixtures/staging/$name').readAsStringSync(),
                )
                as Map<String, dynamic>;
        final body = json['body'] as Map<String, dynamic>;
        final r = LookupResultDto.fromJson(
          body['data'] as Map<String, dynamic>,
        ).toEntity();
        expect(r.item, isNotNull, reason: name);
        expect(r.distributor, isNull, reason: name);
      }
    });
  });

  group('TC-LOOK-159 worst: a malformed distributor never refuses', () {
    test('not an object, or no name: none, and the item still read', () async {
      for (final distributor in <Object?>[
        'Dhaka Pharma Ltd',
        42,
        <Object?>[],
        <String, Object?>{},
        {'whatsapp': '+8801712345678', 'wechat': 'dhakapharma_01'},
        {'name': 7, 'whatsapp': '+8801712345678'},
        {'name': '   '},
      ]) {
        final body = postmanExample(
          request: 'Look up one item',
          example: '200 valid: genuine',
        );
        (body['data'] as Map<String, dynamic>)['distributor'] = distributor;
        final r = await lookup(ScriptedAnswer(200, body));
        expect(r.distributor, isNull, reason: '$distributor');
        expect(r.item!.serial, '1000001', reason: '$distributor');
      }
    });

    test('a WhatsApp number of the wrong form is dropped; no chat', () {
      for (final bad in <Object?>[
        '8801712345678',
        '+880 1712 345678',
        '+1234567',
        '+1234567890123456',
        'https://wa.me/8801712345678',
        8801712345678,
      ]) {
        final d = LookupResultDto.fromJson({
          'ref': 'R',
          'result': 'valid',
          'distributor': {'name': 'Dhaka Pharma Ltd', 'whatsapp': bad},
        }).toEntity().distributor!;
        expect(d.whatsApp, isNull, reason: '$bad');
        expect(d.contact, isNull, reason: '$bad');
      }
    });
  });
}
