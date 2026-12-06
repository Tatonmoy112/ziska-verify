import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:ziska_verify/core/navigation/route_names.dart';
import 'package:ziska_verify/core/services/launcher/launcher_service.dart';
import 'package:ziska_verify/core/services/picture/picture_image_service.dart';
import 'package:ziska_verify/core/services/screenshot/screenshot_service.dart';
import 'package:ziska_verify/core/utils/display_time.dart';
import 'package:ziska_verify/features/profile/domain/entities/profile.dart';
import 'package:ziska_verify/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:ziska_verify/features/verification/domain/entities/lookup.dart';
import 'package:ziska_verify/features/verification/presentation/models/result_view.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/checked_by_card.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/consumer_check_card.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/distributor_card.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/item_details_card.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/product_picture_card.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/result_capture.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/result_entry_cards.dart';
import 'package:ziska_verify/features/verification/presentation/widgets/verification_result_card.dart';
import 'package:ziska_verify/l10n/generated/app_localizations.dart';
import 'package:ziska_verify/shared/design_system/components/buttons/app_button.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_colors.dart';
import 'package:ziska_verify/shared/design_system/tokens/app_spacing.dart';
import 'package:ziska_verify/shared/widgets/app_message.dart';
import 'package:ziska_verify/shared/widgets/navy_app_bar.dart';

/// The lookup result (final.md §13.1, decisions 46, 47, 49),
/// shown unaltered from the backend. A genuine result: the top card, the
/// item's details, and its picture. A result without an item (`not_found`,
/// `unassigned`, unknown): the top card, what was entered, hints for
/// `not_found`, and Try again, Contact support, and Back to Check.
class LookupResultScreen extends StatelessWidget {
  const LookupResultScreen({
    required this.view,
    required this.pictures,
    required this.launcher,
    required this.screenshots,
    required this.onReport,
    this.canTypeSerial = false,
    this.showsDistributor = false,
    super.key,
  });

  /// The result, what was looked up, and where it started.
  final ResultView view;
  final PictureImageService pictures;
  final LauncherService launcher;

  /// Saves a picture of the page to the gallery (N18).
  final ScreenshotService screenshots;

  /// Opens New report, a page of the reports feature, for the check
  /// `checkRef`; wired by the router (final.md §9).
  final Future<void> Function(String checkRef) onReport;

  /// The Check tab has the serial card (`SHOW_SERIAL_FORM`): a scanned QR
  /// not found may be told to type its serial.
  final bool canTypeSerial;

  /// A real backend's build: the distributor the answer names is shown
  /// (`AppConfig.showDistributor`; never in the mock build, N25).
  final bool showsDistributor;

