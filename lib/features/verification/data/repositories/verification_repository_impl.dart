import 'dart:async';

import 'package:ziska_verify/core/errors/app_exception.dart';
import 'package:ziska_verify/core/errors/result.dart';
import 'package:ziska_verify/core/pagination/cursor_page.dart';
import 'package:ziska_verify/core/pagination/local_day_pages.dart';
import 'package:ziska_verify/core/pagination/page_request.dart';
import 'package:ziska_verify/core/services/session/session_service.dart';
import 'package:ziska_verify/core/services/session/session_state.dart';
import 'package:ziska_verify/features/verification/data/mappers/verification_mappers.dart';
import 'package:ziska_verify/features/verification/data/services/verification_api_service.dart';
import 'package:ziska_verify/features/verification/domain/entities/failure_reasons.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/domain/entities/scan_session.dart';
import 'package:ziska_verify/features/verification/domain/repositories/verification_repository.dart';

class VerificationRepositoryImpl implements VerificationRepository {
  VerificationRepositoryImpl(this._api, SessionService session) {
    // Formats belong to one login; a new login loads them again.
    _subscription = session.states.listen((state) {
      if (state is! SessionAuthenticated) _formats = null;
    });
  }

  final VerificationApiService _api;
  late final StreamSubscription<SessionState> _subscription;
  InputFormats? _formats;

  @override
  Future<Result<InputFormats>> getFormats() async {
    final cached = _formats;
    if (cached != null) return Success(cached);
    return guard(() async => _formats = (await _api.getFormats()).toEntity());
  }

  @override
  Future<Result<LookupResult>> lookup(LookupWay way, String value) => guard(
    () async => (await _api.lookup(way: way.wire, value: value)).toEntity(),
  );

  @override
  Future<Result<ScanResult>> scan(String value, String sessionId) =>
      guard(() async {
        final scan = await _api.scan(value, sessionId);
        if (scan.session.id != sessionId) {
          throw const InternalErrorException(
            reason: VerificationReason.sessionMismatch,
          );
        }
        return ScanResult(
          result: scan.result.toEntity(),
          repeat: scan.repeat,
          session: scan.session.toEntity(),
        );
      });

  @override
  Future<Result<void>> endSession(String id) =>
      guard(() => _api.endSession(id));
  @override
  Future<Result<ScanSessionSummary>> session(String id) =>
      guard(() async => (await _api.session(id)).toEntity());
  @override
  Future<Result<CursorPage<ScanSessionSummary>>> sessions(
    SessionQuery query,
    PageRequest page,
  ) => guard(() async {
    // Scanner sessions only: an old serial stack (`kind: serial`) is not
    // listed, as the app checks by QR code only (the user's decision of
    // 2026-12-06); its checks stay in History. A page that keeps nothing
    // is read through, with or without dates.
    //
    // The phone's days on the backend's UTC days (guide §4.5): the sessions
    // that started inside them. The list is newest first by the last scan:
    // a session last scanned before the first day also started before it.
    // Without dates every session is inside.
    return readLocalDayPages<ScanSessionSummary>(
      from: query.from,
      to: query.to,
      page: page,
      fetch: (from, to, page) async {
        final dto = await _api.sessions(
          query.copyWith(from: from, to: to),
          page,
        );
        return CursorPage(
          items: [
            for (final s in dto.sessions)
              if (s.toEntity() case final session
                  when session.kind != SessionKind.serial)
                session,
          ],
          nextCursor: dto.nextCursor,
        );
      },
      keptBy: (s) => s.startedAt,
      sortedBy: (s) => s.lastScanAt,
    );
  });

  Future<void> dispose() => _subscription.cancel();
}
