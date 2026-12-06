import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/features/history/data/mappers/check_mappers.dart';
import 'package:ziska_verify/features/history/data/models/check_dtos.dart';

import '../../fakes/postman_examples.dart';

/// TC-HIST-071 (docs/test-cases/06-history.md): each History check carries
/// the name of the distributor who held the item when it was checked
/// (app API guide §5; backend D67, DEC-432; final.md §19 N25). Read
/// leniently: anything but a name is none, never a refused page.
void main() {
  Map<String, Object?> check(Object? distributor, {bool send = true}) => {
    'ref': 'MA-2026-000123',
    'at': '2026-10-28T10:02:11Z',
    'way': 'qr',
    'result': 'valid',
    'reasons': <String>[],
    'serial': '1000001',
    'product': 'Paracetamol 500',
    'batch': 'B-1042',
    'official': 'Asha Rao',
    if (send) 'distributor': distributor,
  };

  String? read(Object? distributor, {bool send = true}) =>
      CheckDto.fromJson(check(distributor, send: send)).toEntity().distributor;

  group('TC-HIST-071 the distributor of each check', () {
    test("the backend's example: the name", () {
      final body = postmanExample(
        request: 'History of checks',
        example: '200 First page',
      );
      final page = ChecksPageDto.fromJson(
        body['data'] as Map<String, dynamic>,
      ).toEntity();
      expect(page.page.items.single.distributor, 'Dhaka Pharma Ltd');
    });

    test('a name is trimmed', () {
      expect(read('  Dhaka Pharma Ltd '), 'Dhaka Pharma Ltd');
    });

    test('none: left out, null, blank, or not text; the check still read', () {
      expect(read(null, send: false), isNull);
      for (final value in <Object?>[
        null,
        '',
        '   ',
        7,
        true,
        <Object?>[],
        {'name': 'Dhaka Pharma Ltd'},
      ]) {
        final dto = CheckDto.fromJson(check(value));
        expect(dto.toEntity().distributor, isNull, reason: '$value');
        expect(dto.toEntity().serial, '1000001', reason: '$value');
      }
    });
  });
}
