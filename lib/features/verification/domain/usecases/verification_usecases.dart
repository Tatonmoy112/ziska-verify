import 'package:ziska_verify/core/errors/result.dart';
import 'package:ziska_verify/core/pagination/cursor_page.dart';
import 'package:ziska_verify/core/pagination/page_request.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/domain/entities/prepared_input.dart';
import 'package:ziska_verify/features/verification/domain/entities/scan_session.dart';
import 'package:ziska_verify/features/verification/domain/repositories/verification_repository.dart';

class GetFormats {
  const GetFormats(this._repository);
  final VerificationRepository _repository;

  Future<Result<InputFormats>> call() => _repository.getFormats();
}

class LookupItem {
  const LookupItem(this._repository);
  final VerificationRepository _repository;

  /// Sends a value `PrepareInput` accepted.
  Future<Result<LookupResult>> call(ReadyInput input) =>
      _repository.lookup(input.way, input.value);
}

/// One session of the official (`GET lookups/sessions/{id}`,
/// app API guide §4.5): the header of its checks.
class GetSession {
  const GetSession(this._repository);
  final VerificationRepository _repository;

  Future<Result<ScanSessionSummary>> call(String id) => _repository.session(id);
}

/// One read of scanner mode, inside its session (`POST lookups` with
/// `session_id`, app API guide §4.3). The value is sent as read.
class ScanItem {
  const ScanItem(this._repository);
  final VerificationRepository _repository;

  Future<Result<ScanResult>> call(String value, {required String sessionId}) =>
      _repository.scan(value, sessionId);
}

/// Ends a scanner session (`POST lookups/sessions/{id}/end`,
/// app API guide §4.4).
class EndSession {
  const EndSession(this._repository);
  final VerificationRepository _repository;

  Future<Result<void>> call(String id) => _repository.endSession(id);
}

/// One page of the official's sessions (`GET lookups/sessions`, app API
/// guide §4.5).
class GetSessions {
  const GetSessions(this._repository);
  final VerificationRepository _repository;

  Future<Result<CursorPage<ScanSessionSummary>>> call(
    SessionQuery query,
    PageRequest page,
  ) => _repository.sessions(query, page);
}
