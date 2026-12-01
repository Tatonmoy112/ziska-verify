/// The hidden code as the app shows it: never more than its last 3
/// characters. The API already masks it (app API guide §4: `*****` and the
/// last 3, "The full hidden code is never sent"); the app cuts anything
/// longer to `*****` and the last 3, so a whole code sent by mistake never
/// reaches a screen, a screenshot or the recent apps (production audit
/// P-75). A value with 3 characters or fewer after its stars is shown as
/// sent, never completed (the user's request of 2026-11-29, kept by the
/// decision of 2026-12-01). Blank stays blank: no code row.
String maskHiddenCode(String code) {
  final text = code.trim();
  final rest = text.replaceFirst(RegExp(r'^\*+'), '').runes.toList();
  if (rest.length <= _shown) return text;
  return '*****${String.fromCharCodes(rest.sublist(rest.length - _shown))}';
}

/// How many of the code's last characters are shown.
const _shown = 3;
