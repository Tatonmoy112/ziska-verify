import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';

/// Checks a QR value against the client's QR format from `GET formats`
/// (final.md §13.1). Nothing is hard-coded.
class InputFormatValidator {
  const InputFormatValidator();

  /// The API refuses longer values (app API guide §4.2).
  static const maxLength = 64;

  /// Whether [value] may be sent.
  bool accepts(String value, CodeFormat format) =>
      value.isNotEmpty &&
      value.length <= maxLength &&
      value.length == format.length &&
      value.split('').every((c) => _allowed(c, format.characters));

  /// One of the format's characters, or the lower case of one: a QR in
  /// lower case finds the same item, as the server reads it in capitals
  /// (guide §4, "Reading a QR"). One character for one, so a ligature such
  /// as "ﬆ" is not read as "ST".
  static bool _allowed(String c, String characters) {
    if (characters.contains(c)) return true;
    final upper = c.toUpperCase();
    return upper.length == 1 && characters.contains(upper);
  }
}
