import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'case_tables.dart';

/// TC-ARCH-122 … -124 (docs/test-cases/18-architecture.md): the manual
/// checklist holds the manual cases as their rows give them, and the test
/// plan's traceability and the cases README's coverage cite current cases
/// and count them truly (production audit P-61).
void main() {
  final rows = readCaseRows();
  final checklist = File('docs/manual-test-checklist.md').readAsStringSync();
  final plan = File('docs/test-plan.md').readAsStringSync();
  final readme = File('docs/test-cases/README.md').readAsStringSync();
  final entries = readChecklist(checklist);
  final cases = entries.where((e) => e.id.startsWith('TC-')).toList();

  /// Entries whose case is automated, kept for the part only a person can
  /// run: the mail app on a phone; the test server's own logins; the
  /// phone's own gallery (N18).
  const byHand = {'TC-PROF-002', 'TC-AUTH-095', 'TC-LOOK-156'};

  /// The traceability rows of test plan §9 and §10: the IDs cell and the
  /// State cell.
  final traced = [
    ...tableRows(plan, '## 9.', '## 10.'),
    ...tableRows(plan, '## 10.', '## 11.'),
  ].where((c) => c.length >= 3 && c.last.contains(': '));

  group('TC-ARCH-122 normal: the checklist and the counts follow the rows', () {
    test('each manual case has one entry, by its title and priority', () {
      final manual = [
        for (final r in rows.values)
          if (r.state == CaseState.manual) r,
      ];
      expect(manual, isNotEmpty);
      for (final r in manual) {
        final found = cases.where((e) => e.id == r.id).toList();
        expect(found, hasLength(1), reason: r.id);
        expect(found.single.title, r.title, reason: r.id);
        expect(found.single.priority, r.priority, reason: r.id);
      }
    });

    test('each entry is a manual case, or one kept for its phone part', () {
      for (final e in cases) {
        final state = rows[e.id]?.state;
        expect(
          state == CaseState.manual ||
              (byHand.contains(e.id) && state == CaseState.automated),
          isTrue,
          reason: '${e.id}: $state',
        );
      }
    });

    test('the header counts each session', () {
      for (final session in ['A', 'B', 'C', 'D']) {
        final line = checklist
            .split('\n')
            .firstWhere((l) => l.startsWith('| $session. '));
        final claimed = int.parse(line.split('|')[3].trim());
        expect(
          claimed,
          entries.where((e) => e.session == session).length,
          reason: 'Session $session',
        );
      }
    });

    test("each State cell counts its cases' states", () {
      expect(traced, isNotEmpty);
      for (final c in traced) {
        final ids = expandIds(c[c.length - 2]);
        expect(
          '${Counts.parse(c[c.length - 1])}',
          '${Counts.of(ids, rows)}',
          reason: c[0],
        );
      }
    });
  });

  group('TC-ARCH-123 edge: how the tables are read', () {
    /// A sample case's full ID, built so no check reads it as a citation.
    String tc(String id) => ['TC', id].join('-');

    test('lists and ranges; notes in parentheses are not cited', () {
      expect(expandIds('ZZ-003, -005, -034 … -036'), [
        tc('ZZ-003'),
        tc('ZZ-005'),
        tc('ZZ-034'),
        tc('ZZ-035'),
        tc('ZZ-036'),
      ]);
      expect(expandIds('ZZ-001, YY-002, -004 (withdrawn: ZZ-009 … -012)'), [
        tc('ZZ-001'),
        tc('YY-002'),
        tc('YY-004'),
      ]);
      expect(expandIds('CH-01 … -09'), isEmpty);
    });

    test('a range over a case that is gone counts it as no case', () {
      final sample = {
        tc('ZZ-001'): CaseRow(tc('ZZ-001'), 'a', 'P1', CaseState.manual),
        tc('ZZ-003'): CaseRow(tc('ZZ-003'), 'b', 'P1', CaseState.automated),
      };
      final ids = expandIds('ZZ-001 … -003');
      expect(ids.where((id) => !sample.containsKey(id)), [tc('ZZ-002')]);
      expect('${Counts.of(ids, sample)}', '3: 1 ✅, 1 ✋');
      expect('${Counts.parse('3: 1 ✅, 1 ✋')}', '3: 1 ✅, 1 ✋');
    });

    test('the migration note at the top keeps the names it retires', () {
      final note = checklist.split('\n').firstWhere((l) => l.startsWith('>'));
      expect(note, contains('bulk endpoint'));
      expect(note, contains('Hidden-code'));
    });
  });

  group('TC-ARCH-124 worst: nothing cited that is gone, no empty section', () {
    test('every case the traceability and the coverage cite exists', () {
      final coverage = tableRows(readme, '## 6.', '## 7.');
      final gone = [
        for (final c in traced)
          for (final id in expandIds(c[c.length - 2]))
            if (!rows.containsKey(id)) 'test plan, ${c[0]}: $id',
        for (final c in coverage)
          if (c.length > 2)
            for (final id in expandIds(c[2]))
              if (!rows.containsKey(id)) 'README, ${c[0]}: $id',
      ];
      expect(gone, isEmpty);
    });

    test('no checklist heading stands over nothing', () {
      final lines = checklist.split('\n');
      final empty = <String>[];
      for (var i = 0; i < lines.length; i++) {
        if (!lines[i].startsWith('### ')) continue;
        final next = lines
            .skip(i + 1)
            .firstWhere(
              (l) => l.trim().isNotEmpty,
              orElse: () => '',
            );
        if (next.isEmpty || RegExp('^#{2,3} ').hasMatch(next)) {
          empty.add(lines[i]);
        }
      }
      expect(empty, isEmpty);
    });
  });
}
