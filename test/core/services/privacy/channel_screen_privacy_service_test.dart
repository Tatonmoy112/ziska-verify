import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/services/privacy/channel_screen_privacy_service.dart';

import '../../../fakes/fake_logger_service.dart';

/// TC-SEC-046 (docs/test-cases/11-security.md): the screen privacy switch
/// reaches the phone over its channel, and a phone that cannot do it never
/// stops the screen (production audit P-66).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(ChannelScreenPrivacyService.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late FakeLoggerService logger;
  late ChannelScreenPrivacyService service;

  setUp(() {
    logger = FakeLoggerService();
    service = ChannelScreenPrivacyService(logger);
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('TC-SEC-046 normal: protect and release reach the phone', () async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return null;
    });

    await service.protect();
    await service.release();

    expect(calls, ['protect', 'release']);
    expect(logger.lines, isEmpty);
  });

  test('TC-SEC-046 edge: a phone without the channel is logged, not '
      'thrown', () async {
    // No handler: a MissingPluginException, as on a platform without it.
    await service.protect();

    expect(logger.lines, hasLength(1));
    expect(logger.lines.single, contains('MissingPluginException'));
  });

  test('TC-SEC-046 worst: a refusal is logged by its type, never its '
      'text', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: 'window', message: 'secret detail');
    });

    await service.release();

    expect(logger.lines, hasLength(1));
    expect(logger.lines.single, contains('PlatformException'));
    expect(logger.lines.single, isNot(contains('secret detail')));
  });
}
