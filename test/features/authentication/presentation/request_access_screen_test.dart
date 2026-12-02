import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ziska_verify/core/errors/app_exception.dart';
import 'package:ziska_verify/core/errors/result.dart';
import 'package:ziska_verify/features/authentication/domain/entities/access_request.dart';
import 'package:ziska_verify/features/authentication/domain/repositories/access_request_repository.dart';
import 'package:ziska_verify/features/authentication/domain/usecases/access_request_usecases.dart';
import 'package:ziska_verify/features/authentication/presentation/bloc/request_access_cubit.dart';
import 'package:ziska_verify/features/authentication/presentation/screens/request_access_screen.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/widgets/retry_countdown.dart';

class _MockRequests extends Mock implements AccessRequestRepository {}

/// TC-AUTH-125 (docs/test-cases/01-auth.md): during a 429 wait only what
/// counts down is rebuilt each second, never the form (production audit
/// P-79).
void main() {
  late _MockRequests repo;
  late RequestAccessCubit cubit;

  setUp(() {
    repo = _MockRequests();
    when(repo.roles).thenAnswer(
      (_) async => const Success([RequestableRole(id: 7, name: 'Seller')]),
    );
    when(() => repo.sendCode(any())).thenAnswer(
      (_) async => const Err(
        Failure(RateLimitedException(retryAfter: Duration(seconds: 30))),
      ),
    );
    cubit = RequestAccessCubit(
      roles: GetRequestableRoles(repo),
      sendCode: SendAccessCode(repo),
      submit: SubmitAccessRequest(repo),
    );
  });

  tearDown(() => cubit.close());

  Future<void> waiting(WidgetTester tester) async {
    await cubit.load();
    await cubit.sendCode('person@example.com'); // 429: a 30 s wait
    expect(cubit.state.codeWaiting, isTrue);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider.value(
          value: cubit,
          child: const RequestAccessScreen(onContactOffice: null),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('TC-AUTH-125 normal: the form is not under a countdown', (
    tester,
  ) async {
    await waiting(tester);
    for (final key in ['access.name', 'access.password', 'access.email']) {
      expect(find.byKey(Key(key)), findsOneWidget, reason: key);
      expect(
        find.ancestor(
          of: find.byKey(Key(key)),
          matching: find.byType(RetryCountdown),
        ),
        findsNothing,
        reason: '$key is rebuilt every second',
      );
    }
  });

  testWidgets('TC-AUTH-125 edge: the banner and the code button still '
      'count down', (tester) async {
    await waiting(tester);
    expect(find.textContaining('Try again in'), findsWidgets);
    final send = find.ancestor(
      of: find.byKey(const Key('access.sendCode')),
      matching: find.byType(RetryCountdown),
    );
    expect(send, findsOneWidget);
    await tester.pump(const Duration(seconds: 31));
    expect(find.textContaining('Try again in'), findsNothing);
  });
}
