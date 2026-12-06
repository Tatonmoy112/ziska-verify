import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/domain/entities/prepared_input.dart';
import 'package:ziska_verify/features/verification/domain/services/input_format_validator.dart';
import 'package:ziska_verify/features/verification/domain/services/qr_link_parser.dart';

/// Steps 2 to 4 of the lookup flow (final.md §13.1): take the value from a
/// scanned QR link and check it against the client's QR format. Items are
/// checked by QR code only (the user's decision of 2026-12-06).
class PrepareInput {
  const PrepareInput();

  static const _parser = QrLinkParser();
  static const _validator = InputFormatValidator();

  PreparedInput call(String raw, InputFormats formats) {
    final parsed = _parser.parse(raw);
    if (parsed == null) return const RefusedInput();
    // The QR value is sent as read (guide section 4): only the spaces
    // around it go; the format's characters decide whether it is valid.
    final value = parsed.trim();
    return _validator.accepts(value, formats.qr)
        ? ReadyInput(value)
        : const RefusedInput();
  }
}