  @override
  Widget build(BuildContext context) {
    final fromList = view.origin == ResultOrigin.manyItems;
    final l10n = AppLocalizations.of(context);
    final result = view.result;
    // A Genuine item shows its details; every Invalid result what was
    // entered (the user's decision of 2026-11-29).
    final item = result.look == ResultLook.genuine ? result.item : null;
    final profile = context.select<ProfileCubit, Profile?>(
      (c) => c.state.profile,
    );
    final canReport = profile?.canReport ?? false;
    final hasSupport =
        profile?.supportEmail != null || profile?.supportPhone != null;

    return Scaffold(
      backgroundColor: AppColors.surfaceMuted,
      appBar: NavyAppBar(title: l10n.resultTitle),
      body: SafeArea(
        // The whole page is laid out, not only what is on screen, so its
        // picture holds all of it (N18); it is a handful of cards.
        child: SingleChildScrollView(
          key: const Key('result.list'),
          child: ResultCapture(
            screenshots: screenshots,
            name: 'TrackTrace-${result.ref}',
            builder: (context, onScreenshot) => Padding(
              padding: const EdgeInsets.all(AppSpacing.screen),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Who checked it: the logged-in official, from GET me (N18).
                  if (profile != null) ...[
                    CheckedByCard(
                      name: profile.name,
                      role: profile.role,
                      onScreenshot: onScreenshot,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  VerificationResultCard(result: result),
                  const SizedBox(height: AppSpacing.lg),
                  if (item != null) ...[
                    // Whether consumers checked it on the website (N14), above
                    // Product Details; only when the answer says.
                    if (result.consumerChecked case final checked?) ...[
                      ConsumerCheckCard(checked: checked),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    // Every field of every found item.
                    ItemDetailsCard(item: item),
                    const SizedBox(height: AppSpacing.lg),
                    ProductPictureCard(
                      pictureUrl: item.product.pictureUrl,
                      productName: item.product.name,
                      pictures: pictures,
                    ),
                  ] else ...[
                    EnteredCard(view: view),
                    // Typing hints only when nothing matched; an item not in a
                    // batch exists, and an unknown answer is not about typing.
                    if (result.outcome == LookupOutcome.notFound &&
                        HintsCard.hints(
                          l10n,
                          view.input.way,
                          view.formats,
                          canType: canTypeSerial,
                        ).isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      HintsCard(
                        way: view.input.way,
                        formats: view.formats,
                        canType: canTypeSerial,
                      ),
                    ],
                  ],
                  // Who the client gave it to, when a real backend says:
                  // under Product Image on a Genuine result, under what was
                  // entered on an Invalid one (N25).
                  if (result.distributor case final distributor?
                      when showsDistributor) ...[
                    const SizedBox(height: AppSpacing.lg),
                    DistributorCard(
                      distributor: distributor,
                      launcher: launcher,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  if (canReport) ...[
                    AppButton(
                      key: const Key('result.report'),
                      label: l10n.reportFromResult,
                      icon: LucideIcons.flag,
                      variant: AppButtonVariant.outlined,
                      // The report carries this check's reference (§13.5).
                      onPressed: () => onReport(result.ref),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  if (item != null)
                    AppButton(
                      label: fromList ? l10n.backToList : l10n.verifyAnother,
                      onPressed: () => context.pop(),
                    )
                  else ...[
                    // Back to where the lookup started: the Check form, the
                    // scanner, or the scanner-mode or stack list.
                    AppButton(
                      key: const Key('result.tryAgain'),
                      label: fromList ? l10n.backToList : l10n.tryAgainLookup,
                      icon: fromList ? LucideIcons.list : LucideIcons.rotateCcw,
                      onPressed: () => context.pop(),
                    ),
                    if (hasSupport) ...[
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        key: const Key('result.contactSupport'),
                        label: l10n.contactSupport,
                        icon: LucideIcons.headset,
                        variant: AppButtonVariant.outlined,
                        onPressed: () =>
                            unawaited(_contactSupport(context, profile!)),
                      ),
                    ],
                    // From scanner mode or a stack, Home would end the
                    // session or drop the stack's results: back to the list
                    // only.
                    if (!fromList) ...[
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        key: const Key('result.backToVerify'),
                        label: l10n.backToVerify,
                        variant: AppButtonVariant.outlined,
                        onPressed: () => context.goNamed(RouteNames.home),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Emails the client's support with the reference and what was entered
  /// (a serial or a QR value), or calls when only a phone is set. With no
  /// app for either, it says how to reach support (production audit P-82).
  Future<void> _contactSupport(BuildContext context, Profile profile) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final email = profile.supportEmail;
    if (email == null) {
      final phone = profile.supportPhone!;
      if (!await launcher.call(phone)) {
        messenger.showAppMessage(l10n.noPhoneApp(phone));
      }
      return;
    }
    final locale = Localizations.localeOf(context).toLanguageTag();
    final sent = await launcher.email(
      to: email,
      subject: l10n.supportEmailSubject(view.result.ref),
      body: l10n.supportEmailBody(
        view.result.ref,
        wayName(view.input.way, l10n),
        view.input.shown,
        switch (view.result.at) {
          final at? => DisplayTime.dateTime(at, locale),
          // No time from the server: none made up.
          null => '—',
        },
      ),
    );
    if (!sent) {
      messenger.showAppMessage(l10n.noMailApp(email));
    }
  }
}
