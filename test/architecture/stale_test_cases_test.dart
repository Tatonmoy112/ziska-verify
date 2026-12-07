import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// TC-ARCH-113 … -115 (docs/test-cases/18-architecture.md): the README,
/// AGENTS.md and the test cases describe the app as it is (production
/// audit P-58), and so do the manual checklist and the test plan (P-61).
/// TC-ARCH-125 … -127: and they describe a result as Genuine or Invalid
/// only (the user's decision of 2026-11-29, final.md §19, N7).
/// TC-ARCH-128 … -130: and a check as a scanned QR code only, no serial
/// stack and no serial typed on Check (the user's decision of 2026-12-06,
/// final.md §19, N26).
void main() {
  String read(String path) => File(path).readAsStringSync();

  /// The rows that describe the app: every current case (a retired one is
  /// named in a note, not a row), the request matrix, the component table
  /// and the test plan's roles.
  Map<String, String> rows() {
    final rows = <String, String>{};
    final files = Directory('docs/test-cases').listSync().whereType<File>();
    for (final file in files.where((f) => f.path.endsWith('.md'))) {
      final name = file.uri.pathSegments.last;
      for (final line in file.readAsLinesSync()) {
        final cells = line.split('|');
        if (line.startsWith('| TC-')) {
          rows[cells[1].trim()] = line;
        } else if (name == '10-errors-network.md' &&
            RegExp(r'^\| \d+ \|').hasMatch(line)) {
          rows['$name request ${cells[1].trim()}'] = line;
        } else if (name == '15-ui.md' && line.startsWith('| `')) {
          rows['$name ${cells[1].trim()}'] = line;
        }
      }
    }
    // The test plan's scope, environments, priorities and traceability
    // (§1, §4, §5, §9, §10; production audit P-61), and its roles.
    String? section;
    for (final (i, line) in File(
      'docs/test-plan.md',
    ).readAsLinesSync().indexed) {
      if (RegExp(r'^## (\d+)\.').firstMatch(line) case final m?) {
        section = m[1];
      }
      if (RegExp(r'^\| R\d ').hasMatch(line)) {
        rows['test plan ${line.split('|')[1].trim()}'] = line;
      } else if (const {'1', '4', '5', '9', '10'}.contains(section)) {
        rows['test plan line ${i + 1}'] = line;
      }
    }
    // Every line of the manual checklist but its migration note, which
    // names what it retires (P-61).
    for (final (i, line) in File(
      'docs/manual-test-checklist.md',
    ).readAsLinesSync().indexed) {
      if (!line.startsWith('>')) rows['checklist line ${i + 1}'] = line;
    }
    return rows;
  }

  /// What the app no longer has: the 500-item list sent at once, the
  /// retail users screens, everyone's checks, a hidden code typed.
  final retired = {
    'bulk': RegExp(r'\bbulk\b(?![- ]only)', caseSensitive: false),
    'the retail users screen': RegExp('Retail users'),
    'adding a retail user': RegExp(
      'add(s|ed)? (a |one )?retail user|was added|retail-roles|'
      'POST retail-users',
      caseSensitive: false,
    ),
    "everyone's checks": RegExp(
      "everyone's checks|history:all",
      caseSensitive: false,
    ),
    'a hidden code': RegExp('hidden[ -]code', caseSensitive: false),
  };

  /// Rows that name a retired feature to say it is gone, or that the app
  /// still meets it from the backend.
  const allowed = {
    'TC-ROLE-022': {"everyone's checks"}, // history:all grants nothing.
    'TC-SEC-014': {'a hidden code'}, // The field is gone.
    'TC-UI-068': {'a hidden code'}, // A check made by one before.
    '15-ui.md `BulkSummaryCard`': {'bulk'}, // Removed with it.
    'TC-MIG-002': {'bulk', 'a hidden code'}, // No old request appears.
    'TC-STG-024': {'a hidden code'}, // The server refuses that way.
    'TC-ARCH-108': {'a hidden code'}, // The masked code of an item.
    'TC-SEC-047': {'a hidden code'}, // The app masks it again (P-75).
    // A Genuine result shows the masked code it was sent.
    'TC-LOOK-145': {'a hidden code'},
    'TC-LOOK-147': {'a hidden code'},
    'TC-LOOK-151': {'a hidden code'}, // Shown as usual without a time.
    'TC-UI-194': {'a hidden code'}, // None on an Invalid result.
    'TC-UI-208': {'a hidden code'}, // Shown on a Genuine card.
    'TC-UI-221': {'a hidden code'}, // "Hidden Code Check": a label.
    'TC-ARCH-111': {'bulk'}, // A label: not bulk lookup.
    // This check's own cases, which name what it looks for.
    'TC-ARCH-114': {'a hidden code'},
    'TC-ARCH-115': {'bulk', "everyone's checks", 'a hidden code'},
  };

  /// The looks a result no longer has (the user's decision of 2026-11-29):
  /// a needs-attention screen, "Already scanned", the check number or the
  /// checked-before badge. (The consumers' check is back, status only:
  /// 2026-11-30, N14.)
  final oldLooks = {
    'needs attention': RegExp(
      'needs attention|needing attention',
      caseSensitive: false,
    ),
    'already scanned': RegExp('already scanned', caseSensitive: false),
    // A check's number, or "checked before" said of a result (not "is
    // checked before sending").
    'the check count': RegExp(
      r'This is check number|"Check \d|check number \d|'
      'checked before(?! sending)',
      caseSensitive: false,
    ),
  };

  /// Rows that name an old look to say it is gone.
  const oldAllowed = {
    'TC-LOOK-047': {'the check count'}, // No "Checked before by" line.
    'TC-LOOK-092': {'the check count'}, // No "Checked before by" row.
    'TC-MIG-093': {'already scanned'}, // A repeat: no "Already scanned".
    'TC-PROF-054': {'needs attention'}, // No "Needs attention" count.
    'TC-UI-064': {'the check count'}, // No "Checked before by".
    // The comments check, which names what it looks for in `lib/`.
    'TC-ARCH-109': {'needs attention', 'already scanned'},
    // This check's own cases, which name what they look for.
    'TC-ARCH-126': {'needs attention', 'already scanned', 'the check count'},
    'TC-ARCH-127': {'needs attention', 'already scanned', 'the check count'},
  };

  /// The rows the old looks are looked for in: a checklist line that is a
  /// run's result and notes records what was seen that day.
  Map<String, String> lookRows() => {
    for (final MapEntry(key: id, value: row) in rows().entries)
      if (!row.startsWith('- [')) id: row,
  };

  group('TC-ARCH-125 normal: Genuine or Invalid, recorded and described', () {
    test('final.md records the decision and its rule', () {
      final spec = read('final.md');
      expect(
        spec,
        contains('| N7 | **Only two results: Genuine and Invalid**'),
      );
      expect(
        spec,
        contains('**Only two results are shown, Genuine and Invalid**'),
      );
    });

    test('the rewritten cases say Genuine or Invalid', () {
      final all = lookRows();
      expect(all['TC-LOOK-091'], contains('no check number'));
      expect(all['TC-MIG-051'], contains('Invalid'));
      expect(all['TC-MIG-049'], contains('Genuine or Invalid'));
    });
  });

  group('TC-ARCH-126 edge: an old look named only to say it is gone', () {
    test('each allowed row still names it', () {
      final all = lookRows();
      for (final MapEntry(key: id, value: looks) in oldAllowed.entries) {
        expect(all[id], isNotNull, reason: id);
        for (final look in looks) {
          expect(oldLooks[look]!.hasMatch(all[id]!), isTrue, reason: id);
        }
      }
    });

    test("a run's notes and the backend's own word are not the app's look", () {
      expect(lookRows().values.where((r) => r.startsWith('- [')), isEmpty);
      // `checked_before` is the backend's value, not a look.
      expect(
        oldLooks['the check count']!.hasMatch('`checked_before`'),
        isFalse,
      );
    });
  });

  group('TC-ARCH-127 worst: no case describes an old look', () {
    test(
      'no row shows needs attention, Already scanned, a count, consumers',
      () {
        final left = [
          for (final MapEntry(key: id, value: row) in lookRows().entries)
            for (final MapEntry(key: look, value: pattern) in oldLooks.entries)
              if (!(oldAllowed[id]?.contains(look) ?? false) &&
                  pattern.hasMatch(row))
                '$id: $look',
        ];
        expect(left, isEmpty);
      },
    );
  });

  /// What QR only took away (the user's decision of 2026-12-06, N26): the
  /// serial stack, and the Check tab's card to type a serial in. History's
  /// search by serial ("Type a serial quickly") is neither. The names are
  /// split so TC-ARCH-112, which looks for them in the tests, does not read
  /// them here.
  final qrOnly = {
    'the serial stack': RegExp(
      'serial[ -]stack|stack of serials|lookups/'
      'serials',
      caseSensitive: false,
    ),
    'the serial card': RegExp(
      'serial card|serial field|Or Type the '
      'Serial|SHOW_SERIAL'
      '_FORM|'
      r'typed serials?\b|lookup form',
      caseSensitive: false,
    ),
  };

  /// Rows that name one to say it is gone, or that the app still meets it
  /// in an old answer.
  const qrAllowed = {
    // Old stack sessions are hidden from Sessions (TC-MIG-101 … -103).
    'TC-MIG-026': {'the serial stack'},
    'TC-MIG-101': {'the serial stack'},
    'TC-MIG-102': {'the serial stack'},
    'TC-MIG-103': {'the serial stack'},
    'TC-HIST-075': {'the serial stack'}, // An old stack's check.
    'TC-STG-039': {'the serial stack'}, // An old stack session saved.
    'TC-ERR-056': {'the serial stack'}, // `serial_stack_mismatch`: a text.
    '10-errors-network.md request 10': {'the serial stack'}, // Not sent.
    'TC-ARCH-111': {'the serial stack'}, // A label: not a serial stack.
    // This check's own cases, which name what they look for.
    'TC-ARCH-129': {'the serial stack'},
    'TC-ARCH-130': {'the serial stack', 'the serial card'},
  };

  group('TC-ARCH-128 normal: QR only, recorded and described', () {
    test('final.md records the decision', () {
      final spec = read('final.md');
      expect(spec, contains('| N26 | **QR only**'));
      expect(spec, contains('### 13.3 Serial stacks\n\n**Removed (N26'));
    });

    test('the rewritten cases follow their tests', () {
      final all = lookRows();
      expect(all['TC-E2E-005'], contains('the camera again'));
      expect(all['TC-LOOK-089'], contains('scan one in Scanner Mode'));
      expect(all['TC-LOOK-100'], contains('`not_found` from a scan'));
      expect(all['TC-NAV-014'], contains('`/home/scanner-mode`'));
      expect(all['TC-NFR-011'], contains('Scanner Mode'));
      expect(
        all['test plan R1 Supervisor'],
        contains('tiles Scanner mode, Report incident, My reports'),
      );
    });
  });

  group('TC-ARCH-129 edge: a removed way named only to say it is gone', () {
    test('each allowed row still names it', () {
      final all = lookRows();
      for (final MapEntry(key: id, value: ways) in qrAllowed.entries) {
        expect(all[id], isNotNull, reason: id);
        for (final way in ways) {
          expect(qrOnly[way]!.hasMatch(all[id]!), isTrue, reason: id);
        }
      }
    });

    test("History's search by serial is not the card", () {
      expect(
        qrOnly['the serial card']!.hasMatch('Type a serial quickly'),
        isFalse,
      );
      expect(qrOnly['the serial card']!.hasMatch('serial typed'), isFalse);
      expect(lookRows().values.where((r) => r.startsWith('- [')), isEmpty);
    });
  });

  group('TC-ARCH-130 worst: no case describes a removed way', () {
    test('no row sends a serial stack or types a serial on Check', () {
      final left = [
        for (final MapEntry(key: id, value: row) in lookRows().entries)
          for (final MapEntry(key: way, value: pattern) in qrOnly.entries)
            if (!(qrAllowed[id]?.contains(way) ?? false) &&
                pattern.hasMatch(row))
              '$id: $way',
      ];
      expect(left, isEmpty);
    });
  });

  group('TC-ARCH-113 normal: the setup docs and the cases say what is', () {
    test('the README and AGENTS.md', () {
      final readme = read('README.md');
      expect(readme, contains('`ziska-test`'));
      expect(readme, isNot(contains('demo-pharma')));
      expect(readme, contains('iOS has one scheme and no flavors'));
      expect(read('AGENTS.md'), isNot(contains('No commits exist yet')));
      expect(read('docs/test-plan.md'), isNot(contains('demo-pharma')));
    });

    test('the rewritten cases follow their tests', () {
      final all = rows();
      // History's search by serial stays (QR only: TC-ARCH-128).
      expect(all['TC-E2E-001'], contains('a serial search'));
      expect(all['test plan R1 Supervisor'], contains('Scanner mode'));
    });
  });

  group('TC-ARCH-114 edge: a retired name that is meant stays', () {
    test('each allowed row still names it', () {
      final all = rows();
      for (final MapEntry(key: id, value: features) in allowed.entries) {
        expect(all[id], isNotNull, reason: id);
        for (final feature in features) {
          expect(retired[feature]!.hasMatch(all[id]!), isTrue, reason: id);
        }
      }
    });

    test('a role with the many-items permission only is no feature', () {
      expect(retired['bulk']!.hasMatch('a bulk-only role'), isFalse);
      expect(retired['bulk']!.hasMatch('`item:bulk_lookup`'), isFalse);
      expect(retired['bulk']!.hasMatch('bulk only'), isFalse);
    });
  });

  group('TC-ARCH-115 worst: nothing retired is described as there', () {
    test('no row names a retired screen, field or request', () {
      final left = [
        for (final MapEntry(key: id, value: row) in rows().entries)
          for (final MapEntry(key: feature, value: pattern) in retired.entries)
            if (!(allowed[id]?.contains(feature) ?? false) &&
                pattern.hasMatch(row))
              '$id: $feature',
      ];
      expect(left, isEmpty);
    });

    test('no test is named after a retired screen or goes to its route', () {
      final left = [
        for (final f in Directory('test').listSync(recursive: true))
          if (f is File &&
              f.path.endsWith('.dart') &&
              !f.path.endsWith('stale_test_cases_test.dart') &&
              !f.path.endsWith('stale_test_comments_test.dart'))
            for (final phrase in [
              'bulk lookup',
              'retail users only',
              '/home/bulk-lookup',
              "'bulk':",
            ])
              if (f.readAsStringSync().toLowerCase().contains(phrase))
                '${f.path}: $phrase',
      ];
      expect(left, isEmpty);
    });
  });
}
