/// Removes anything that looks like a secret before a line is written
/// (final.md §12; production audit P-68):
/// - bearer passes, and passes written without "Bearer" (`eyJ…`);
/// - JSON fields holding secrets or personal data;
/// - email addresses anywhere;
/// - a run of 6 or more digits standing alone: an emailed code, a serial
///   (up to 40 digits), a phone number.
///
/// What a reader needs stays: a request ID (hex or UUID), a check's
/// reference (`MA-2026-000123`), routes, statuses, dates, times and ports.
/// Digits joined to a letter, a digit or `-` are part of such a word, never
/// a secret on their own.
abstract final class LogRedactor {
  static final _patterns = <RegExp>[
    RegExp(
      '"(access_token|refresh_token|token|reset_token|password|old_password|'
      'new_password|code|phone_id|value|serial|email|challenge_id)"'
      r'\s*:\s*"[^"]*"',
      caseSensitive: false,
    ),
    RegExp(r'Bearer\s+[A-Za-z0-9\-_.~+/]+=*', caseSensitive: false),
    RegExp(r'\beyJ[\w-]+\.[\w-]+\.[\w-]*'),
    RegExp(r'[\w.+-]+@[\w-]+(?:\.[\w-]+)+'),
    RegExp(r'(?<![\w-])\d{6,}(?![\w-])'),
  ];

  static String redact(String input) {
    var out = input;
    for (final p in _patterns) {
      out = out.replaceAllMapped(p, (m) {
        final text = m.group(0)!;
        if (text.toLowerCase().startsWith('bearer')) return 'Bearer ***';
        final key = m.groupCount >= 1 ? m.group(1) : null;
        return key == null ? '***' : '"$key":"***"';
      });
    }
    return out;
  }
}
