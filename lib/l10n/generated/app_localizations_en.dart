// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Track & Trace';

  @override
  String get appSubtitle => 'Product Authenticity Check';

  @override
  String get splashTagline => 'Check genuine products instantly';

  @override
  String get brandTagline => 'TRACK · TRACE · CHECK';

  @override
  String get loginTitle => 'Login to Track & Trace';

  @override
  String get loginSubtitle =>
      'Enter your email and password to check products.';

  @override
  String get emailLabel => 'Email';

  @override
  String get emailHint => 'name@example.com';

  @override
  String get passwordLabel => 'Password';

  @override
  String get showPassword => 'Show Password';

  @override
  String get hidePassword => 'Hide Password';

  @override
  String get forgotPassword => 'Forgot Password?';

  @override
  String get loginButton => 'Login Securely';

  @override
  String get noAccountDivider => 'NO ACCOUNT?';

  @override
  String get noAccountQuestion => 'Don\'t have an account?';

  @override
  String get requestAccessButton => 'Sign Up';

  @override
  String get authorizedOnly => 'Only authorized users can access this system';

  @override
  String get loginFailed => 'Email or password is incorrect.';

  @override
  String get fieldRequired => 'Required';

  @override
  String get emailInvalid => 'Enter a valid email address';

  @override
  String get verifyCodeTitle => 'Check Your Email';

  @override
  String verifyCodeSubtitle(String email) {
    return 'We sent a 6-digit code to $email. Enter it to trust this phone.';
  }

  @override
  String get codeLabel => 'Code from the Email';

  @override
  String get verifyButton => 'Continue';

  @override
  String get codeWrong =>
      'The code is wrong or has expired. Check the latest email, or send the code again.';

  @override
  String get resendCode => 'Send the Code Again';

  @override
  String resendIn(int seconds) {
    return 'Send Again in $seconds s';
  }

  @override
  String get codeResent => 'A new code was sent.';

  @override
  String get resendLimitReached => 'No more codes can be sent. Log in again.';

  @override
  String get backToLogin => 'Back to Login';

  @override
  String get changePasswordTitle => 'Set a New Password';

  @override
  String get changePasswordForcedSubtitle =>
      'Your password was set by someone else. Choose your own password to continue.';

  @override
  String get changePasswordSubtitle =>
      'Choose a new password. Your other phones will be logged out.';

  @override
  String get currentPasswordLabel => 'Current Password';

  @override
  String get newPasswordLabel => 'New Password';

  @override
  String get confirmPasswordLabel => 'Repeat New Password';

  @override
  String get passwordsDoNotMatch => 'The passwords do not match';

  @override
  String get passwordsMatch => 'Passwords match';

  @override
  String get changePasswordButton => 'Save Password';

  @override
  String get currentPasswordWrong => 'The current password is incorrect.';

  @override
  String get passwordChanged => 'Your password was changed.';

  @override
  String get logout => 'Log Out';

  @override
  String get ruleLength => '8 characters or more';

  @override
  String get ruleLetter => 'a letter';

  @override
  String get ruleNumber => 'a number';

  @override
  String get ruleNoControl => 'no tabs or line breaks';

  @override
  String get passwordRuleBroken =>
      'The password does not meet the rules above.';

  @override
  String get forgotTitle => 'Forgot Password';

  @override
  String get forgotSubtitle =>
      'Enter your email. If it has an account, we will send a 6-digit code.';

  @override
  String get sendCodeButton => 'Send Code';

  @override
  String get forgotSent => 'If the address has an account, a code was sent.';

  @override
  String get resetTitle => 'Reset Password';

  @override
  String get resetCodeWrong =>
      'The code is wrong or has expired. Ask for a new code.';

  @override
  String get resetNewCode => 'Send a New Code';

  @override
  String resetSubtitle(String email) {
    return 'If $email has an account, a code was sent to it. Enter the code and choose a new password.';
  }

  @override
  String get resetButton => 'Reset Password';

  @override
  String get resetDone =>
      'Password changed. Log in with your new password; every phone needs the emailed code at its next login.';

  @override
  String get requestAccessTitle => 'Sign Up to Track & Trace';

  @override
  String get requestAccessSubtitle =>
      'Ask for an account. Your office checks the request and emails you its answer.';

  @override
  String noPhoneApp(String phone) {
    return 'No phone app found. Call $phone.';
  }

  @override
  String noMailApp(String email) {
    return 'No email app found. Write to $email.';
  }

  @override
  String get welcomeBack => 'Welcome back,';

  @override
  String get loadingProfile => 'Loading your profile…';

  @override
  String get retry => 'Try Again';

  @override
  String get errorNetwork => 'No connection. Check the internet and try again.';

  @override
  String errorRateLimited(int seconds) {
    return 'Too many attempts. Try again in $seconds s.';
  }

  @override
  String get errorPreparing => 'The app is being prepared. Try again later.';

  @override
  String get errorUnavailable => 'The service is busy. Try again shortly.';

  @override
  String get errorNotAvailable => 'Not available.';

  @override
  String get errorGeneral => 'Something went wrong. Try again.';

  @override
  String reference(String id) {
    return 'Reference: $id';
  }

  @override
  String get tabVerify => 'Check';

  @override
  String get tabHistory => 'History';

  @override
  String get tabProfile => 'Profile';

  @override
  String get noFeaturesTitle => 'No Features Yet';

  @override
  String get noFeaturesBody =>
      'Your role does not allow any features yet. Contact your office.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get organisationLabel => 'Organization';

  @override
  String get roleLabel => 'Role';

  @override
  String get permissionsSection => 'What You Can Do';

  @override
  String get permissionLookup => 'Check One Item';

  @override
  String get permissionBulkLookup => 'Check Many Items';

  @override
  String get permissionHistory => 'Own History';

  @override
  String get permissionReport => 'Report Incidents';

  @override
  String get permissionsNone => 'None. Ask your office.';

  @override
  String get accountSection => 'Account';

  @override
  String get statChecks => 'Checks';

  @override
  String get statsFailed => 'Your counts couldn\'t load.';

  @override
  String get changePasswordRow => 'Change Password';

  @override
  String get languageRow => 'Language';

  @override
  String get languageTitle => 'App Language';

  @override
  String get supportContactRow => 'Support Contact';

  @override
  String get supportNotSet => 'Not set by your office';

  @override
  String get appVersionRow => 'App Version';

  @override
  String appVersionValue(String version, String build) {
    return 'v$version · build $build';
  }

  @override
  String get logoutConfirmTitle => 'Log Out?';

  @override
  String get logoutConfirmBody =>
      'This phone stays trusted, so the next login needs no emailed code.';

  @override
  String get cancel => 'Cancel';

  @override
  String get verifyItemTitle => 'Check Authenticity';

  @override
  String get waySerial => 'Serial';

  @override
  String get wayHiddenCode => 'Hidden Code';

  @override
  String get wayQr => 'QR Code';

  @override
  String get wayOther => 'Other';

  @override
  String serialHint(int digits) {
    return 'Up to $digits digits';
  }

  @override
  String get verifyButtonLookup => 'Check';

  @override
  String get clear => 'Clear';

  @override
  String get scanFrameHint => 'Place the QR code inside the frame';

  @override
  String get scanLooking => 'Looking for a QR code · hold steady';

  @override
  String get inputEmpty => 'Enter a value first';

  @override
  String inputWrongSerial(int digits) {
    return 'A serial has digits only, up to $digits digits.';
  }

  @override
  String get notProductQr =>
      'This QR code is not a product code of this company.';

  @override
  String get formatsFailed => 'Could not load the code formats.';

  @override
  String get lookupNetworkError =>
      'Unable to check. Check the connection and try again.';

  @override
  String get lookupAnswerLost =>
      'The answer was lost. This check may already be recorded; checking again counts as another check.';

  @override
  String get verifying => 'Checking…';

  @override
  String get toolsTitle => 'More';

  @override
  String get toolReport => 'Report Incident';

  @override
  String get toolMyReports => 'My Reports';

  @override
  String get scannerPermissionDenied =>
      'Camera access is off. Allow it in Settings to scan QR codes.';

  @override
  String get scannerUnsupported =>
      'This phone cannot scan QR codes. Type the serial instead.';

  @override
  String get scannerFailed => 'The camera could not start.';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get torch => 'Torch';

  @override
  String get resultTitle => 'Check Result';

  @override
  String get whoCheckedLabel => 'Checked By';

  @override
  String checkedBySemantics(String name, String role) {
    return 'Checked by $name, $role';
  }

  @override
  String get saveScreenshot => 'Save Screenshot';

  @override
  String get screenshotSaved => 'Saved to gallery.';

  @override
  String get screenshotNoAccess =>
      'Allow access to photos in Settings to save screenshots.';

  @override
  String get screenshotFailed => 'Could not save the screenshot. Try again.';

  @override
  String get resultValidTitle => 'Genuine Product';

  @override
  String get referenceNumber => 'Reference Number';

  @override
  String get productLabel => 'Product';

  @override
  String get genericLabel => 'Generic Name';

  @override
  String get shortNameLabel => 'Short Name';

  @override
  String get serialLabel => 'Serial';

  @override
  String get codeLabel2 => 'Hidden Code';

  @override
  String get batchLabel => 'Batch';

  @override
  String get madeLabel => 'Made';

  @override
  String get expiresLabel => 'Expires';

  @override
  String get verifyAnother => 'Check Another Item';

  @override
  String get copied => 'Copied';

  @override
  String get copyReference => 'Copy Reference Number';

  @override
  String get removeItem => 'Remove';

  @override
  String get clearSearch => 'Clear the search';

  @override
  String get historySearchHint => 'Serial or reference';

  @override
  String get historyFilters => 'Filters';

  @override
  String get historyApply => 'Apply';

  @override
  String get historyReset => 'Reset';

  @override
  String get historyWay => 'Way';

  @override
  String get historyDates => 'Dates';

  @override
  String get historyAny => 'Any';

  @override
  String get historyPickDates => 'Choose Dates';

  @override
  String get historyEmptyTitle => 'No Checks';

  @override
  String historySession(String id) {
    return 'Session $id';
  }

  @override
  String historyCheckedBy(String name) {
    return 'Checked by $name';
  }

  @override
  String historyDistributedBy(String name) {
    return 'Distributed by $name';
  }

  @override
  String get historyEmptyBody => 'No check matches these filters.';

  @override
  String get historyNoChecksYet =>
      'Your checks appear here after your first check.';

  @override
  String get historySearchRefusedTitle => 'Not a Serial or a Reference Number';

  @override
  String get historySearchRefusedBody =>
      'Type a whole serial (digits only) or a whole reference number, such as MA-2026-000123.';

  @override
  String get historyAll => 'All';

  @override
  String get historyToday => 'Today';

  @override
  String get historyYesterday => 'Yesterday';

  @override
  String get historyItemTitle => 'Item';

  @override
  String get historyTrackingLog => 'Tracking Log';

  @override
  String historyCheckCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count checks',
      one: '1 check',
    );
    return '$_temp0';
  }

  @override
  String historyTracking(String serial) {
    return 'Your Checks of Serial $serial';
  }

  @override
  String get pickRetailUser => 'Choose a Retail User';

  @override
  String get pickRetailUserHint => 'Name or email';

  @override
  String get pickRetailUserEmpty => 'No retail user found';

  @override
  String get reportTitle => 'Report Incident';

  @override
  String get reportWhenNotNeeded =>
      'No report is needed for a warning: a recalled, expired, damaged, or switched-off item is already sent to your office by the lookup. Report what a lookup cannot see, such as a fake-looking label or a torn seal.';

  @override
  String get reportNoteLabel => 'What Did You Find?';

  @override
  String get reportNoteHint => 'Describe the problem';

  @override
  String get reportCheckLabel => 'Check';

  @override
  String get reportCheckLinked => 'Linked to this report';

  @override
  String get reportRetailUserLabel => 'Retail User';

  @override
  String get reportChooseRetailUser => 'Choose a Retail User';

  @override
  String get reportChooseCheck => 'Link One of Your Checks';

  @override
  String get optionalNote => '(optional)';

  @override
  String get pickCheck => 'Choose a Check';

  @override
  String get reportPhotosLabel => 'Photos';

  @override
  String get reportPhotosHint =>
      'Up to 3 photos. Location and other details in the photo are removed.';

  @override
  String get reportAddPhoto => 'Add Photo';

  @override
  String get reportCamera => 'Take a Photo';

  @override
  String get reportGallery => 'Choose from Gallery';

  @override
  String get reportFile => 'File Report';

  @override
  String reportFiled(int id) {
    return 'Report $id filed.';
  }

  @override
  String get reportPhotoFailedRetry => 'Not sent.';

  @override
  String reportPhotoCount(int count, int max) {
    return '$count of $max';
  }

  @override
  String get reportPhotoRefused => 'This photo was refused.';

  @override
  String get reportPhotoConflict =>
      'No more photos: the report has 3, or its hour is over.';

  @override
  String get reportLeaveTitle => 'Photos Not Sent';

  @override
  String get reportLeaveBody =>
      'Some photos are still sending or can be sent again. If you leave, they are not sent.';

  @override
  String get reportDiscardTitle => 'Leave This Report?';

  @override
  String get reportDiscardBody =>
      'What you entered here is not kept: the note, photos, and choices.';

  @override
  String get reportStay => 'Stay';

  @override
  String get reportLeave => 'Leave';

  @override
  String reportPhotoSent(int n) {
    return 'Photo $n';
  }

  @override
  String get reportPhotoWaiting => 'Sent when the report is filed.';

  @override
  String get reportPhotoQueued => 'Waiting to be sent.';

  @override
  String get reportPhotoSending => 'Sending…';

  @override
  String reportPhotoSentLine(int n) {
    return 'Sent as photo $n of the report.';
  }

  @override
  String get reportSendAgain => 'Send Again';

  @override
  String get reportPhotoTooLarge =>
      'This photo is too large even after shrinking.';

  @override
  String get reportPhotoUnreadable =>
      'This photo could not be read. Try another.';

  @override
  String get reportCameraDenied =>
      'Camera access is off. Allow it in Settings to take a photo.';

  @override
  String get reportGalleryDenied =>
      'Photo access is off. Allow it in Settings to add a photo.';

  @override
  String get reportPhotoWindowOver =>
      'Photos can be added only within an hour of the report.';

  @override
  String get reportDone => 'Done';

  @override
  String get reportUnconfirmed =>
      'The connection dropped. The report may have been filed: check My reports before filing it again.';

  @override
  String get reportCheckMyReports => 'Check My Reports';

  @override
  String get myReportsTitle => 'My Reports';

  @override
  String get myReportsEmpty => 'You have not filed any report yet.';

  @override
  String get myReportsEmptyBody =>
      'Reports you file appear here. Use New report to file one.';

  @override
  String myReportsReportTitle(int id) {
    return 'Report $id';
  }

  @override
  String get myReportsCheckLinked => 'Check Linked';

  @override
  String get myReportsPhotosClosed => 'Photos cannot be opened in the app.';

  @override
  String myReportsPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
      zero: 'No photos',
    );
    return '$_temp0';
  }

  @override
  String get newReport => 'New Report';

  @override
  String get reportFromResult => 'Report Incident';

  @override
  String get pictureTitle => 'Product Image';

  @override
  String get pictureNone => 'No picture for this product';

  @override
  String get pictureFailed => 'The picture could not be loaded';

  @override
  String pictureOf(String name) {
    return 'Picture of $name';
  }

  @override
  String get pictureOpenHint => 'Opens the picture full screen';

  @override
  String get close => 'Close';

  @override
  String get detailsProductTitle => 'Product Details';

  @override
  String get enteredTitle => 'What You Entered';

  @override
  String get resultRowLabel => 'Result';

  @override
  String get hintsTitle => 'Hints';

  @override
  String get hintScanQr => 'Scan the QR code instead of typing.';

  @override
  String get hintTypeSerial => 'Type the serial printed on the pack instead.';

  @override
  String get tryAgainLookup => 'Try Again';

  @override
  String get contactSupport => 'Contact Support';

  @override
  String get backToVerify => 'Back to Check';

  @override
  String get backToList => 'Back to the List';

  @override
  String supportEmailSubject(String ref) {
    return 'Item not found: $ref';
  }

  @override
  String supportEmailBody(String ref, String way, String value, String time) {
    return 'Reference: $ref\n$way: $value\nChecked at: $time';
  }

  @override
  String get verifyingTitle => 'Checking the Item…';

  @override
  String get verifyingBody =>
      'Checked against the company\'s records. This usually takes under a second.';

  @override
  String get stepCodeFormat => 'Code Format';

  @override
  String get stepItemRecord => 'Item Record';

  @override
  String get stepDone => 'done';

  @override
  String get stepWaiting => 'waiting';

  @override
  String get accessPending =>
      'Your request was sent. You will get an email when it is answered.';

  @override
  String get accessWrongCode =>
      'The code is wrong or expired. Request a new code if needed.';

  @override
  String get accessTryLater =>
      'Try again later. Get a new code before you send the request again.';

  @override
  String get accessRoleUnavailable =>
      'This role is no longer available. Choose another role.';

  @override
  String get accessNoRoles => 'Ask the office for an account.';

  @override
  String get accessContactOffice => 'Contact the Office';

  @override
  String get accessName => 'Name';

  @override
  String get accessRole => 'Role';

  @override
  String get accessRoleHint => 'Choose a role';

  @override
  String get accessPassword => 'Choose a Password';

  @override
  String get accessShowPassword => 'Show Password';

  @override
  String get accessHidePassword => 'Hide Password';

  @override
  String get accessEmail => 'Email';

  @override
  String get accessCode => 'Code from the Email';

  @override
  String get accessResend => 'Send a New Code';

  @override
  String get accessSendCode => 'Send Code';

  @override
  String get accessCodeSent => 'A code was sent to the address.';

  @override
  String get accessSubmit => 'Sign Up';

  @override
  String get scannerModeTitle => 'Scanner Mode';

  @override
  String get serialStackTitle => 'Serial Stack';

  @override
  String get serialStackHint =>
      'Type or paste up to 50 serials, separated by spaces, commas, or new lines. Repeated serials are checked once.';

  @override
  String get serialStackLimit =>
      'Enter 1 to 50 different serials. Submit another stack for additional items.';

  @override
  String get serialStackUncertain =>
      'The answer was lost. These checks may already be recorded. Retrying may record them again.';

  @override
  String get serialStackNotSent =>
      'No connection. Nothing was sent; send the stack again when you are online.';

  @override
  String serialStackBadSerial(int position, String value, int digits) {
    return 'Serial $position ($value) is not a serial: digits only, up to $digits digits.';
  }

  @override
  String serialStackCount(int count) {
    return '$count of 50 serials';
  }

  @override
  String serialStackCountRepeats(int count, int repeats) {
    return '$count of 50 serials · $repeats repeated, sent once';
  }

  @override
  String get serialStackRecorded =>
      'These checks were recorded, but their answer could not be shown. See them in History → Sessions. Do not send the same stack again.';

  @override
  String get serialStackRetry => 'Send the Same Stack Again';

  @override
  String get serialStackResendTitle => 'Send the Stack Again?';

  @override
  String get serialStackResendBody =>
      'The answer was lost, so these serials may already be recorded. Sending them again checks each one again. To look first, open History, then Sessions: a recorded stack shows there with its count.';

  @override
  String get serialStackResendConfirm => 'Send Again';

  @override
  String get serialStackSubmit => 'Check Serials';

  @override
  String get serialStackNew => 'Start Another Stack';

  @override
  String get serialStackHistory => 'View This Session\'s Checks';

  @override
  String get sessionScanned => 'Scanned';

  @override
  String get sessionLeft => 'Remaining';

  @override
  String get sessionScanAgain => 'Scan Again';

  @override
  String get sessionNoConnection => 'No connection, scan again.';

  @override
  String get sessionBusy =>
      'The service is busy. Nothing was recorded; scan again.';

  @override
  String get sessionRestarted => 'A new session started.';

  @override
  String get sessionRenewed =>
      'A new session started: the last one was full, or closed after 15 minutes without a scan.';

  @override
  String get sessionRenewedHistory =>
      'A new session started: the last one was full, or closed after 15 minutes without a scan. Its products are in History, then Sessions.';

  @override
  String get sessionsTitle => 'Sessions';

  @override
  String get sessionsMore => 'Load More';

  @override
  String get sessionsAll => 'All';

  @override
  String get sessionsOpen => 'Open';

  @override
  String get sessionsEnded => 'Ended';

  @override
  String get sessionsDates => 'Choose Dates';

  @override
  String get sessionsLastSevenDays => 'Showing the last 7 days';

  @override
  String get sessionsEmpty => 'No sessions found.';

  @override
  String get historyChecksView => 'Checks';

  @override
  String get sessionsStarted => 'Started';

  @override
  String get sessionsLastScan => 'Last Scan';

  @override
  String get sessionChecksTitle => 'Session Checks';

  @override
  String get rateLimitedUnknown => 'Too many attempts. Try again later.';

  @override
  String get sessionRowsFailed => 'Couldn\'t load this session\'s scans.';

  @override
  String get reportPhotoSame => 'That photo is already on the report.';

  @override
  String get reportUnreadable =>
      'The report was sent, but its answer could not be read. It may have been filed: check My reports before filing it again.';

  @override
  String get reportCheckGone =>
      'The check was not found. Remove it and try again.';

  @override
  String get reportRetailUserGone =>
      'This retail user can no longer be named. Choose another, or file without one.';

  @override
  String get sessionResumedCounts =>
      'Resumed session. The counts show after the next scan.';

  @override
  String get sessionChecking => 'Checking…';

  @override
  String sessionCheckingMore(int count) {
    return 'Checking… $count more';
  }

  @override
  String get sessionFinish => 'Finish';

  @override
  String get sessionFinishing => 'Checking the last scans…';

  @override
  String get sessionSummaryTitle => 'Session Finished';

  @override
  String sessionSummaryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products scanned',
      one: '1 product scanned',
    );
    return '$_temp0';
  }

  @override
  String sessionSummaryShowing(int shown, int count) {
    return 'Showing $shown of $count';
  }

  @override
  String get sessionScanMore => 'Scan More';

  @override
  String get sessionDone => 'Done';

  @override
  String sessionNotChecked(int count) {
    return '$count more scans were not checked. Scan them again.';
  }

  @override
  String get typeSerialLabel => 'Or Type the Serial';

  @override
  String get scanNotReady => 'Scanning waits for the code formats.';

  @override
  String copyrightNotice(String year) {
    return '© $year Ziska Pharmaceuticals Ltd. All rights reserved.';
  }

  @override
  String appVersionShort(String version, String build) {
    return 'Version $version ($build)';
  }

  @override
  String get offlineBanner =>
      'No internet connection. Checks need a connection.';

  @override
  String resultCheckedWhen(String when) {
    return 'Checked $when';
  }

  @override
  String get locationUnknown => 'Location unknown';

  @override
  String get consumerCheckTitle => 'Consumer Check';

  @override
  String get consumerCheckLabel => 'Hidden Code Check';

  @override
  String get consumerChecked => 'Checked';

  @override
  String get consumerNotChecked => 'Not Checked';

  @override
  String get distributedBy => 'Distributed by';

  @override
  String get weChatLabel => 'WeChat';

  @override
  String get copyWeChat => 'Copy WeChat Number';

  @override
  String get whatsAppLabel => 'WhatsApp';

  @override
  String get openWhatsApp => 'Open WhatsApp Chat';

  @override
  String noWhatsApp(String number) {
    return 'WhatsApp could not open. The number is $number.';
  }

  @override
  String get resultInvalidTitle => 'Invalid Product';

  @override
  String get sessionGenuine => 'Genuine';

  @override
  String get sessionInvalid => 'Invalid';

  @override
  String resultHiddenCodeEnding(String label, String last) {
    return '$label ending $last';
  }

  @override
  String get accessNameHint => 'Your full name';

  @override
  String get serialStackFieldHint => '1000001, 1000002, 1000003';

  @override
  String retryIn(int seconds) {
    return 'Try Again in $seconds s';
  }
}
