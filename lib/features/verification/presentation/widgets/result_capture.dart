import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:ziska_verify/core/services/screenshot/screenshot_service.dart';
import 'package:ziska_verify/core/utils/display_time.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/widgets/app_message.dart';

/// A page that can save a picture of itself to the phone's gallery: the
/// whole of what [builder] draws, on the page's grey, not only what is on
/// screen (final.md §13.1, §19 N18).
class ResultCapture extends StatefulWidget {
  const ResultCapture({
    required this.screenshots,
    required this.name,
    required this.builder,
    super.key,
  });

  final ScreenshotService screenshots;

  /// The picture's name; the phone's date and time are added to it.
  final String name;

  /// Draws the page; `onScreenshot` saves it, and is `null` while a
  /// picture is being taken and saved (one at a time).
  final Widget Function(BuildContext context, VoidCallback? onScreenshot)
  builder;

  @override
  State<ResultCapture> createState() => _ResultCaptureState();
}

class _ResultCaptureState extends State<ResultCapture> {
  final GlobalKey _boundary = GlobalKey();
  bool _busy = false;

  Future<void> _save() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final at = clock.now();
    // The button goes first, so the picture never shows it.
    setState(() => _busy = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final png = await _picture(ratio);
      final saved = png == null
          ? ScreenshotSave.failed
          : await widget.screenshots.save(
              png,
              name: '${widget.name}-${DisplayTime.fileStamp(at)}',
            );
      messenger.showAppMessage(switch (saved) {
        ScreenshotSave.saved => l10n.screenshotSaved,
        ScreenshotSave.noAccess => l10n.screenshotNoAccess,
        ScreenshotSave.failed => l10n.screenshotFailed,
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The page as a PNG; `null` when it is gone or cannot be drawn.
  Future<Uint8List?> _picture(double ratio) async {
    final boundary = _boundary.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return null;
    final image = await boundary.toImage(pixelRatio: ratio);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    key: _boundary,
    child: ColoredBox(
      color: AppColors.surfaceMuted,
      child: widget.builder(context, _busy ? null : () => unawaited(_save())),
    ),
  );
}
