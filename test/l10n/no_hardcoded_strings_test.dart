import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Heuristic guard: user-facing English text in lib/ widgets must come from
/// the ARB files (context.l10n / AppLocalizations), not string literals.
///
/// Flags a string literal containing a word (2+ letters) passed to Text(),
/// SectionHeader(), SnackBar texts and the usual text parameters (label:,
/// tooltip:, title:, hintText:, ...). Interpolation-only literals such as
/// '$a · $b' and data (units, codes) pass when they contain no word.
///
/// Exceptions are marked in the code with a trailing `// l10n-ignore`
/// comment (with a reason) on the line of the literal, or listed in
/// [_ignoredFiles] for whole developer-only files.
const _ignoredFiles = <String, String>{
  'lib/dev/': 'Database Viewer: debug builds only, never shown to users',
  'lib/l10n/': 'generated localizations',
};

final _patterns = <RegExp>[
  // Text('Hello'), const Text("Hello"), Text.rich(TextSpan(text: 'x')), SectionHeader('Privacy')
  RegExp(r'''\b(?:Text|SelectableText|SectionHeader|Tooltip)\s*\(\s*(?:\w+\s*:\s*)?(['"])((?:(?!\1).)*)\1''', dotAll: true),
  // label: 'Save', tooltip: 'Back', title: 'x', hintText: ...
  RegExp(
    r'''\b(?:label|labelText|hintText|helperText|errorText|tooltip|semanticLabel|semanticsLabel|title|subtitle|message|confirmLabel|cancelLabel|actionLabel|text|content|heading|body|description|emptyText|placeholder)\s*:\s*(['"])((?:(?!\1).)*)\1''',
    dotAll: true,
  ),
];

final _word = RegExp(r'[A-Za-z]{2,}');

/// Removes `// ...` comments (outside strings, roughly) and `/* */` blocks.
String _stripComments(String line) {
  var inSingle = false, inDouble = false;
  for (var i = 0; i < line.length - 1; i++) {
    final c = line[i];
    if (c == "'" && !inDouble) inSingle = !inSingle;
    if (c == '"' && !inSingle) inDouble = !inDouble;
    if (!inSingle && !inDouble && c == '/' && line[i + 1] == '/') return line.substring(0, i);
  }
  return line;
}

/// The literal's text without `${...}` / `$name` interpolations.
String _withoutInterpolation(String s) =>
    s.replaceAll(RegExp(r'\$\{[^}]*\}'), '').replaceAll(RegExp(r'\$\w+'), '').replaceAll(RegExp(r'\\[nt]'), ' ');

List<String> findHardcodedStrings({String root = 'lib'}) {
  final offenders = <String>[];
  final files = Directory(root)
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart') && !f.path.endsWith('.steps.dart'));
  for (final file in files) {
    final path = file.path.replaceAll(r'\', '/');
    if (_ignoredFiles.keys.any(path.startsWith)) continue;
    final raw = file.readAsLinesSync();
    // Keep line structure so matches map back to line numbers.
    final ignoredLines = <int>{
      for (var i = 0; i < raw.length; i++)
        if (raw[i].contains('l10n-ignore')) i,
    };
    final lines = [
      for (final l in raw)
        l.trimLeft().startsWith('import ') || l.trimLeft().startsWith('export ') ? '' : _stripComments(l),
    ];
    final text = lines.join('\n');
    for (final pattern in _patterns) {
      for (final m in pattern.allMatches(text)) {
        final literal = m.group(2)!;
        if (!_word.hasMatch(_withoutInterpolation(literal))) continue;
        final start = '\n'.allMatches(text.substring(0, m.start)).length;
        final end = '\n'.allMatches(text.substring(0, m.end)).length;
        if (Iterable<int>.generate(end - start + 1, (i) => start + i).any(ignoredLines.contains)) continue;
        offenders.add('$path:${end + 1}: ${literal.length > 70 ? '${literal.substring(0, 70)}…' : literal}');
      }
    }
  }
  return offenders;
}

void main() {
  test('no hard-coded user-facing English strings in lib/ widgets', () {
    final offenders = findHardcodedStrings();
    expect(
      offenders,
      isEmpty,
      reason: 'Move these to l10n_parts/<area>_en.arb + _ta.arb and use context.l10n '
          '(or mark a technical/data literal with a trailing "// l10n-ignore: reason"):\n'
          '${offenders.join('\n')}',
    );
  });
}
