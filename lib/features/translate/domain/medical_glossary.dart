import 'dart:convert';

import '../../trends/domain/lab_values.dart';

/// What a glossary entry is: decides how it is used.
enum GlossaryKind {
  /// A lab test name. Shown as a Tamil name under the printed name, and
  /// never machine-translated (protected as-is in free text).
  test,

  /// A scan or procedure name.
  scan,

  /// A clinical word (fever, diabetes, after food...).
  term,
}

/// One word of assets/data/medical_terms_ta.json: an English name, the
/// Tamil name Tamil speakers use, and a one-line plain meaning (what it
/// measures / means; never an interpretation of a result or advice).
class GlossaryEntry {
  const GlossaryEntry({
    required this.key,
    required this.aliases,
    required this.tamil,
    required this.meaning,
    required this.kind,
  });

  final String key;
  final List<String> aliases;
  final String tamil;
  final String meaning;
  final GlossaryKind kind;

  /// The key and the aliases.
  Iterable<String> get names => [key, ...aliases];
}

/// A clinical word found in free text.
class GlossaryHit {
  const GlossaryHit(this.entry, this.text);

  final GlossaryEntry entry;

  /// The words as written in the text.
  final String text;
}

/// Offline, deterministic lookup of medical names in Tamil. AI-drafted
/// data: needs native-speaker / medical review (see README).
///
/// Matching uses the same rules as trends ([normalizeTestName]): case,
/// spacing and punctuation are ignored and a trailing specimen
/// (", SERUM") is dropped. A URINE specimen is kept as part of the key
/// ("Glucose, Urine" looks up "Urine Glucose" first), so a urine test is
/// never explained as a blood test unless the general entry is
/// specimen-neutral. Names that would match two different entries are
/// dropped (no guess).
class MedicalGlossary {
  MedicalGlossary(Iterable<GlossaryEntry> entries) {
    final owners = <String, Set<GlossaryEntry>>{};
    for (final e in entries) {
      _entries.add(e);
      for (final name in e.names) {
        final k = glossaryKey(name);
        if (k.isEmpty) continue;
        (owners[k] ??= {}).add(e);
      }
    }
    for (final MapEntry(:key, :value) in owners.entries) {
      if (value.length == 1) {
        _byKey[key] = value.single;
      } else {
        _ambiguous.add(key);
      }
    }
    for (final MapEntry(:key, :value) in _byKey.entries) {
      if (value.kind == GlossaryKind.test) continue;
      // Phrases for finding clinical words in free text, by word count.
      for (final name in value.names) {
        final words = _words(name);
        if (words.isEmpty || glossaryKey(name) != key) continue;
        final phrase = words.join(' ');
        // Short abbreviations mean different things in free text ("OD" is
        // also "right eye"): only a few well-known ones are looked for.
        if ((phrase.length <= 2 && !_shortAllowed.contains(phrase)) || _notInFreeText.contains(phrase)) continue;
        _phrases[phrase] = value;
        if (words.length > _longestPhrase) _longestPhrase = words.length;
      }
    }
  }

  factory MedicalGlossary.fromJson(String text) {
    final json = jsonDecode(text) as Map<String, Object?>;
    final list = (json['entries'] as List).cast<Map<String, Object?>>();
    return MedicalGlossary([
      for (final m in list)
        GlossaryEntry(
          key: m['key'] as String,
          aliases: ((m['aliases'] as List?) ?? const []).cast<String>(),
          tamil: m['ta'] as String,
          meaning: m['meaning'] as String,
          kind: GlossaryKind.values.byName((m['kind'] as String?) ?? 'term'),
        ),
    ]);
  }

  static const assetPath = 'assets/data/medical_terms_ta.json';

  final _entries = <GlossaryEntry>[];
  final _byKey = <String, GlossaryEntry>{};
  final _ambiguous = <String>{};
  final _phrases = <String, GlossaryEntry>{};
  var _longestPhrase = 1;

  List<GlossaryEntry> get entries => List.unmodifiable(_entries);

  /// Keys that two entries share (dropped). Empty for the bundled file.
  Set<String> get ambiguousKeys => Set.unmodifiable(_ambiguous);

  /// The entry for a test or scan name as printed, or null. Tries the name,
  /// then the readable name ([displayTestName]: "eGFR - ESTIMATED ..." ->
  /// "eGFR"), then without a bracketed part, then the bracketed part
  /// ("Haemoglobin (Hb)").
  GlossaryEntry? lookup(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;
    final bracket = _bracket.firstMatch(trimmed);
    final candidates = [
      trimmed,
      displayTestName(trimmed),
      if (bracket != null) trimmed.replaceAll(_bracket, ' ').trim(),
      if (bracket != null) bracket.group(1)!,
    ];
    for (final c in candidates) {
      final e = _byKey[glossaryKey(c)];
      if (e != null) return e;
    }
    return null;
  }

  /// Clinical words and scan names (not test names) in free text, in the
  /// order they appear, each entry once. Whole words only; the longest
  /// phrase wins ("after food" before "food").
  List<GlossaryHit> findTerms(String text) {
    final tokens = _wordPattern.allMatches(text).toList();
    final out = <GlossaryHit>[];
    final seen = <GlossaryEntry>{};
    var i = 0;
    while (i < tokens.length) {
      var matched = 0;
      for (var n = _longestPhrase; n >= 1 && matched == 0; n--) {
        if (i + n > tokens.length) continue;
        final phrase = [for (final t in tokens.sublist(i, i + n)) t[0]!.toLowerCase()].join(' ');
        final entry = _phrases[phrase];
        if (entry == null) continue;
        matched = n;
        if (seen.add(entry)) out.add(GlossaryHit(entry, text.substring(tokens[i].start, tokens[i + n - 1].end)));
      }
      i += matched == 0 ? 1 : matched;
    }
    return out;
  }

  /// Every test name and alias (to keep them untranslated).
  Iterable<String> get testNames sync* {
    for (final e in _entries) {
      if (e.kind == GlossaryKind.test) yield* e.names;
    }
  }
}

const _shortAllowed = {'bp', 'tb', 'dm'};
const _notInFreeText = {'nil', 'ref', 'cont', 'iv', 'im', 'hs', 'pc', 'ac', 'op', 'od', 'cap', 'caps', 'cut'};

final _bracket = RegExp(r'\(([^)]*)\)');
final _wordPattern = RegExp(r"[A-Za-z0-9][A-Za-z0-9'\-]*");

List<String> _words(String s) => [for (final m in _wordPattern.allMatches(s)) m[0]!.toLowerCase()];

/// Key for matching: [normalizeTestName], with a urine specimen kept as a
/// "urine" prefix.
String glossaryKey(String name) {
  final base = normalizeTestName(name);
  if (base.isEmpty) return '';
  if (specimenOf(name) == 'urine' && !base.startsWith('urine')) return 'urine$base';
  return base;
}
