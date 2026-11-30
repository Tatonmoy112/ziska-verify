import 'package:flutter/material.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';

/// How big a spinner is: in a pill, in a button, or on a page.
enum AppSpinnerSize {
  small(AppIconSize.spinnerSmall, 2),
  medium(AppIconSize.spinnerMedium, 2.5),
  large(AppIconSize.spinnerLarge, 3)
  ;

  const AppSpinnerSize(this.dimension, this.stroke);

  final double dimension;
  final double stroke;
}

/// Every spinner of the app (final.md §14.1, §19 N12): three sizes, navy
/// unless [color] says otherwise. The loader's ring is not a spinner.
class AppSpinner extends StatelessWidget {
  const AppSpinner({
    this.size = AppSpinnerSize.large,
    this.color = AppColors.primary,
    this.semanticsLabel,
    this.spinnerKey,
    super.key,
  });

  /// A page loading: the large spinner, centred, with one padding around.
  const factory AppSpinner.page({Key? spinnerKey, Key? key}) = _PageSpinner;

  final AppSpinnerSize size;
  final Color color;
  final String? semanticsLabel;

  /// The indicator's own key, for the tests that find it.
  final Key? spinnerKey;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size.dimension,
    child: CircularProgressIndicator(
      key: spinnerKey,
      strokeWidth: size.stroke,
      color: color,
      semanticsLabel: semanticsLabel,
    ),
  );
}

class _PageSpinner extends AppSpinner {
  const _PageSpinner({super.spinnerKey, super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.xl),
    child: Center(child: AppSpinner(spinnerKey: spinnerKey)),
  );
}
