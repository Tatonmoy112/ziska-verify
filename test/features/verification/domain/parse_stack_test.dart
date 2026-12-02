import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/domain/services/parse_stack.dart';

const _formats = InputFormats(
  serialMaxDigits: 19,
  qr: CodeFormat(
    length: 12,
    characters: 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789',
  ),
);

/// [n] different serials, as a column pasted from a spreadsheet.
String _column(int n) =>
    [for (var i = 1; i <= n; i++) '${1000000 + i}'].join('\n');

/// TC-MIG-099 (docs/test-cases/16-mobile-migration.md): a large paste is
/// counted at once. The box is counted on every change, so the count must
/// not grow with the square of the values (production audit P-84).
void main() {
  test('TC-MIG-099 normal: 10,000 serials pasted are counted at once', () {
    final watch = Stopwatch()..start();
    final parsed = const ParseStack()(_column(10000), _formats);
    watch.stop();
    expect(parsed.counted, 10000);
    expect(parsed.repeats, 0);
    expect(parsed.tooMany, isTrue);
    expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
  });

  test('TC-MIG-099 edge: repeats in a large paste are kept once, the first '
      'typed', () {
    final parsed = const ParseStack()(
      '001\n${_column(5000)}\n1\n0001\n1000002',
      _formats,
    );
    expect(parsed.serials.first, '001');
    expect(parsed.serials.length, 5001);
    expect(parsed.typed, 5004);
    expect(parsed.repeats, 3);
    expect(parsed.serials.where((s) => s == '1000002'), hasLength(1));
  });

  test('TC-MIG-099 worst: a bad value after 10,000 is named by its place', () {
    final parsed = const ParseStack()('${_column(10000)}\nABC', _formats);
    expect(parsed.bad, (position: 10001, value: 'ABC'));
    expect(parsed.counted, 10001);
  });
}
