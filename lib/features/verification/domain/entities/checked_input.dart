import 'package:freezed_annotation/freezed_annotation.dart';

part 'checked_input.freezed.dart';

/// The QR value shown with a result, as sent; the check's time is the
/// answer's own (`LookupResult.at`, backend DEC-431).
@freezed
abstract class CheckedInput with _$CheckedInput {
  /// A scanned QR value; hidden-code input is not supported.
  const factory CheckedInput({required String shown}) = _CheckedInput;
}
