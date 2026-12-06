import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ziska_verify/core/errors/app_exception.dart';
import 'package:ziska_verify/core/errors/result.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/domain/repositories/verification_repository.dart';
import 'package:ziska_verify/features/verification/domain/usecases/verification_usecases.dart';
import 'package:ziska_verify/features/verification/presentation/bloc/lookup_bloc.dart';

import '../domain/input_preparation_test.dart' show formats;

class _MockRepo extends Mock implements VerificationRepository {}

final _valid = LookupResult(
  ref: 'MA-1',
  outcome: LookupOutcome.valid,
  reasons: const [],
  at: DateTime.utc(2026, 11, 25, 3, 14),
);

const _qrBase = 'https://www.ziskaverify.com/q/';
const _qr = '${_qrBase}Q8F2KD91XA7M';

void main() {
  late _MockRepo repo;

  setUp(() {
    repo = _MockRepo();
    when(repo.getFormats).thenAnswer((_) async => const Success(formats));
  });

  LookupBloc build() => LookupBloc(
    getFormats: GetFormats(repo),
    lookupItem: LookupItem(repo),
    now: () => DateTime(2026, 11, 10),
  );

  blocTest<LookupBloc, LookupState>(
    'loads the formats once',
    build: build,
    act: (bloc) => bloc
      ..add(const FormatsRequested())
      ..add(const FormatsRequested()),
    verify: (bloc) {
      expect(bloc.state.formats, isNotNull);
      verify(repo.getFormats).called(1);
    },
  );

  blocTest<LookupBloc, LookupState>(
    'a QR of the wrong length is refused and never sent',
    build: build,
    act: (bloc) async {
      bloc.add(const FormatsRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const LookupRequested('${_qrBase}Q8F2KD'));
    },
    verify: (bloc) {
      expect(bloc.state.status, LookupStatus.refused);
      verifyNever(() => repo.lookup(any()));
    },
  );

  // TC-LOOK-012: One press, one check.
  blocTest<LookupBloc, LookupState>(
    'a second lookup while one is in flight is dropped',
    setUp: () {
      final gate = Completer<Result<LookupResult>>();
      when(() => repo.lookup(any())).thenAnswer((_) => gate.future);
      Future<void>.delayed(
        const Duration(milliseconds: 20),
        () => gate.complete(Success(_valid)),
      );
    },
    build: build,
    act: (bloc) async {
      bloc.add(const FormatsRequested());
      await Future<void>.delayed(Duration.zero);
      bloc
        ..add(const LookupRequested(_qr))
        ..add(const LookupRequested(_qr));
      await Future<void>.delayed(const Duration(milliseconds: 40));
    },
    verify: (bloc) {
      expect(bloc.state.status, LookupStatus.completed);
      expect(bloc.state.result!.ref, 'MA-1');
      verify(() => repo.lookup('Q8F2KD91XA7M')).called(1);
    },
  );

  group('what was checked (final.md Section 13.1.4)', () {
    setUp(
      () => when(
        () => repo.lookup(any()),
      ).thenAnswer((_) async => Success(_valid)),
    );

    blocTest<LookupBloc, LookupState>(
      'a scanned QR shows the value sent, not the link; its time is the '
      "answer's",
      build: build,
      act: (bloc) async {
        bloc.add(const FormatsRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const LookupRequested(_qr));
      },
      verify: (bloc) {
        expect(bloc.state.checked!.shown, 'Q8F2KD91XA7M');
        expect(bloc.state.result!.at, _valid.at);
      },
    );

    blocTest<LookupBloc, LookupState>(
      'cleared after the result is shown',
      build: build,
      act: (bloc) async {
        bloc.add(const FormatsRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const LookupRequested(_qr));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const LookupCleared());
      },
      verify: (bloc) {
        expect(bloc.state.checked, isNull);
        expect(bloc.state.result, isNull);
      },
    );
  });

  blocTest<LookupBloc, LookupState>(
    '429 keeps when the next lookup may be sent',
    setUp: () => when(() => repo.lookup(any())).thenAnswer(
      (_) async => const Err(
        Failure(RateLimitedException(retryAfter: Duration(seconds: 30))),
      ),
    ),
    build: build,
    act: (bloc) async {
      bloc.add(const FormatsRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const LookupRequested(_qr));
    },
    verify: (bloc) {
      expect(bloc.state.status, LookupStatus.failed);
      expect(bloc.state.retryAt, DateTime(2026, 11, 10, 0, 0, 30));
    },
  );
}
