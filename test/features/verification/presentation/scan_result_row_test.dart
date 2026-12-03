import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/session_scan_row.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/verification_result_card.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';

/// TC-UI-238 and TC-UI-247 (docs/test-cases/15-ui.md): every row in a list
/// of results is framed in its colour (final.md §19 N16; the user's
/// decision of 2026-12-03): gold when consumers checked a Genuine item's
/// hidden code, green for any other Genuine result, red for an Invalid one,
/// checked or not. The frames keep apart and every row lines up (the
/// user's phone screenshot of 2026-12-02).
void main() {
  const rows = [
    ('195001', ResultLook.genuine, true),
    ('180001', ResultLook.genuine, true),
    ('155001', ResultLook.genuine, false),
    ('140001', ResultLook.invalid, true),
    ('130001', ResultLook.invalid, false),
  ];

  Future<void> pump(WidgetTester tester, {double textScale = 1}) =>
      tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(
            body: ListView(
              children: [
                for (final (serial, look, checked) in rows)
                  ScanResultRow(
                    key: Key('row.$serial'),
                    look: look,
                    title: serial,
                    product: 'Olakin 150 Tablet (1x30s) Com.',
                    checked: checked,
                    onTap: () {},
                  ),
              ],
            ),
          ),
        ),
      );

  final frames = find.byKey(const Key('row.frame'));

  Finder frameOf(String serial) => find.descendant(
    of: find.byKey(Key('row.$serial')),
    matching: find.byKey(const Key('row.frame')),
  );

  Color borderOf(WidgetTester tester, String serial) {
    final box = tester.widget<DecoratedBox>(frameOf(serial));
    return ((box.decoration as BoxDecoration).border! as Border).top.color;
  }

  Finder icon(String serial) => find.descendant(
    of: find.byKey(Key('row.$serial')),
    matching: find.byType(Icon),
  );

  testWidgets('TC-UI-247 normal: gold when checked, green when not, red '
      'when Invalid', (tester) async {
    await pump(tester);
    expect(frames, findsNWidgets(rows.length));
    expect(borderOf(tester, '195001'), AppColors.checkedBorder);
    expect(borderOf(tester, '155001'), AppColors.success);
    // Invalid is red, checked or not.
    expect(borderOf(tester, '140001'), AppColors.danger);
    expect(borderOf(tester, '130001'), AppColors.danger);
  });

  test('TC-UI-247 edge: one rule for the rows and the live card', () {
    expect(
      resultFrameColor(ResultLook.genuine, checked: true),
      AppColors.checkedBorder,
    );
    expect(
      resultFrameColor(ResultLook.genuine, checked: false),
      AppColors.success,
    );
    expect(
      resultFrameColor(ResultLook.invalid, checked: true),
      AppColors.danger,
    );
    expect(
      resultFrameColor(ResultLook.invalid, checked: false),
      AppColors.danger,
    );
  });

  testWidgets('TC-UI-238 edge: no two frames ever touch', (tester) async {
    await pump(tester);
    for (var i = 1; i < rows.length; i++) {
      final above = tester.getRect(frames.at(i - 1));
      final below = tester.getRect(frames.at(i));
      expect(below.top - above.bottom, greaterThanOrEqualTo(AppSpacing.xs));
    }
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('TC-UI-238 worst: every row lines up (text ×$scale)', (
      tester,
    ) async {
      await pump(tester, textScale: scale);
      for (final (serial, _, _) in rows.skip(1)) {
        expect(
          tester.getTopLeft(icon(serial).first).dx,
          tester.getTopLeft(icon('195001').first).dx,
          reason: serial,
        );
        expect(
          tester.getTopLeft(find.text(serial)).dx,
          tester.getTopLeft(find.text('195001')).dx,
          reason: serial,
        );
        // The chevron too, on the right.
        expect(
          tester.getTopRight(icon(serial).last).dx,
          tester.getTopRight(icon('195001').last).dx,
          reason: serial,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}
