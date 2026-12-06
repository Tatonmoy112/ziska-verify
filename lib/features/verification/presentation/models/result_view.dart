import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:ziska_verify/core/navigation/route_names.dart';
import 'package:ziska_verify/features/verification/domain/entities/checked_input.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';

/// Where a lookup started: where **Try again** returns (final.md
/// §13.1): the Check tab's camera, or Scanner Mode.
enum ResultOrigin { scanner, manyItems }

/// Everything the result screen shows, passed as the route's `extra`
/// (final.md §9, §13.1). Contains the QR value and the server's result.
class ResultView {
  const ResultView({
    required this.result,
    required this.input,
    required this.origin,
  });

  final LookupResult result;
  final CheckedInput input;
  final ResultOrigin origin;
}

/// Opens the result page for [view]. The result is the check feature's own
/// route, so its screens open it themselves (final.md §9; production audit
/// P-41); it ends when the page closes.
Future<void> openResult(BuildContext context, ResultView view) =>
    context.pushNamed<void>(RouteNames.lookupResult, extra: view);
