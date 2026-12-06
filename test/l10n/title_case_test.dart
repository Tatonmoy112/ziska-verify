import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// TC-UI-190 … -192 (docs/test-cases/15-ui.md): titles, buttons and
/// labels are in Title Case; messages, hints, errors and counts are
/// sentences (the user's decision of 2026-11-29, final.md §16, §19 N8).
void main() {
  final en = {
    for (final e
        in (jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync())
                as Map<String, dynamic>)
            .entries)
      if (!e.key.startsWith('@')) e.key: e.value as String,
  };

  /// Titles (screens, cards, dialogs, empty states), buttons, field and
  /// row labels, chips, tabs, menu items, steps and badges.
  const titled = {
    // Sign-in and passwords.
    'appTitle', 'loginTitle', 'emailLabel', 'passwordLabel', 'loginButton',
    'forgotPassword',
    'requestAccessButton', 'requestAccessTitle', 'verifyCodeTitle',
    'codeLabel', 'verifyButton', 'resendCode', 'resendIn', 'backToLogin',
    'changePasswordTitle', 'currentPasswordLabel', 'newPasswordLabel',
    'confirmPasswordLabel', 'changePasswordButton', 'showPassword',
    'hidePassword', 'forgotTitle', 'sendCodeButton', 'resetTitle',
    'resetNewCode', 'resetButton', 'accessContactOffice', 'accessPassword',
    'accessShowPassword', 'accessHidePassword', 'accessCode', 'accessResend',
    'accessSendCode', 'accessSubmit', 'logout', 'logoutConfirmTitle',
    // Home and Profile.
    'retry', 'retryIn', 'noFeaturesTitle', 'profileTitle', 'organisationLabel',
    'roleLabel', 'permissionLookup', 'permissionBulkLookup',
    'permissionHistory', 'permissionReport', 'changePasswordRow',
    'languageRow',
    'languageTitle',
    'supportContactRow',
    'appVersionRow',
    'permissionsSection',
    'accountSection',
    'toolsTitle',
    // Check and its result.
    'verifyItemTitle', 'wayHiddenCode', 'wayQr', 'typeSerialLabel',
    'openSettings', 'resultTitle', 'resultValidTitle', 'resultInvalidTitle',
    'consumerCheckTitle', 'consumerCheckLabel', 'consumerChecked',
    'consumerNotChecked', 'copyWeChat', 'weChatLabel',
    'distributorContactPerson', 'distributorPhone', 'whatsAppLabel',
    'callDistributor', 'emailDistributor', 'openWhatsApp',
    'referenceNumber', 'productLabel', 'genericLabel',
    'shortNameLabel', 'serialLabel', 'codeLabel2', 'batchLabel', 'madeLabel',
    'expiresLabel', 'copyReference', 'verifyAnother', 'pictureTitle',
    'detailsProductTitle', 'enteredTitle', 'resultRowLabel', 'hintsTitle',
    'tryAgainLookup', 'contactSupport', 'backToVerify', 'backToList',
    'verifyingTitle', 'stepCodeFormat', 'stepItemRecord',
    // History.
    'historyPickDates', 'historyEmptyTitle', 'historySearchRefusedTitle',
    'historyItemTitle', 'historyTrackingLog', 'historyTracking',
    // Reports.
    'toolReport', 'toolMyReports', 'reportTitle', 'reportFromResult',
    'myReportsTitle', 'reportCheckMyReports', 'newReport', 'pickRetailUser',
    'reportRetailUserLabel', 'reportChooseRetailUser', 'reportChooseCheck',
    'pickCheck', 'reportNoteLabel', 'reportCheckLabel', 'reportPhotosLabel',
    'reportAddPhoto', 'reportCamera', 'reportGallery', 'reportFile',
    'reportLeaveTitle', 'reportDiscardTitle', 'myReportsReportTitle',
    'myReportsCheckLinked',
    // Scanner mode and the serial stack.
    'scannerModeTitle', 'serialStackTitle', 'serialStackRetry',
    'serialStackResendTitle', 'serialStackResendConfirm',
    'serialStackSubmit', 'serialStackNew', 'serialStackHistory',
    'sessionScanAgain', 'sessionsTitle', 'sessionsMore', 'sessionsDates',
    'sessionsLastScan', 'sessionChecksTitle', 'sessionSummaryTitle',
    'sessionScanMore',
    // The result's Checked By box (N18).
    'whoCheckedLabel', 'saveScreenshot',
  };

  /// Messages, hints, errors, the greeting, the place, a screen reader's
  /// label: sentences, each with a word Title Case would change.
  const sentences = {
    'splashTagline',
    'screenshotSaved',
    'screenshotNoAccess',
    'screenshotFailed',
    'authorizedOnly',
    'emailInvalid',
    'passwordsDoNotMatch',
    'welcomeBack',
    'loadingProfile',
    'supportNotSet',
    'serialHint',
    'scanFrameHint',
    'accessRoleHint',
    'historySearchHint',
    'reportNoteHint',
    'inputEmpty',
    'clearSearch',
    'pictureNone',
    'pictureFailed',
    'sessionsLastSevenDays',
    'sessionFinishing',
    'locationUnknown',
  };

  group('TC-UI-190 normal: titles, buttons and labels in Title Case', () {
    test('each one', () {
      final wrong = [
        for (final key in titled)
          if (titleCase(en[key]!) != en[key]) '$key: ${en[key]}',
      ];
      expect(wrong, isEmpty);
    });

    test('for example', () {
      expect(en['resultTitle'], 'Check Result');
      expect(en['resultValidTitle'], 'Genuine Product');
      expect(en['retry'], 'Try Again');
      expect(en['backToLogin'], 'Back to Login');
    });
  });

  group('TC-UI-191 edge: how a text is title-cased', () {
    test('small words lowercase, but first or last', () {
      expect(titleCase('back to the list'), 'Back to the List');
      expect(titleCase('or type the serial'), 'Or Type the Serial');
      expect(titleCase('what did you find?'), 'What Did You Find?');
      expect(titleCase('a thing to look at'), 'A Thing to Look At');
    });

    test('a placeholder, a unit, a note in brackets stay as they are', () {
      expect(
        titleCase('your checks of serial {serial}'),
        'Your Checks of Serial {serial}',
      );
      expect(
        titleCase('send again in {seconds} s'),
        'Send Again in {seconds} s',
      );
      expect(
        titleCase('choose a retail user (optional)'),
        'Choose a Retail User (optional)',
      );
    });

    test('capitals, symbols and an apostrophe kept', () {
      expect(titleCase('QR code'), 'QR Code');
      expect(titleCase('MORE'), 'MORE');
      expect(titleCase('login to Track & Trace'), 'Login to Track & Trace');
      expect(titleCase('checking the item…'), 'Checking the Item…');
      expect(
        titleCase("view this session's checks"),
        "View This Session's Checks",
      );
    });
  });

  group('TC-UI-192 worst: no title left a sentence, no sentence titled', () {
    test('every key named a title, button, label or row is listed', () {
      final unlisted = [
        for (final key in en.keys)
          if (RegExp(r'(Title|Button|Label\d?|Row)$').hasMatch(key) &&
              !titled.contains(key))
            key,
      ];
      expect(unlisted, isEmpty);
      expect(titled.where((k) => !en.containsKey(k)), isEmpty);
    });

    test('messages, hints and errors stay sentences', () {
      final titledByMistake = [
        for (final key in sentences)
          if (titleCase(en[key]!) == en[key]) '$key: ${en[key]}',
      ];
      expect(titledByMistake, isEmpty);
      expect(titled.intersection(sentences), isEmpty);
    });
  });
}

/// Words kept lowercase inside a title (Chicago style).
const _small = {
  'a', 'an', 'the', 'and', 'or', 'but', 'nor', 'of', 'to', 'in', 'on', //
  'at', 'by', 'for', 'from', 'with', 'as',
};

/// [text] in Title Case: each word capitalised but a small word inside;
/// a `{placeholder}`, a note in brackets and the unit "s" left as they are;
/// the rest of each word kept ("QR", "Session's").
String titleCase(String text) {
  final words = text.split(' ');
  bool kept(String w) => w.startsWith('{') || w.startsWith('(') || w == 's';
  return [
    for (final (i, w) in words.indexed)
      if (kept(w) || w.isEmpty)
        w
      else if (i != 0 &&
          i != words.length - 1 &&
          _small.contains(w.toLowerCase()))
        w.toLowerCase()
      else
        w[0].toUpperCase() + w.substring(1),
  ].join(' ');
}
