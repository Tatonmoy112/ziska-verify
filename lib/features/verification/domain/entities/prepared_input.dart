import 'package:freezed_annotation/freezed_annotation.dart';

part 'prepared_input.freezed.dart';

/// The QR value, ready to send, or refused: not a product code of this
/// client.
@freezed
sealed class PreparedInput with _$PreparedInput {
  const factory PreparedInput.ready(String value) = ReadyInput;

  const factory PreparedInput.refused() = RefusedInput;
}
