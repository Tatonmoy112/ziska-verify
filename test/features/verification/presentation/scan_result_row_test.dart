import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/session_scan_row.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';

/// TC-UI-238 (docs/test-cases/15-ui.md): rows whose hidden code consumers
/// checked keep their gold frames apart, and line up with the plain rows
/// (final.md §19 N16; the user's phone screenshot of 2026-12-02).
void main() {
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
                for (final (serial, checked) in [
                  ('195001', true),
                  ('180001', true),
                  ('155001', false),
                ])
                  ScanResultRow(
                    key: Key('row.$serial'),
                    look: ResultLook.genuine,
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

  final frames = find.byKey(const Key('row.checked'));

  Finder icon(String serial) => find.descendant(
    of: find.byKey(Key('row.$serial')),
    matching: find.byType(Icon),
  );

  testWidgets('TC-UI-238 normal: each checked row has its gold frame', (
    tester,
  ) async {
    await pump(tester);
    expect(frames, findsNWidgets(2));
  });

  testWidgets('TC-UI-238 edge: two checked rows never touch', (tester) async {
    await pump(tester);
    final first = tester.getRect(frames.at(0));
    final second = tester.getRect(frames.at(1));
    expect(second.top - first.bottom, greaterThanOrEqualTo(AppSpacing.xs));
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('TC-UI-238 worst: a checked row lines up with a plain one '
        '(text ×$scale)', (tester) async {
      await pump(tester, textScale: scale);
      expect(
        tester.getTopLeft(icon('195001').first).dx,
        tester.getTopLeft(icon('155001').first).dx,
      );
      expect(
        tester.getTopLeft(find.text('195001')).dx,
        tester.getTopLeft(find.text('155001')).dx,
      );
      // The chevron too, on the right.
      expect(
        tester.getTopRight(icon('195001').last).dx,
        tester.getTopRight(icon('155001').last).dx,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
