/// Whether the app shows a check's reference number (`MA-2026-…`).
///
/// Off by the user's decision of 2026-12-03 (final.md §19 N20): no screen
/// shows it, on the result card, the "What You Entered" card, History's
/// and the check picker's rows, the Serial Stack's rows, My Reports, or
/// Report's linked check. Set [shown] to `true` to bring every place back.
///
/// The reference itself is still read, kept and sent: the support email
/// carries it, a report links its check by it (`check_ref`), a saved
/// screenshot is named by it, and History's search still accepts one.
abstract final class ReferenceDisplay {
  static const shown = false;
}
