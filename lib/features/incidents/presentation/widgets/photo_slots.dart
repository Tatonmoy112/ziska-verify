import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/features/incidents/domain/entities/report.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';

/// A report's photos at a glance: three places, one filled for each photo
/// it has (the user's decision of 2026-12-03, final.md §19 N24). The app
/// has only the count, never the pictures (FR-INC-06, guide §6), so a
/// place shows no image. Hidden from screen readers: the count's text
/// beside it says the same.
class PhotoSlots extends StatelessWidget {
  const PhotoSlots({required this.count, this.size = small, super.key});

  /// The photos the report has, 0 … [ReportRules.maxPhotos].
  final int count;

  /// One place's side.
  final double size;

  /// A place on a report's card.
  static const double small = 16;

  /// A place in a report opened in full, with an image in a filled one.
  static const double large = 56;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: size >= large ? AppSpacing.xs : AppSpacing.xxs,
      children: [
        for (var i = 0; i < ReportRules.maxPhotos; i++)
          _Slot(filled: i < count, size: size),
      ],
    ),
  );
}

class _Slot extends StatelessWidget {
  const _Slot({required this.filled, required this.size});

  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    key: Key(filled ? 'photoSlots.filled' : 'photoSlots.empty'),
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(
        // Navy for a photo; an outlined grey place for none.
        color: filled ? AppColors.primary : AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(size / 4),
        border: filled ? null : Border.all(color: AppColors.border),
      ),
      // A large filled place says what it holds; a small one is a dot.
      child: filled && size >= PhotoSlots.large
          ? const Icon(
              LucideIcons.image,
              size: AppIconSize.lg,
              color: AppColors.onPrimary,
            )
          : null,
    ),
  );
}
