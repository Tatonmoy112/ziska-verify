import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_icon_size.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_typography.dart';
import 'package:ziska_verify/shared/widgets/app_logo.dart';
import 'package:ziska_verify/shared/widgets/language_button.dart';
import 'package:ziska_verify/shared/widgets/one_line_text.dart';

/// One spacing round the error banner on every sign-in form (final.md
/// §19 N12): a small gap above it, and the same gap before the form's
/// button whether or not a banner shows.
abstract final class AuthSpacing {
  static const double bannerAbove = AppSpacing.sm;
  static const double beforeButton = AppSpacing.md;
}

/// The page of every logged-out screen: Login, Sign Up, Forgot and Reset
/// Password, Check Your Email (final.md §13.8, §19 N13): white, the
/// logo and the tagline, a headline [title] and its [subtitle], the page's
/// [children], and [AuthFooter] at the bottom. With [onBack], a back arrow
/// at the top left, beside the logo (it never moves the logo).
class AuthPage extends StatelessWidget {
  const AuthPage({
    required this.title,
    required this.subtitle,
    required this.children,
    this.onBack,
    this.versionInfo,
    super.key,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final VoidCallback? onBack;

  /// The installed app's version for the footer; none, no version line.
  final Future<({String version, String build})>? versionInfo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final back = onBack;
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.xl,
                AppSpacing.screen,
                0,
              ),
              sliver: SliverList.list(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Center(child: AppLogo()),
                      if (back != null)
                        // The arrow's icon lines up with the fields' edge.
                        Positioned(
                          left: -AppSpacing.sm,
                          top: -AppSpacing.xs,
                          child: IconButton(
                            onPressed: back,
                            icon: const Icon(LucideIcons.arrowLeft),
                            color: AppColors.textStrong,
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).backButtonTooltip,
                          ),
                        ),
                      // The language, on every logged-out screen (N17): at
                      // the right of the logo's row, at the fields' edge.
                      const Positioned(
                        right: 0,
                        top: -AppSpacing.xs,
                        child: LanguageButton(),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Center(
                    child: Text(
                      l10n.brandTagline,
                      style: AppTypography.caption.copyWith(letterSpacing: 2),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  // One line on every phone (P-107).
                  OneLineText(title, style: AppTypography.headline),
                  const SizedBox(height: AppSpacing.xs),
                  Text(subtitle, style: AppTypography.subtitle),
                  const SizedBox(height: AppSpacing.xl),
                  // One block, built whole: a message at its top stays
                  // there while the user is at its last button.
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: children,
                  ),
                ],
              ),
            ),
            // On a tall phone the footer rests at the bottom edge; on a
            // short one, at a large font or with the keyboard open, it
            // follows the page and scrolls with it.
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.xxl,
                  AppSpacing.screen,
                  AppSpacing.md,
                ),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: AuthFooter(versionInfo: versionInfo),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The bottom of Login and Sign Up: who may use the app, then the
/// copyright and the installed version, read out as one item.
class AuthFooter extends StatelessWidget {
  const AuthFooter({this.versionInfo, super.key});

  final Future<({String version, String build})>? versionInfo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final muted = AppTypography.caption.copyWith(color: AppColors.textMuted);
    return Column(
      key: const Key('login.footer'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              LucideIcons.lock,
              size: AppIconSize.xs,
              color: AppColors.textMuted,
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(child: Text(l10n.authorizedOnly, style: muted)),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        const Divider(height: 1, color: AppColors.border),
        const SizedBox(height: AppSpacing.md),
        FutureBuilder(
          future: versionInfo,
          builder: (context, snapshot) {
            final info = snapshot.data;
            final copyright = l10n.copyrightNotice('${clock.now().year}');
            final version = info == null
                ? null
                : l10n.appVersionShort(info.version, info.build);
            return Semantics(
              // The copyright ends with its own full stop.
              label: [copyright, ?version].join(' '),
              excludeSemantics: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    copyright,
                    key: const Key('login.copyright'),
                    textAlign: TextAlign.center,
                    style: muted,
                  ),
                  if (version != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      version,
                      key: const Key('login.version'),
                      textAlign: TextAlign.center,
                      style: muted,
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
