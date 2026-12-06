import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/errors/app_exception.dart';
import 'package:ziska_verify/core/network/error_mapper.dart';
import 'package:ziska_verify/features/verification/data/mappers/verification_mappers.dart';
import 'package:ziska_verify/features/verification/data/models/verification_dtos.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';

import '../fakes/staging_fixtures.dart';
import '../flow/harness.dart';

/// Step 4 of the test-server integration (docs/staging-integration-
/// 2026-11-22.md): one check, on the server's real answers replayed
/// offline through the whole app (TC-STG-019 … -024).
///
/// The test server's items have no QR codes yet, so its answers of
/// 2026-11-22 to typed serials are replayed here to a scan: an answer's
/// shape does not depend on the way it was asked (app API guide §4.2), and
/// the app checks by QR only (2026-12-06).
void main() {
  /// The server's answers by the QR value sent; all but the last were
  /// recorded for a typed serial on 2026-11-22 (1, 0…01, 1000001 and
  /// 1234567890).
  const byValue = {
    'GENUINE00001': 'lookup_serial_valid_200.json',
    'GENUINE00002': 'lookup_serial_checked_before_200.json',
    'UNASSIGNED01': 'lookup_serial_unassigned_200.json',
    'NOTFOUND0001': 'lookup_serial_not_found_200.json',
    'Q8F2KD91XA7M': 'lookup_qr_not_found_200.json',
  };

  Map<String, Answer> server() => {
    'GET me': (_) => stagingScripted('me_200.json'),
    'GET formats': (_) => stagingScripted('formats_200.json'),
    'POST lookups': (r) => stagingScripted(byValue[(r.data as Map)['value']]!),
  };

  Future<FlowApp> check(WidgetTester tester, String value) async {
    final app = await startApp(tester, overrides: server());
    await app.scan(qrOf(value));
    return app;
  }

  testWidgets('TC-STG-019 genuine: every field of the item as sent', (
    tester,
  ) async {
    final app = await check(tester, 'GENUINE00001');
    expect(app.backend.sent('POST', 'lookups').single.data, {
      'way': 'qr',
      'value': 'GENUINE00001',
    });
    expect(find.text('Genuine Product'), findsOneWidget);
    expect(find.text('MA-2026-000005'), whileReferenceShown(findsOneWidget));
    for (final text in [
      'Napa Extra 500',
      'Paracetamol + Caffeine',
      'Napa Extra',
      'ZT-2509-001',
      'Sep 18, 2025',
      'Sep 18, 2027',
      '*****BQQ',
    ]) {
      await tester.scrollUntilVisible(
        find.text(text).first,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(text), findsWidgets, reason: text);
    }
    // No picture_url: the card at the bottom says so; nothing is loaded.
    await tester.scrollUntilVisible(
      find.text('No picture for this product'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No picture for this product'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TC-STG-020 a genuine item checked again is genuine (backend '
      'DEC-431)', (tester) async {
    // The recording (a second check, once `checked_before`) is edited to
    // DEC-431's answer; it is to be re-recorded when the test server has it.
    await check(tester, 'GENUINE00002');
    expect(find.text('Genuine Product'), findsOneWidget);
    expect(find.textContaining('check number'), findsNothing);
    expect(find.textContaining('needs attention'), findsNothing);
  });

  testWidgets('TC-STG-021 not in a batch: no item in the answer', (
    tester,
  ) async {
    await check(tester, 'UNASSIGNED01');
    expect(find.text('Invalid Product'), findsWidgets);
    expect(find.text('MA-2026-000001'), whileReferenceShown(findsWidgets));
    expect(tester.takeException(), isNull);
  });

  testWidgets('TC-STG-022 not found: the reference and what was entered', (
    tester,
  ) async {
    await check(tester, 'NOTFOUND0001');
    expect(find.text('Invalid Product'), findsWidgets);
    expect(find.text('MA-2026-000006'), whileReferenceShown(findsWidgets));
    expect(find.text('NOTFOUND0001'), findsWidgets);
  });

  testWidgets('TC-STG-023 a QR from the camera: only its 12 characters '
      'sent; not found', (tester) async {
    final app = await startApp(tester, overrides: server());
    app.scanner.scan('https://www.ziskaverify.com/q/Q8F2KD91XA7M');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(app.backend.sent('POST', 'lookups').single.data, {
      'way': 'qr',
      'value': 'Q8F2KD91XA7M',
    });
    expect(find.text('Invalid Product'), findsWidgets);
    expect(find.text('MA-2026-000008'), whileReferenceShown(findsWidgets));
  });

  group('TC-STG-024 what the app never sends', () {
    test('the hidden-code way: 400, a validation error', () {
      final answer = stagingAnswer('lookup_hidden_code_400.json');
      final error = ErrorMapper.fromResponse(
        statusCode: answer['status'] as int,
        body: answer['body'],
      );
      expect(error, isA<ValidationException>());
      expect(error.requestId, 'req-staging');
    });

    test('letters in a serial: the server records it as not found (the '
        'app sends no serial)', () {
      final answer = stagingAnswer('lookup_serial_letters_200.json');
      final data =
          (answer['body'] as Map<String, dynamic>)['data']
              as Map<String, dynamic>;
      final result = LookupResultDto.fromJson(data).toEntity();
      expect(result.outcome, LookupOutcome.notFound);
    });
  });
}
