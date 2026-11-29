import 'dart:io';

/// The test cases as their rows give them, and the tables that count them:
/// the test plan's traceability (§9, §10), the cases README's coverage
/// matrix (§6) and the manual checklist (production audit P-61).

/// What a case's Auto cell starts with.
enum CaseState { automated, manual, toAutomate, blocked, other }

/// One case row of `docs/test-cases/`.
class CaseRow {
  const CaseRow(this.id, this.title, this.priority, this.state);

  final String id;
  final String title;
  final String priority;
  final CaseState state;
}

CaseState _state(String auto) {
  if (auto.startsWith('✅')) return CaseState.automated;
  if (auto.startsWith('✋')) return CaseState.manual;
  if (auto.startsWith('⏳')) return CaseState.toAutomate;
  if (auto.startsWith('⛔')) return CaseState.blocked;
  return CaseState.other;
}

/// Every case row of the documents in [dir], by its full ID.
Map<String, CaseRow> readCaseRows([String dir = 'docs/test-cases']) => {
  for (final f in Directory(dir).listSync().whereType<File>())
    if (f.path.endsWith('.md'))
      for (final line in f.readAsLinesSync())
        if (line.startsWith('| TC-'))
          if (line.split('|').map((c) => c.trim()).toList() case final c)
            c[1]: CaseRow(c[1], c[2], c[4], _state(c[6])),
};

final _first = RegExp(r'^([A-Z0-9]+)-(\d{3})(?:\s*…\s*-(\d{3}))?$');
final _next = RegExp(r'^-(\d{3})(?:\s*…\s*-(\d{3}))?$');

/// The case IDs a table cell names, with their `TC-`: `ZZ-003, -005,
/// -034 … -036` is five. Text in parentheses is a note, not a citation; a
/// charter (`CH-01`) is not a case.
List<String> expandIds(String cell) {
  final ids = <String>[];
  String? area;
  final text = cell.replaceAll(RegExp(r'\([^)]*\)'), '');
  for (final part in text.split(',')) {
    final token = part.trim();
    final int from;
    final int to;
    if (_first.firstMatch(token) case final m?) {
      area = m[1];
      from = int.parse(m[2]!);
      to = int.parse(m[3] ?? m[2]!);
    } else if (_next.firstMatch(token) case final m? when area != null) {
      from = int.parse(m[1]!);
      to = int.parse(m[2] ?? m[1]!);
    } else {
      continue;
    }
    for (var n = from; n <= to; n++) {
      ids.add('TC-$area-${'$n'.padLeft(3, '0')}');
    }
  }
  return ids;
}

/// The rows of the Markdown tables between the heading starting [from] and
/// the next one starting [to], each as its trimmed cells.
List<List<String>> tableRows(String markdown, String from, String to) {
  final start = markdown.indexOf('\n$from');
  final end = markdown.indexOf('\n$to', start + 1);
  final part = markdown.substring(start, end < 0 ? markdown.length : end);
  return [
    for (final line in part.split('\n'))
      if (line.startsWith('|') && !line.startsWith('|---'))
        [for (final c in line.split('|')) c.trim()]
          ..removeAt(0)
          ..removeLast(),
  ];
}

/// How many cases there are, and how many in each state.
class Counts {
  const Counts(this.total, this.byState);

  /// The counts of [ids], each by its row in [rows]; an ID without a row
  /// counts in the total only.
  factory Counts.of(Iterable<String> ids, Map<String, CaseRow> rows) {
    final byState = <CaseState, int>{};
    var total = 0;
    for (final id in ids) {
      total++;
      final state = rows[id]?.state;
      if (state != null) byState[state] = (byState[state] ?? 0) + 1;
    }
    return Counts(total, byState);
  }

  /// A State cell read back: `41: 38 ✅, 3 ✋`.
  factory Counts.parse(String cell) {
    final total = int.parse(RegExp(r'^(\d+):').firstMatch(cell)![1]!);
    return Counts(total, {
      for (final MapEntry(key: state, value: mark) in _marks.entries)
        if (RegExp('(\\d+) $mark').firstMatch(cell) case final m?)
          if (int.parse(m[1]!) case final n when n > 0) state: n,
    });
  }

  final int total;
  final Map<CaseState, int> byState;

  static const Map<CaseState, String> _marks = {
    CaseState.automated: '✅',
    CaseState.manual: '✋',
    CaseState.toAutomate: '⏳',
    CaseState.blocked: '⛔',
  };

  /// As a State cell writes it: the automated always, the rest when any.
  @override
  String toString() => [
    '$total: ${byState[CaseState.automated] ?? 0} ✅',
    for (final MapEntry(key: state, value: mark) in _marks.entries)
      if (state != CaseState.automated && (byState[state] ?? 0) > 0)
        '${byState[state]} $mark',
  ].join(', ');
}

/// One entry of the manual checklist: its case, title, priority, and the
/// session it is in (A to D).
class ChecklistEntry {
  const ChecklistEntry(this.id, this.title, this.priority, this.session);

  final String id;
  final String title;
  final String priority;
  final String session;
}

final _entry = RegExp(r'^#### ((?:TC-[A-Z0-9]+-\d{3})|CH-\d+) · (.+?) · (P\d)');
final _session = RegExp('^## Session ([A-D])');

/// The entries of the manual checklist [markdown], in order.
List<ChecklistEntry> readChecklist(String markdown) {
  final out = <ChecklistEntry>[];
  String? session;
  for (final line in markdown.split('\n')) {
    if (_session.firstMatch(line) case final m?) session = m[1];
    if (line.startsWith('## ') && !line.startsWith('## Session')) {
      session = null;
    }
    if (_entry.firstMatch(line) case final m? when session != null) {
      out.add(ChecklistEntry(m[1]!, m[2]!, m[3]!, session));
    }
  }
  return out;
}
