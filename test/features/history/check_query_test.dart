import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/features/history/domain/entities/check.dart';

/// TC-HIST-070 (docs/test-cases/06-history.md): History's chip and filter
/// rules are the query's own, in one place (production audit P-90).
void main() {
  test('TC-HIST-070 normal: a chip and the query say the same, both ways', () {
    for (final look in [null, CheckLook.genuine, CheckLook.invalid]) {
      expect(const CheckQuery().withLook(look).look, look, reason: '$look');
    }
    final genuine = const CheckQuery().withLook(CheckLook.genuine);
    expect(genuine.result, CheckResult.valid);
    expect(genuine.invalid, isFalse);
    final invalid = genuine.withLook(CheckLook.invalid);
    expect(invalid.result, isNull);
    expect(invalid.invalid, isTrue);
    final all = invalid.withLook(null);
    expect(all.result, isNull);
    expect(all.invalid, isFalse);
  });

  test("TC-HIST-070 edge: Reset drops the sheet's filters only", () {
    final query = CheckQuery(
      search: '1000001',
      invalid: true,
      sessionId: '7f3c2a10-5b1e-4c8e-9d4a-2e6f0b9c1d33',
      way: CheckWay.qr,
      from: DateTime(2026, 11),
      to: DateTime(2026, 11, 30),
    );
    expect(query.sheetFiltered, isTrue);
    final reset = query.withoutSheetFilters;
    expect(reset.sheetFiltered, isFalse);
    expect(
      reset,
      const CheckQuery(
        search: '1000001',
        invalid: true,
        sessionId: '7f3c2a10-5b1e-4c8e-9d4a-2e6f0b9c1d33',
      ),
    );
    expect(
      const CheckQuery(result: CheckResult.valid).withoutSheetFilters.look,
      CheckLook.genuine,
    );
  });

  test('TC-HIST-070 worst: any one sheet filter counts, the end day alone '
      'too', () {
    expect(const CheckQuery().sheetFiltered, isFalse);
    expect(const CheckQuery(invalid: true).sheetFiltered, isFalse);
    expect(const CheckQuery(way: CheckWay.serial).sheetFiltered, isTrue);
    expect(CheckQuery(from: DateTime(2026)).sheetFiltered, isTrue);
    expect(CheckQuery(to: DateTime(2026)).sheetFiltered, isTrue);
  });
}
