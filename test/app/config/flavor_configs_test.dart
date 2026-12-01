import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ziska_verify/app/config/app_config.dart';

/// TC-SEC-037 … -039 (docs/test-cases/11-security.md): the flavors' real
/// config files turn Crashlytics on for the staging Android app only, and
/// Firebase stays crash reporting alone (production audit P-10).
void main() {
  Map<String, Object?> read(String flavor) =>
      jsonDecode(File('config/$flavor.json').readAsStringSync())
          as Map<String, Object?>;

  String value(Map<String, Object?> c, String key) => '${c[key] ?? ''}';

  AppConfig build(String flavor) {
    final c = read(flavor);
    return AppConfig.fromValues(
      flavorName: value(c, 'FLAVOR'),
      baseUrl: value(c, 'API_BASE_URL'),
      clientSlug: value(c, 'CLIENT_SLUG'),
      officeEmail: value(c, 'OFFICE_EMAIL'),
      officePhone: value(c, 'OFFICE_PHONE'),
      postmanMockRouting: c['POSTMAN_MOCK_ROUTING'] == true,
      firebaseProjectId: value(c, 'FIREBASE_PROJECT_ID'),
      firebaseSenderId: value(c, 'FIREBASE_SENDER_ID'),
      firebaseAndroidApiKey: value(c, 'FIREBASE_ANDROID_API_KEY'),
      firebaseAndroidAppId: value(c, 'FIREBASE_ANDROID_APP_ID'),
      firebaseIosApiKey: value(c, 'FIREBASE_IOS_API_KEY'),
      firebaseIosAppId: value(c, 'FIREBASE_IOS_APP_ID'),
    );
  }

  const firebaseKeys = [
    'FIREBASE_PROJECT_ID',
    'FIREBASE_SENDER_ID',
    'FIREBASE_ANDROID_API_KEY',
    'FIREBASE_ANDROID_APP_ID',
    'FIREBASE_IOS_API_KEY',
    'FIREBASE_IOS_APP_ID',
  ];

  group('TC-SEC-037 normal: staging reports Android crashes', () {
    test('a release build of the staging Android app has its target', () {
      final target = build(
        'staging',
      ).crashTargetFor(TargetPlatform.android, debug: false);
      expect(target, isNotNull);
      expect(target!.projectId, matches(RegExp(r'^[a-z][a-z0-9-]{4,}$')));
      expect(target.senderId, matches(RegExp(r'^\d{12}$')));
      expect(
        target.appId,
        matches(RegExp('^1:${target.senderId}:android:[0-9a-f]+\$')),
        reason: "the app ID belongs to the project's number",
      );
      expect(target.apiKey, matches(RegExp(r'^AIza[0-9A-Za-z_-]{35}$')));
    });

    test('no iOS app yet, and none in a debug build', () {
      final staging = build('staging');
      expect(staging.crashTargetFor(TargetPlatform.iOS, debug: false), isNull);
      expect(
        staging.crashTargetFor(TargetPlatform.android, debug: true),
        isNull,
      );
    });
  });

  group('TC-SEC-038 edge: mock and live report nothing', () {
    test('mock: no Firebase value, no target', () {
      expect(read('mock').keys.where(firebaseKeys.contains), isEmpty);
      expect(build('mock').crashReporting, isNull);
    });

    test('live: no Firebase value until its own production project', () {
      final live = read('live');
      expect(live.keys.where(firebaseKeys.contains), isEmpty);
      expect(
        AppConfig.crashReportingFrom(
          AppFlavor.live,
          projectId: value(live, 'FIREBASE_PROJECT_ID'),
          senderId: value(live, 'FIREBASE_SENDER_ID'),
          androidApiKey: value(live, 'FIREBASE_ANDROID_API_KEY'),
          androidAppId: value(live, 'FIREBASE_ANDROID_APP_ID'),
          iosApiKey: value(live, 'FIREBASE_IOS_API_KEY'),
          iosAppId: value(live, 'FIREBASE_IOS_APP_ID'),
        ),
        isNull,
      );
    });
  });

  group('TC-SEC-039 worst: Firebase is crash reporting only', () {
    test('no Firebase package but core and Crashlytics', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final firebase = RegExp(
        r'^  (firebase_\w+):',
        multiLine: true,
      ).allMatches(pubspec).map((m) => m.group(1)).toSet();
      expect(firebase, {'firebase_core', 'firebase_crashlytics'});
      for (final banned in [
        'firebase_analytics',
        'firebase_messaging',
        'firebase_performance',
        'firebase_in_app_messaging',
      ]) {
        expect(pubspec, isNot(contains(banned)), reason: banned);
      }
    });

    test('no Google Services plugin or file in the Android build', () {
      expect(File('android/app/google-services.json').existsSync(), isFalse);
      for (final gradle in [
        'android/settings.gradle.kts',
        'android/app/build.gradle.kts',
      ]) {
        expect(
          File(gradle).readAsStringSync(),
          isNot(contains('com.google.gms.google-services')),
          reason: gradle,
        );
      }
    });

    test('the file downloaded from Firebase is never committed', () {
      final ignore = File('.gitignore').readAsStringSync();
      expect(ignore, contains('/firebase/'));
    });
  });

  // TC-SEC-040 (production audit P-62): a live release is signed with the
  // upload key or not built; the refusal itself is run on the build PC by
  // hand (docs/manual-test-checklist.md).
  group('TC-SEC-040: a live release is never debug-signed', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();

    test('normal: asking for a live release without the key stops it', () {
      // By the tasks asked for, never the task graph: a staging release's
      // graph also holds `compileFlutterBuildLiveRelease`.
      expect(
        gradle,
        contains(
          'val asksForLiveRelease = gradle.startParameter.taskNames.any '
          '{ it.contains("LiveRelease") }',
        ),
      );
      expect(gradle, isNot(contains('taskGraph')));
      final check = RegExp(
        r'if \(asksForLiveRelease && !hasReleaseKey\) \{(.*?)\n\}',
        dotAll: true,
      ).firstMatch(gradle)?.group(1);
      expect(check, isNotNull, reason: 'no refusal for a live release');
      expect(check, contains('throw GradleException('));
      expect(check, contains('android/key.properties'));
      expect(check, contains('docs/run.md'));
    });

    test('edge: mock and staging still fall back to the debug key', () {
      expect(gradle, contains('if (hasReleaseKey) "release" else "debug"'));
    });
  });

  // TC-SEC-042 (production audit P-63): every release build the docs give
  // is obfuscated, its symbols kept outside `build/` (which `flutter clean`
  // deletes) and out of git.
  group('TC-SEC-042: every documented release build is obfuscated', () {
    final commands = [
      for (final doc in ['docs/run.md', 'docs/manual-test-checklist.md'])
        for (final line in File(doc).readAsLinesSync())
          if (RegExp(
            r'flutter build (apk|appbundle)\b.*--release',
          ).hasMatch(line))
            (doc: doc, line: line.trim()),
    ];

    String? flavorOf(String line) =>
        RegExp(r'--flavor (\w+)').firstMatch(line)?.group(1);

    test('normal: each obfuscates into symbols/<its flavor>', () {
      for (final c in commands) {
        final flavor = flavorOf(c.line);
        expect(flavor, isNotNull, reason: '${c.doc}: ${c.line}');
        expect(c.line, contains('--obfuscate'), reason: '${c.doc}: ${c.line}');
        expect(
          c.line,
          contains('--split-debug-info=symbols/$flavor'),
          reason: '${c.doc}: ${c.line}',
        );
      }
    });

    test('edge: mock, staging and live each have one; none uses build/', () {
      expect(
        commands.map((c) => flavorOf(c.line)).toSet(),
        containsAll(<String>['mock', 'staging', 'live']),
      );
      for (final c in commands) {
        expect(c.line, isNot(contains('build/symbols')), reason: c.line);
      }
    });

    test('worst: the symbols folder is never committed', () {
      final ignore = File('.gitignore').readAsLinesSync();
      expect(ignore, contains('/symbols/'));
    });
  });

  // TC-SEC-051 (production audit P-71): CI runs with read rights only, on
  // `production` too and every week, with actions pinned to commits.
  group('TC-SEC-051: CI is hardened', () {
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final uses = RegExp(
      r'^\s*-?\s*uses:\s*(\S+)(.*)$',
      multiLine: true,
    ).allMatches(ci).toList();

    test('normal: every action is pinned to a commit, its release named', () {
      expect(uses, isNotEmpty);
      for (final m in uses) {
        expect(
          m.group(1),
          matches(RegExp(r'^[\w./-]+@[0-9a-f]{40}$')),
          reason: m.group(0),
        );
        expect(
          m.group(2),
          matches(RegExp(r'^\s*#\s*v\d')),
          reason: m.group(0),
        );
      }
    });

    test('edge: read rights only; production, weekly and by hand', () {
      expect(
        ci,
        matches(
          RegExp(r'^permissions:\s*\n\s+contents: read$', multiLine: true),
        ),
      );
      expect(ci, isNot(contains('write')));
      expect(ci, matches(RegExp(r'branches: \[main, production\]')));
      expect(ci, matches(RegExp(r'schedule:\s*\n\s+- cron: "[^"]+"')));
      expect(ci, contains('workflow_dispatch:'));
      // The weekly run scans the dependencies only.
      expect(ci, contains("if: github.event_name != 'schedule'"));
    });

    test('worst: no moving tag or branch; Dependabot keeps the pins '
        'fresh', () {
      for (final m in uses) {
        expect(
          m.group(1),
          isNot(matches(RegExp(r'@(v\d[\w.]*|main|master)$'))),
          reason: m.group(0),
        );
      }
      final dependabot = File('.github/dependabot.yml').readAsStringSync();
      expect(dependabot, contains('package-ecosystem: github-actions'));
    });
  });
}
