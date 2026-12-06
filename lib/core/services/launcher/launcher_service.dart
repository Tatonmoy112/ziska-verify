/// Opens the mail app, the dialler or a WhatsApp chat, and nothing else:
/// QR links and other links are never opened (final.md §12).
abstract interface class LauncherService {
  /// A new mail to [to]; with no [subject] and [body], an empty one.
  /// Returns `false` when no app can handle it.
  Future<bool> email({
    required String to,
    String subject = '',
    String body = '',
  });

  /// Returns `false` when no app can handle it.
  Future<bool> call(String phone);

  /// A WhatsApp chat with [number] (`+` and digits; guide §4.2, final.md
  /// §19 N25). Returns `false` when no app can handle it.
  Future<bool> whatsApp(String number);
}
