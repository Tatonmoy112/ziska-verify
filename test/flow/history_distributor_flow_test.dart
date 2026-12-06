import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

/// TC-HIST-072, -073 (docs/test-cases/06-history.md): a History row says
/// who held the item when it was checked, "Distributed by" and the name
/// (app API guide §5; backend D67, DEC-432; final.md §19 N25), in History
/// and in the report's check picker; never in the mock build, whose names
/// are the Postman examples' (the user's decision of 2026-12-06).
void main() {
  const line = 'Distributed by Dhaka Pharma Ltd';
  final distributor = find.byKey(const Key('checkTile.distributor'));

  // The Report Incident tile sits at the end of the Check tab.
  Future<void> openTile(FlowApp app, Key key) async {
    await app.tester.drag(
      find.byType(Scrollable).first,
      const Offset(0, -3000),
    );
    await app.tester.pumpAndSettle();
    await app.tap(find.byKey(key));
  }

  Map<String, Object?> check(String ref, Object? distributor) => {
    'ref': ref,
    'at': '2026-10-28T10:02:11Z',
    'way': 'qr',
    'result': 'valid',
    'reasons': <String>[],
    'serial': ref == 'MA-2026-000123' ? '1000001' : '1000002',
    'product': 'Paracetamol 500',
    'batch': 'B-1042',
    'official': 'Asha Rao',
    'distributor': distributor,
  };

  group('TC-HIST-072 the distributor on a History row', () {
    testWidgets('History: the name under the city', (tester) async {
      final app = await startApp(tester);
      await app.tap(tab('History'));

      expect(find.text(line), findsOneWidget);
      expect(distributor, findsOneWidget);
      // Under where it was checked.
      final city = find.byKey(const Key('checkTile.city'));
      expect(
        tester.getTopLeft(distributor).dy,
        greaterThan(tester.getTopLeft(city.first).dy),
      );
    });

    testWidgets('no line for a check nobody held', (tester) async {
      final app = await startApp(
        tester,
        overrides: {
          'GET checks': (_) => ok({
            'checks': [
              check('MA-2026-000123', 'Dhaka Pharma Ltd'),
              check('MA-2026-000124', null),
            ],
            'totals': null,
            'next_cursor': null,
          }),
        },
      );
      await app.tap(tab('History'));

      expect(find.byKey(const Key('checkTile.city')), findsNWidgets(2));
      expect(distributor, findsOneWidget);
      expect(find.text(line), findsOneWidget);
    });

    testWidgets("the report's check picker shows it too", (tester) async {
      final app = await startApp(tester);
      await openTile(app, const Key('verify.tool.report'));
      await app.tap(find.byKey(const Key('report.check')));
      expect(find.text('Choose a Check'), findsOneWidget);

      expect(find.text(line), findsOneWidget);
    });
  });

  group('TC-HIST-073 no distributor line in the mock build', () {
    testWidgets('History and the check picker', (tester) async {
      final app = await startApp(tester, showDistributor: false);
      await app.tap(tab('History'));
      // The row is there, with its city; the name is not.
      expect(find.byKey(const Key('checkTile.city')), findsWidgets);
      expect(distributor, findsNothing);

      await app.tap(tab('Check'));
      await openTile(app, const Key('verify.tool.report'));
      await app.tap(find.byKey(const Key('report.check')));
      expect(find.text('Choose a Check'), findsOneWidget);
      expect(distributor, findsNothing);
    });
  });
}
