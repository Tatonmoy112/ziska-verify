import 'package:flutter/material.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/info_panel.dart';
import 'package:ziska_verify/shared/widgets/reference_text.dart';

/// An inline error under a form, with its reference: the danger
/// [InfoPanel], the same shape as every note (final.md §19 N12).
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({required this.message, this.requestId, super.key});

  final String message;
  final String? requestId;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: SizedBox(
        width: double.infinity,
        child: InfoPanel(
          tone: PanelTone.danger,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message,
                style: AppTypography.body.copyWith(color: AppColors.danger),
              ),
              ReferenceText(requestId),
            ],
          ),
        ),
      ),
    );
  }
}
