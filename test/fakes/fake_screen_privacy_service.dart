import 'package:ziska_verify/core/services/privacy/screen_privacy_service.dart';

/// Records whether the screen is protected, and every call in order.
class FakeScreenPrivacyService implements ScreenPrivacyService {
  bool protected = false;
  final List<String> calls = [];

  @override
  Future<void> protect() async {
    protected = true;
    calls.add('protect');
  }

  @override
  Future<void> release() async {
    protected = false;
    calls.add('release');
  }
}
