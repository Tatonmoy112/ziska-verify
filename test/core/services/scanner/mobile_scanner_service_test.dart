import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/services/scanner/mobile_scanner_service.dart';

/// TC-SEC-052 (docs/test-cases/11-security.md): the torch of a camera that
/// has not started does nothing, and never throws into the app (production
/// audit P-83). The plugin's controller is plain Dart until it starts, so
/// nothing reaches the phone here.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('TC-SEC-052 worst: the torch before the camera starts does nothing', () {
    final session = const MobileScannerService().createSession();
    return expectLater(session.toggleTorch(), completes);
  });

  test('TC-SEC-052 edge: pressed again, still nothing', () async {
    final session = const MobileScannerService().createSession();
    await session.toggleTorch();
    await expectLater(session.toggleTorch(), completes);
  });
}
