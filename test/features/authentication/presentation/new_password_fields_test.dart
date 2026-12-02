import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/features/authentication/presentation/widgets/new_password_fields.dart';
import 'package:ziska_verify/features/authentication/presentation/widgets/password_rules.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';

/// TC-AUTH-124 (docs/test-cases/01-auth.md): the new password, its rules,
/// and the same again are one form, shared by Reset and Change password;
/// one place decides when it is ready (production audit P-78).
void main() {
  const mismatch = 'The passwords do not match';
  const newKey = Key('test.new');
  const repeatKey = Key('test.repeat');

  late TextEditingController password;
  late TextEditingController repeat;

  setUp(() {
    password = TextEditingController();
    repeat = TextEditingController();
  });

  tearDown(() {
    password.dispose();
    repeat.dispose();
  });

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => SingleChildScrollView(
            child: NewPasswordFields(
              password: password,
              repeat: repeat,
              passwordKey: newKey,
              repeatKey: repeatKey,
              onChanged: () => setState(() {}),
            ),
          ),
        ),
      ),
    ),
  );

  group('TC-AUTH-124 normal: a strong password typed twice', () {
    testWidgets('is ready, with no error', (tester) async {
      await pump(tester);
      await tester.enterText(find.byKey(newKey), 'abcd1234');
      await tester.enterText(find.byKey(repeatKey), 'abcd1234');
      await tester.pump();

      expect(NewPasswordFields.ready(password.text, repeat.text), isTrue);
      expect(find.text(mismatch), findsNothing);
    });
  });

  group('TC-AUTH-124 edge: while it is being typed', () {
    testWidgets('no mismatch error before the repeat is typed; the rules '
        'follow the new password', (tester) async {
      await pump(tester);
      await tester.enterText(find.byKey(newKey), 'abcd1234');
      await tester.pump();

      expect(find.text(mismatch), findsNothing);
      expect(find.byType(PasswordRules), findsOneWidget);
      final rules = tester.widget<PasswordRules>(find.byType(PasswordRules));
      expect(rules.check.isValid, isTrue);
      expect(NewPasswordFields.ready(password.text, repeat.text), isFalse);
    });
  });

  group('TC-AUTH-124 worst: never ready by mistake', () {
    testWidgets('a mismatch says so and is not ready', (tester) async {
      await pump(tester);
      await tester.enterText(find.byKey(newKey), 'abcd1234');
      await tester.enterText(find.byKey(repeatKey), 'abcd1235');
      await tester.pump();

      expect(find.text(mismatch), findsOneWidget);
      expect(NewPasswordFields.ready(password.text, repeat.text), isFalse);
    });

    test('a weak password typed twice is not ready', () {
      expect(NewPasswordFields.ready('abcd', 'abcd'), isFalse);
      expect(NewPasswordFields.ready('', ''), isFalse);
    });
  });
}
