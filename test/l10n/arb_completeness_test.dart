import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every English text has a Bangla and a Chinese text with the same
/// placeholders (docs/test-cases/09-profile.md TC-PROF-020, -021; Chinese
/// since 2026-12-01, final.md §19 N17).
void main() {
  Map<String, dynamic> read(String file) =>
      jsonDecode(File(file).readAsStringSync()) as Map<String, dynamic>;

  Map<String, String> texts(Map<String, dynamic> arb) => {
    for (final e in arb.entries)
      if (!e.key.startsWith('@')) e.key: e.value as String,
  };

  final en = texts(read('lib/l10n/app_en.arb'));
  final others = {
    'Bangla': texts(read('lib/l10n/app_bn.arb')),
    'Chinese': texts(read('lib/l10n/app_zh.arb')),
  };

  /// `{name}` and the variable of `{count, plural, …}`.
  Set<String> placeholders(String text) => {
    for (final m in RegExp(r'\{(\w+)[,}]').allMatches(text)) m.group(1)!,
  };

  /// The ICU cases of a plural, for example `=0`, `=1`, `other`.
  Set<String> pluralCases(String text) => {
    for (final m in RegExp(
      r'(=\d+|zero|one|two|few|many|other)\{',
    ).allMatches(text))
      m.group(1)!,
  };

  for (final MapEntry(key: language, value: other) in others.entries) {
    test('TC-PROF-020 every English key has a non-empty $language text; '
        'no extra keys', () {
      expect(other.keys.toSet().difference(en.keys.toSet()), isEmpty);
      final missing = [
        for (final key in en.keys)
          if ((other[key] ?? '').trim().isEmpty) key,
      ];
      expect(missing, isEmpty);
    });

    test('TC-PROF-021 each $language text keeps the placeholders and plural '
        'cases of its English text', () {
      for (final key in en.keys) {
        expect(
          placeholders(other[key]!),
          placeholders(en[key]!),
          reason: key,
        );
        expect(pluralCases(other[key]!), pluralCases(en[key]!), reason: key);
      }
    });
  }
}
