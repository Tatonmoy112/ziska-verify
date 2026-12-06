import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ziska_verify/core/utils/wire_value.dart';
import 'package:ziska_verify/features/verification/domain/entities/distributor.dart';

part 'lookup.freezed.dart';

/// The ways to look an item up: serial or QR (final.md §13.1;
/// backend D62: never the hidden code).
enum LookupWay {
  serial('serial'),
  qr('qr')
  ;

  const LookupWay(this.wire);

  /// The value sent as `way`.
  final String wire;
}

/// `data.result` (final.md §13.1). [unknown] is any value this app
/// does not know yet: it is never shown as valid (§13.1).
enum LookupOutcome implements WireValue {
  valid('valid'),
  warning('warning'),
  notFound('not_found'),
  unassigned('unassigned'),
  unknown('')
  ;

  const LookupOutcome(this.wire);
  @override
  final String wire;

  static LookupOutcome fromWire(String? wire) =>
      fromWireValue(values, wire, unknown);
}

/// `data.reasons` entries. [checkedBefore] is an older check's only: since
/// backend DEC-431 (D66) a genuine item is valid on every check, and the
/// app reads it only so such a check stays Genuine ([ResultLook]).
enum LookupReason implements WireValue {
  checkedBefore('checked_before'),
  recalled('recalled'),
  expired('expired'),
  damaged('damaged'),
  switchedOff('switched_off'),
  unknown('')
  ;

  const LookupReason(this.wire);
  @override
  final String wire;

  static LookupReason fromWire(String? wire) =>
      fromWireValue(values, wire, unknown);
}

/// One input format of the client (`GET formats`, final.md §13.1).
@freezed
abstract class CodeFormat with _$CodeFormat {
  const factory CodeFormat({required int length, required String characters}) =
      _CodeFormat;
}

@freezed
abstract class InputFormats with _$InputFormats {
  const factory InputFormats({
    required int serialMaxDigits,
    required CodeFormat qr,
  }) = _InputFormats;
}

@freezed
abstract class Product with _$Product {
  const factory Product({
    required String name,
    String? genericName,
    String? shortName,
    String? pictureUrl,
  }) = _Product;
}

@freezed
abstract class Batch with _$Batch {
  const factory Batch({
    required String number,

    /// `YYYY-MM-DD` dates, either can be `null`.
    DateTime? made,
    DateTime? expires,
  }) = _Batch;
}

@freezed
abstract class ItemDetails with _$ItemDetails {
  const factory ItemDetails({
    required String serial,

    /// The hidden code as the API sends it (`*****7K2`), never more than its
    /// last 3 characters: a longer value is cut by the app (production audit
    /// P-75).
    required String maskedCode,
    required Product product,
    required Batch batch,
  }) = _ItemDetails;
}

/// How the app shows a result: only Genuine or Invalid (the user's
/// decision of 2026-11-29, final.md §13.1). Genuine is the backend's
/// `valid`, or an older check whose only reason is `checked_before`;
/// everything else is Invalid: a warning with a real reason, not found,
/// not in a batch, a result the app does not know. Never Genuine by
/// default.
enum ResultLook {
  genuine,
  invalid
  ;

  static ResultLook of(LookupOutcome outcome, List<LookupReason> reasons) =>
      switch (outcome) {
        LookupOutcome.valid => genuine,
        LookupOutcome.warning
            when reasons.isNotEmpty &&
                reasons.every((r) => r == LookupReason.checkedBefore) =>
          genuine,
        _ => invalid,
      };
}

/// A lookup's answer (`POST lookups`).
@freezed
abstract class LookupResult with _$LookupResult {
  const factory LookupResult({
    /// The check's reference number, on every result.
    required String ref,
    required LookupOutcome outcome,
    required List<LookupReason> reasons,

    /// When this check was made. `null` in an answer of the test server
    /// before the change of the 2026-11-25 notice reaches it: shown with no
    /// time (the user's decision of 2026-11-30).
    DateTime? at,

    /// Where it was made, from the phone's network address; `null` when
    /// not known.
    String? city,
    ItemDetails? item,

    /// Whether consumers checked this code on the client's website; `null`
    /// when the answer does not say (final.md §19 N14).
    bool? consumerChecked,

    /// Who the client gave the item to; `null` when nobody, when the
    /// answer does not say (an older server, a result with no item), or
    /// when what it says is not of the documented shape (final.md §19 N25).
    Distributor? distributor,
  }) = _LookupResult;

  const LookupResult._();

  /// How it is shown: Genuine or Invalid.
  ResultLook get look => ResultLook.of(outcome, reasons);

  /// Genuine, and consumers checked its hidden code on the website: shown
  /// pale yellow wherever the result appears (final.md §19 N16).
  bool get checkedByConsumers =>
      look == ResultLook.genuine && consumerChecked == true;
}
