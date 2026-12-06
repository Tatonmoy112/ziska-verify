import 'package:url_launcher/url_launcher.dart';
import 'package:ziska_verify/core/services/launcher/launcher_service.dart';

class UrlLauncherService implements LauncherService {
  const UrlLauncherService();

  @override
  Future<bool> email({
    required String to,
    String subject = '',
    String body = '',
  }) => _open(
    Uri(
      scheme: 'mailto',
      path: to,
      // `queryParameters` would encode spaces as `+`, which mail apps show.
      // None at all for an empty mail.
      query: subject.isEmpty && body.isEmpty
          ? null
          : 'subject=${Uri.encodeComponent(subject)}'
                '&body=${Uri.encodeComponent(body)}',
    ),
  );

  @override
  Future<bool> call(String phone) =>
      _open(Uri(scheme: 'tel', path: phone.replaceAll(' ', '')));

  @override
  Future<bool> whatsApp(String number) => _open(whatsAppChat(number));

  /// The chat with [number]: `https://wa.me/` and its digits, without `+`
  /// (guide §4.2). The only web link the app opens.
  static Uri whatsAppChat(String number) => Uri(
    scheme: 'https',
    host: 'wa.me',
    path: number.replaceAll(RegExp(r'\D'), ''),
  );

  Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      return false;
    }
  }
}
