import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ziska_verify/core/pagination/cursor_page.dart';
import 'package:ziska_verify/core/utils/wire_value.dart';

part 'check.freezed.dart';

/// How a check was made (`way`, guide §5). [unknown] is a way this app
/// does not know yet, shown as "Other".
enum CheckWay implements WireValue {
  serial('serial'),
  qr('qr'),
  hiddenCode('hidden_code'),
  unknown('')
  ;

  const CheckWay(this.wire);
  @override
  final String wire;

  static CheckWay fromWire(String? wire) =>
      fromWireValue(values, wire, unknown);
}

/// A check's `result`. [unknown] is never shown as valid (final.md §13.1).
enum CheckResult implements WireValue {
  valid('valid'),
  warning('warning'),
  notFound('not_found'),
  unassigned('unassigned'),
  unknown('')
  ;

  const CheckResult(this.wire);
  @override
  final String wire;

  static CheckResult fromWire(String? wire) =>
      fromWireValue(values, wire, unknown);
}

/// A warning's `reasons` (guide §5). [unknown] is shown as a generic
/// reason. The same values as verification's `LookupReason`, which History
/// may not import (rule R4). [checkedBefore] is an older check's only:
/// since backend DEC-431 a genuine repeat is kept as valid, and the app
/// reads it only so such a check stays Genuine ([CheckLook]).
enum CheckReason implements WireValue {
  checkedBefore('checked_before'),
  recalled('recalled'),
  expired('expired'),
  damaged('damaged'),
  switchedOff('switched_off'),
  unknown('')
  ;

  const CheckReason(this.wire);
  @override
  final String wire;

  static CheckReason fromWire(String? wire) =>
      fromWireValue(values, wire, unknown);
}

/// How History shows a check: only Genuine or Invalid (the user's
/// decision of 2026-11-29, final.md §13.4), as the result screen does: the
/// same rule as verification's `ResultLook`, which History may not import
/// (rule R4). Genuine is `valid`, or a warning whose only reason is
/// `checked_before`; everything else is Invalid.
enum CheckLook {
  genuine,
  invalid
  ;

  static CheckLook of(CheckResult result, List<CheckReason> reasons) =>
      switch (result) {
        CheckResult.valid => genuine,
        CheckResult.warning
            when reasons.isNotEmpty &&
                reasons.every((r) => r == CheckReason.checkedBefore) =>
          genuine,
        _ => invalid,
      };
}

/// One check in History (final.md §13.4).
@freezed
abstract class CheckRecord with _$CheckRecord {
  const factory CheckRecord({
    required String ref,
    required DateTime at,
    required CheckWay way,
    required CheckResult result,

    /// Empty unless the result is `warning`.
    required List<CheckReason> reasons,

    /// Whoever made the check.
    required String official,

    /// `null` for `not_found`; [product] and [batch] also for `unassigned`.
    String? serial,
    String? product,
    String? batch,
    String? sessionId,

    /// Where the check was made (guide §5; backend DEC-431); `null` when
    /// not known.
    String? city,

    /// The name of the distributor who held the item when it was checked
    /// (guide §5; backend DEC-432; final.md N25); `null` when nobody did.
    String? distributor,
  }) = _CheckRecord;

  const CheckRecord._();

  /// How it is shown: Genuine or Invalid.
  CheckLook get look => CheckLook.of(result, reasons);
}

/// Counts of every check matching the filters (first page only).
@freezed
abstract class CheckTotals with _$CheckTotals {
  const factory CheckTotals({
    required int total,
    required int valid,
    required int warning,
    required int notFound,
    required int unassigned,
  }) = _CheckTotals;
}

/// The filters of `GET checks` (final.md §13.4).
@freezed
abstract class CheckQuery with _$CheckQuery {
  const factory CheckQuery({
    /// One result, as the backend's filter takes (Genuine is `valid`).
    CheckResult? result,

    /// History's Invalid: `warning`, `not_found` and `unassigned`
    /// together, read as one list by the repository (the user's decision
    /// of 2026-11-29); never sent as such.
    @Default(false) bool invalid,
    CheckWay? way,

    /// Calendar days, both included.
    DateTime? from,
    DateTime? to,

    /// A serial or a reference number.
    String? search,
    String? sessionId,
  }) = _CheckQuery;

  const CheckQuery._();

  bool get hasFilters =>
      picksResult || way != null || from != null || to != null;

  /// A result or a group of them is picked: Genuine or Invalid.
  bool get picksResult => result != null || invalid;

  /// The same query for every result.
  CheckQuery get anyResult => copyWith(result: null, invalid: false);

  /// The result chip this query picks: Genuine (`valid`), Invalid, or
  /// `null` for All (the user's decision of 2026-11-29). [withLook] is the
  /// other way; both live here so the chip and the list never disagree
  /// (production audit P-90).
  CheckLook? get look => invalid
      ? CheckLook.invalid
      : result == CheckResult.valid
      ? CheckLook.genuine
      : null;

  /// This query with the chip [look] picked; the other filters stay.
  CheckQuery withLook(CheckLook? look) => copyWith(
    result: look == CheckLook.genuine ? CheckResult.valid : null,
    invalid: look == CheckLook.invalid,
  );

  /// A filter from the filter sheet is set: the way or a day.
  bool get sheetFiltered => way != null || from != null || to != null;

  /// Reset: the sheet's filters go; the search, the chip and the session
  /// stay, and so does any field added later.
  CheckQuery get withoutSheetFilters =>
      copyWith(way: null, from: null, to: null);
}

/// A page of checks; [totals] only on the first page.
@freezed
abstract class CheckPage with _$CheckPage {
  const factory CheckPage({
    required CursorPage<CheckRecord> page,
    CheckTotals? totals,
  }) = _CheckPage;
}
