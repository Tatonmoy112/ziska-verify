/// Takes the QR value from a scanned QR link (final.md §13.1).
///
/// The QR holds the client's verification site address, then `/q/`, then
/// the value, for example `https://www.ziskaverify.com/q/Q8F2KD91XA7M`. The
/// address may end in the path of the client's verification page
/// (`https://www.ziska.com/verify/q/…`, backend DEC-430). Any host and path
/// are accepted: the backend guarantees every QR's link (production audit
/// P-67). The link is never opened (§12).
class QrLinkParser {
  const QrLinkParser();

  static const _marker = '/q/';

  /// Returns the part after the last `/q/`, or `null` when the scanned text
  /// is not a product QR link.
  String? parse(String scanned) {
    final text = scanned.trim();
    final at = text.lastIndexOf(_marker);
    if (at < 0) return null;
    var value = text.substring(at + _marker.length);
    // A query, fragment, or trailing slash is not part of the value.
    final end = value.indexOf(RegExp('[?#/]'));
    if (end >= 0) value = value.substring(0, end);
    return value.isEmpty ? null : value;
  }
}
