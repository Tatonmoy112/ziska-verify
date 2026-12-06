import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/features/history/domain/entities/check.dart';
import 'package:ziska_verify/features/history/presentation/widgets/check_tile.dart';

import '../../ui/ui_helpers.dart';

/// TC-HIST-074 (docs/test-cases/06-history.md): a History row's distributor
/// keeps one line on the smallest phone at a large font, as every caption
/// of the row does (final.md §19 N19, N25). The row shows the name beside
/// a building icon, without the words "Distributed by", which only a
/// screen reader says (the user's choice of 2026-12-06, after the sweep
/// found "Distributed by Guangzhou Pharmaceutical Ltd" on two lines).
void main() {
  const name = 'Guangzhou Pharmaceutical Ltd';
  final check = CheckRecord(
    ref: 'MA-2026-000123',
    at: DateTime.utc(2026, 10, 28, 10, 2, 11),
    way: CheckWay.qr,
    result: CheckResult.valid,
    reasons: const [],
    official: 'Asha Rao',
    serial: '1000001',
    product: 'Paracetamol 500',
    batch: 'B-1042',
    city: 'Dhaka',
    distributor: name,
  );

  setUpAll(loadUiFonts);

  double height(WidgetTester tester, Finder text) =>
      tester.renderObject<RenderParagraph>(text).size.height;

  for (final lang in ['en', 'bn', 'zh']) {
    testWidgets('TC-HIST-074 a long name, 320 dp at 1.3x ($lang): one line', (
      tester,
    ) async {
      await pumpUi(
        tester,
        SingleChildScrollView(
          child: CheckTile(check: check, showsDistributor: true),
        ),
        size: const Size(320, 1200),
        textScale: 1.3,
        locale: Locale(lang),
      );

      final line = find.descendant(
        of: find.byKey(const Key('checkTile.distributor')),
        matching: find.textContaining(name),
      );
      expect(line, findsOneWidget);
      // One line: no taller than the city's caption above it.
      expect(
        height(tester, line),
        lessThanOrEqualTo(height(tester, find.text('Dhaka')) + 1),
      );
    });
  }
}
