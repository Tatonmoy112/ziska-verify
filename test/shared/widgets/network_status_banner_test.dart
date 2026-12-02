import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/core/services/connectivity/connectivity_service.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/widgets/network_status_banner.dart';

/// The link as the test says: changes when it says, and a first answer
/// that arrives only when it completes it.
class _SlowConnectivity implements ConnectivityService {
  final changes = StreamController<bool>.broadcast();
  final first = Completer<bool>();

  @override
  Future<bool> isOnline() => first.future;

  @override
  Stream<bool> get online => changes.stream;
}

/// TC-ERR-058 (docs/test-cases/10-errors-network.md): the offline banner
/// follows the latest news of the link; a first answer that comes after a
/// change is older than it, and changes nothing (production audit P-92).
void main() {
  const banner = Key('network.offline');

  Future<_SlowConnectivity> pump(WidgetTester tester) async {
    final link = _SlowConnectivity();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NetworkStatusShell(
          connectivity: link,
          child: const Scaffold(body: Text('page')),
        ),
      ),
    );
    return link;
  }

  testWidgets('TC-ERR-058 normal: offline at start, the banner after 1 s', (
    tester,
  ) async {
    final link = await pump(tester);
    link.first.complete(false);
    await tester.pump(const Duration(milliseconds: 1100));
    expect(find.byKey(banner), findsOneWidget);
  });

  testWidgets('TC-ERR-058 edge: offline heard, then a late "online" first '
      'answer: still offline', (tester) async {
    final link = await pump(tester);
    link.changes.add(false);
    await tester.pump();
    link.first.complete(true);
    await tester.pump(const Duration(milliseconds: 1100));
    expect(find.byKey(banner), findsOneWidget);
  });

  testWidgets('TC-ERR-058 worst: online heard, then a late "offline" first '
      'answer: no banner', (tester) async {
    final link = await pump(tester);
    link.changes.add(true);
    await tester.pump();
    link.first.complete(false);
    await tester.pump(const Duration(milliseconds: 1100));
    expect(find.byKey(banner), findsNothing);
  });
}
