import 'package:flutter/services.dart';
import 'package:ziska_verify/core/services/logging/logger_service.dart';
import 'package:ziska_verify/core/services/privacy/screen_privacy_service.dart';

/// [ScreenPrivacyService] over the app's own channel: `MainActivity.kt` on
/// Android, `AppDelegate.swift` on iOS. A phone that cannot do it (no
/// channel, a refusal) is logged by the error's type; the screen goes on.
class ChannelScreenPrivacyService implements ScreenPrivacyService {
  ChannelScreenPrivacyService(this._logger);

  static const channelName = 'ziska/screen_privacy';
  static const _channel = MethodChannel(channelName);

  final LoggerService _logger;

  @override
  Future<void> protect() => _call('protect');

  @override
  Future<void> release() => _call('release');

  Future<void> _call(String method) async {
    try {
      await _channel.invokeMethod<void>(method);
    } on Object catch (e) {
      _logger.warning('screen privacy $method failed: ${e.runtimeType}');
    }
  }
}
