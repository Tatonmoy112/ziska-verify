import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// The app bar of the History tab and of the screens opened above the tabs
/// (Result, Scanner mode, Serial stack, Report incident, My reports,
/// Session checks):
/// the navy gradient of the Check and Profile headers, white title and
/// icons, light status bar (final.md §14.1, decision N1). One row, so
/// the content keeps the room; the sign-in screens keep the tall
/// `GradientHeader` with its subtitle.
class NavyAppBar extends StatelessWidget implements PreferredSizeWidget {
  const NavyAppBar({
    required this.title,
    this.actions,
    this.back = true,
    super.key,
  });

  final String title;
  final List<Widget>? actions;

  /// False where back is blocked (the forced Change Password): no arrow.
  final bool back;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).appBarTheme.titleTextStyle;
    final font = MediaQuery.textScalerOf(context).scale(1);
    return AppBar(
      // One line, drawn smaller where it must; never cut (P-98). The bar
      // has one row's height, so above 1.3× the font the title cannot wrap
      // either: it is drawn smaller only as far as it must to fit, the one
      // place a large font shrinks (P-111, final.md §19 N19).
      title: font > OneLineText.largestOneLineFont + 0.001
          ? FittedBox(
              key: const Key('appBar.fitted'),
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(title),
            )
          : OneLineText(title),
      actions: actions,
      automaticallyImplyLeading: back,
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.onPrimary,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      titleTextStyle: titleStyle?.copyWith(color: AppColors.onPrimary),
      flexibleSpace: const DecoratedBox(
        decoration: BoxDecoration(gradient: AppColors.headerGradient),
      ),
    );
  }
}
