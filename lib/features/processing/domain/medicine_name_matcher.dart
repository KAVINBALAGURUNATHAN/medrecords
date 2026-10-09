import 'dart:math';

/// A spelling the user may have meant. Only ever shown as a suggestion
/// ("Did you mean ...?"); applying it is the user's choice, and the value
/// still has to be confirmed.
class MedicineSuggestion {
  const MedicineSuggestion(this.name, this.score);

  /// As written in the bundled list, e.g. "Mucolite SR".
  final String name;

  /// Similarity 0-1 (1 = same after normalisation).
  final double score;

  @override
  String toString() => 'MedicineSuggestion($name, ${score.toStringAsFixed(2)})';
}

/// Fuzzy lookup of a medicine name read by OCR or from handwriting in a
/// small bundled list of common names (assets/data/medicine_names.txt:
/// Indian brand names and generic names, curated by hand, NOT an
/// authoritative drug database, no dosing information).
///
/// Works on-device for any source. It only SUGGESTS: it never changes a
/// value itself. Safety rules:
/// - the numbers in a name (strength such as "650") must be identical, so a
///   suggestion can never change a dose;
/// - short or number-only words are never matched, and a different first
///   letter needs a very close match;
/// - a name that is already in the list (ignoring case, spacing,
///   punctuation and a "Tab"/"Cap" prefix) gets no suggestion;
/// - when two different list names are about equally close, nothing is
///   suggested.
class MedicineNameMatcher {
  MedicineNameMatcher(Iterable<String> names) {
    for (final raw in names) {
      final name = raw.trim();
      if (name.isEmpty) continue;
      final key = normalise(name);
      if (key.isEmpty || _byKey.containsKey(key)) continue;
      _byKey[key] = name;
      _entries.add(_Entry(name, key, _fold(key), _numbers(key)));
    }
  }

