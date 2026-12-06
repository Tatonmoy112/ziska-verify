import 'package:ziska_verify/core/errors/result.dart';
import 'package:ziska_verify/core/pagination/cursor_page.dart';
import 'package:ziska_verify/core/pagination/page_request.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/domain/entities/scan_session.dart';

abstract interface class VerificationRepository {
  Future<Result<InputFormats>> getFormats();

  /// Checks one scanned QR value (`POST lookups`, `way: qr`).
  Future<Result<LookupResult>> lookup(String value);
  Future<Result<ScanResult>> scan(String value, String sessionId);
  Future<Result<void>> endSession(String id);
  Future<Result<ScanSessionSummary>> session(String id);
  Future<Result<CursorPage<ScanSessionSummary>>> sessions(
    SessionQuery query,
    PageRequest page,
  );
}
