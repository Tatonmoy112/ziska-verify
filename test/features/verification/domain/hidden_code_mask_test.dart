import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/features/verification/data/mappers/verification_mappers.dart';
import 'package:ziska_verify/features/verification/data/models/verification_dtos.dart';
import 'package:ziska_verify/features/verification/domain/services/hidden_code_mask.dart';

/// TC-SEC-047 (docs/test-cases/11-security.md): the app never shows more
/// than the hidden code's last 3 characters, whatever the API sends (app
/// API guide §4: "The full hidden code is never sent"; production audit
/// P-75). A shorter value is shown as sent, never completed (the user's
/// request of 2026-11-29, kept by the decision of 2026-12-01).
void main() {
  /// The masked code an answer carrying [code] gives the screens.
  String throughMapper(String code) => LookupResultDto.fromJson({
    'ref': 'MA-2026-000123',
    'result': 'valid',
    'reasons': <String>[],
    'item': {
      'serial': '1000001',
      'code': code,
      'product': {'name': 'Paracetamol 500'},
      'batch': {'number': 'B-1042', 'made': null, 'expires': null},
    },
  }).toEntity().item!.maskedCode;

  group('TC-SEC-047 normal: a code masked by the API', () {
    test('stays as it is', () {
      expect(maskHiddenCode('*****7K2'), '*****7K2');
      expect(throughMapper('*****7K2'), '*****7K2');
    });
  });

  group('TC-SEC-047 edge: short, padded or blank', () {
    test('3 characters or fewer are shown as sent, never completed', () {
      expect(maskHiddenCode('7K2'), '7K2');
      expect(maskHiddenCode('**7K'), '**7K');
      expect(maskHiddenCode('*****'), '*****');
      expect(maskHiddenCode(' *****7K2 '), '*****7K2');
    });

    test('a blank code stays blank: no code row', () {
      expect(maskHiddenCode(''), '');
      expect(maskHiddenCode('   '), '');
    });
  });

  group('TC-SEC-047 worst: more than 3 characters sent', () {
    test('only the last 3 are kept', () {
      expect(maskHiddenCode('ABCDEFG7K2'), '*****7K2');
      expect(maskHiddenCode('**ABCD7K2'), '*****7K2');
      expect(maskHiddenCode('*****ABCD'), '*****BCD');
    });

    test('the screens never receive the whole code', () {
      final masked = throughMapper('ABCDEFG7K2');
      expect(masked, '*****7K2');
      expect(masked, isNot(contains('ABCDEFG')));
    });
  });
}