  /// One name per line; blank lines and lines starting with # are ignored.
  factory MedicineNameMatcher.fromListText(String text) => MedicineNameMatcher(
    text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty && !l.startsWith('#')),
  );

  /// Bundled list asset (see the class comment).
  static const assetPath = 'assets/data/medicine_names.txt';

  /// Suggest only at or above this similarity.
  static const threshold = 0.8;

  /// Needed when the first letter differs.
  static const firstLetterThreshold = 0.9;

  /// Two candidates closer than this are ambiguous: no suggestion.
  static const ambiguityMargin = 0.03;

  final _entries = <_Entry>[];
  final _byKey = <String, String>{};

  int get length => _entries.length;

  /// The list contains [name] (after normalisation).
  bool isKnown(String name) => _byKey.containsKey(normalise(name));

  /// A close list name that differs from [name], or null. Never returns a
  /// name with different numbers (strength) than [name].
  MedicineSuggestion? suggest(String name) {
    final key = normalise(name);
    if (key.isEmpty || _byKey.containsKey(key)) return null;
    final letters = key.replaceAll(RegExp(r'[^a-z]'), '').length;
    if (letters < 3) return null;
    final folded = _fold(key);
    final numbers = _numbers(key);

    _Entry? best;
    var bestScore = 0.0;
    var secondScore = 0.0;
    for (final e in _entries) {
      if (!_sameNumbers(e.numbers, numbers)) continue;
      // Cheap length filter: a 20% similarity gap cannot be closed.
      final maxLen = max(e.folded.length, folded.length);
      if ((e.folded.length - folded.length).abs() > maxLen * (1 - threshold) + 1) continue;
      final score = similarity(folded, e.folded, alreadyFolded: true);
      if (score > bestScore) {
        secondScore = bestScore;
        best = e;
        bestScore = score;
      } else if (score > secondScore) {
        secondScore = score;
      }
    }
    if (best == null || bestScore < threshold) return null;
    // A different first letter is rare in a misreading ("Tablet" is not
    // "Rablet"): only a very close name is suggested then.
    if (best.folded[0] != folded[0] && bestScore < firstLetterThreshold) return null;
    if (secondScore >= bestScore - ambiguityMargin) return null;
    return MedicineSuggestion(best.name, bestScore);
  }

  /// Lower case, letters/digits/spaces only, without a leading dosage-form
  /// word ("Tab.", "Cap", "Syp", "Inj"...) and without unit words after a
  /// number ("650 mg" -> "650").
  static String normalise(String s) {
    var t = s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
    t = t.replaceFirst(RegExp(r'^(?:tab|tabs|tablet|cap|caps|capsule|syp|syr|syrup|inj|susp|oint|t|c)\s+'), '');
    t = t.replaceAllMapped(RegExp(r'(\d)\s*(?:mg|mcg|ml|g|gm|iu)\b'), (m) => m.group(1)!);
    return t.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Similarity 0-1 of two names: 1 - (OCR-aware edit distance / longer
  /// length). Spaces are ignored ("Montek LC" = "MontekLC").
  static double similarity(String a, String b, {bool alreadyFolded = false}) {
    final x = alreadyFolded ? a : _fold(normalise(a));
    final y = alreadyFolded ? b : _fold(normalise(b));
    final len = max(x.length, y.length);
    if (len == 0) return 0;
    return 1 - _distance(x, y) / len;
  }

  // ------------------------------------------------------------ internals

  /// Letters that OCR / handwriting readers confuse are folded to one form
  /// (digits inside a word: "Shelca1" -> "shelcal"; "rn" -> "m"); spaces are
  /// removed. Digits standing alone are kept (they are a strength).
  static String _fold(String key) {
    final t = key.replaceAllMapped(RegExp(r'[a-z0-9]+'), (m) {
      final w = m.group(0)!;
      // A number ("650", or a misread "65o") becomes digits; a word with
      // stray digits ("Shelca1") becomes letters.
      if (_isNumberLike(w)) return _asDigits(w);
      return w
          .replaceAll('0', 'o')
          .replaceAll('1', 'l')
          .replaceAll('5', 's')
          .replaceAll('8', 'b')
          .replaceAll('rn', 'm')
          .replaceAll('vv', 'w')
          .replaceAll('i', 'l')
          .replaceAll('j', 'l');
    });
    return t.replaceAll(' ', '');
  }

  /// Number tokens of a normalised name, e.g. "dolo 650" -> ["650"].
  /// A word with digits and letters mixed ("65o", "shelca1") is treated as
  /// a misread number when it is mostly digits.
  static List<String> _numbers(String key) => [
    for (final w in key.split(' '))
      if (_isNumberLike(w)) _asDigits(w),
  ];

  /// Mostly digits: a number, possibly with a misread digit ("65o", "4o").
  static bool _isNumberLike(String w) {
    final digits = w.replaceAll(RegExp(r'[^0-9]'), '').length;
    return digits > 0 && digits * 2 > w.length;
  }

  /// "65o" -> "650", "1l" -> "11": letters that look like digits.
  static String _asDigits(String w) =>
      w.replaceAll('o', '0').replaceAll(RegExp('[li]'), '1').replaceAll('s', '5').replaceAll('b', '8');

  static bool _sameNumbers(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Pairs that are often confused in handwriting / OCR after folding:
  /// substituting one for the other costs less than a full edit.
  static const _confusable = {
    'ao', 'oa', 'ec', 'ce', 'ea', 'ae', 'uv', 'vu', 'nh', 'hn', 'mn', 'nm', 'rn', 'nr', 'gq', 'qg', 'tf', 'ft',
    'co', 'oc', 'ur', 'ru', 'kh', 'hk', 'yv', 'vy', 'dl', 'ld',
    // Cursive capitals: R/L, J/T, S/L.
    'rl', 'lr', 'jt', 'tj', 'sl', 'ls',
  };
  static const _confusableCost = 0.4;

  static double _distance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length.toDouble();
    if (b.isEmpty) return a.length.toDouble();
    var prev = List<double>.generate(b.length + 1, (j) => j.toDouble());
    var cur = List<double>.filled(b.length + 1, 0);
    var before = List<double>.filled(b.length + 1, 0);
    for (var i = 1; i <= a.length; i++) {
      cur[0] = i.toDouble();
      for (var j = 1; j <= b.length; j++) {
        final ca = a[i - 1], cb = b[j - 1];
        final sub = ca == cb ? 0.0 : (_confusable.contains('$ca$cb') ? _confusableCost : 1.0);
        var d = min(min(prev[j] + 1, cur[j - 1] + 1), prev[j - 1] + sub);
        // Two neighbouring letters swapped ("Sinarset") is one edit.
        if (i > 1 && j > 1 && ca == b[j - 2] && a[i - 2] == cb) d = min(d, before[j - 2] + 1);
        cur[j] = d;
      }
      final t = before;
      before = prev;
      prev = cur;
      cur = t;
    }
    return prev[b.length];
  }
}

class _Entry {
  const _Entry(this.name, this.key, this.folded, this.numbers);

  final String name;
  final String key;
  final String folded;
  final List<String> numbers;
}
