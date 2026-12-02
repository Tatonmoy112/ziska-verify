import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

/// Rebuilds every second with the seconds left until [until]; once it has
/// passed, builds with 0 (final.md §14.1). Used for `Retry-After` and
/// the resend-code wait.
class RetryCountdown extends StatefulWidget {
  const RetryCountdown({
    required this.until,
    required this.builder,
    super.key,
  });

  final DateTime? until;
  final Widget Function(BuildContext context, int secondsLeft) builder;

  @override
  State<RetryCountdown> createState() => _RetryCountdownState();
}

class _RetryCountdownState extends State<RetryCountdown> {
  Timer? _timer;

  int get _secondsLeft {
    final until = widget.until;
    if (until == null) return 0;
    final left = until.difference(clock.now()).inMilliseconds;
    return left <= 0 ? 0 : (left / 1000).ceil();
  }

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(RetryCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.until != widget.until) _start();
  }

  /// Wakes when the number shown next changes: at each whole second left,
  /// so 0 shows when the wait is over, not up to a second later. A timer
  /// that fires early, or late after the phone slept, just counts from the
  /// clock again (production audit P-93).
  void _start() {
    _timer?.cancel();
    final until = widget.until;
    if (until == null) return;
    final left = until.difference(clock.now()).inMilliseconds;
    if (left <= 0) return;
    final next = left % 1000;
    _timer = Timer(Duration(milliseconds: next == 0 ? 1000 : next), () {
      if (!mounted) return;
      setState(() {});
      _start();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _secondsLeft);
}
