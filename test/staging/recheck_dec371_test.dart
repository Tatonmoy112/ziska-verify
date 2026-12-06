import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/errors/result.dart';
import 'package:ziska_verify/core/network/api_client.dart';
import 'package:ziska_verify/features/verification/data/repositories/verification_repository_impl.dart';
import 'package:ziska_verify/features/verification/data/services/verification_api_service.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';

import '../fakes/fake_session_service.dart';
import '../fakes/scripted_adapter.dart';
import '../fakes/staging_fixtures.dart';

/// The recheck against the backend plan `ProtectB-DOCS` at 5d96a91
/// (docs/staging-integration-2026-11-22.md): DEC-371 says every serial
/// "accepts leading zeros and is read without them", up to 40 characters.
/// The server's real answers, replayed offline (TC-STG-056). The app checks
/// by QR only (2026-12-06): it sends no serial, and reads any answer.
void main() {
  group('the repository on the real answers', () {
    late VerificationRepositoryImpl repository;
    late ScriptedAnswer next;
    setUp(() {
      final session = FakeSessionService();
      final dio = Dio(DioFactory.options('https://example.test/v1/clients/x/'))
        ..httpClientAdapter = ScriptedAdapter((_) async => next);
      repository = VerificationRepositoryImpl(
        DioVerificationApiService(ApiClient(dio)),
        session,
      );
      addTearDown(repository.dispose);
      addTearDown(session.dispose);
    });

    test('TC-STG-056 serial 0 and serial 1 padded to 41 characters are '
        'not found, never refused', () async {
      for (final (fixture, value) in [
        ('lookup_serial_zero_200.json', '0'),
        ('lookup_serial_padded41_200.json', '${'0' * 40}1'),
      ]) {
        next = stagingScripted(fixture);
        final result = await repository.lookup(value) as Success<LookupResult>;
        expect(result.value.outcome, LookupOutcome.notFound, reason: fixture);
      }
    });
  });
}
