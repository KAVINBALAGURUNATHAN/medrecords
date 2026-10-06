/// How a value was found in the document text.
enum GroundingMatch {
  /// Written in the document after harmless normalisation only: case,
  /// whitespace, punctuation, OCR spacing ("500mg" = "500 mg").
  exact,

  /// Not written as given, but one spelling slip away from text in an OCR
  /// document ("Metformin" vs OCR "Metforrnin"), with identical digits.
  /// Never trusted as FOUND: the user must compare with the original.
  ocrVariant,

  /// Not supported by the document.
  none,
}

/// Deterministic check that an extracted value is supported by the source
/// text. Shared by every extractor that can produce text not copied
/// verbatim (LLMs) and by the hybrid merge.
///
/// Only harmless differences are normalised. Numbers must always match
/// exactly, so "500 mg" can never ground "50 mg".
class GroundingValidator {
  GroundingValidator(this.source, {this.fromOcr = false})
    : _srcNorm = norm(source),
      _srcTight = tight(source),
      _srcWords = norm(source).split(' '),
      _srcFolded = foldDigitLookalikes(norm(source));

  final String source;

  /// Spelling-tolerant matching ([GroundingMatch.ocrVariant]) is allowed
  /// only for OCR text, where the document itself may be misspelled.
  final bool fromOcr;

  final String _srcNorm;
  final String _srcTight;
  final List<String> _srcWords;
  final String _srcFolded;

  /// In words that contain a digit, the letters OCR confuses with digits
  /// (O/o -> 0, l/I/i -> 1) are read as digits: "5O0" -> "500", "l0" ->
  /// "10". Words without a digit are left alone. Input must be [norm]ed.
  static String foldDigitLookalikes(String normed) => normed
      .split(' ')
      .map((w) => RegExp(r'\d').hasMatch(w) ? w.replaceAll('o', '0').replaceAll(RegExp('[li]'), '1') : w)
      .join(' ');

  /// Lower case, punctuation (except characters that carry meaning in
  /// values: % / - . :) and repeated whitespace removed.
  static String norm(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9஀-௿%/\-.:]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Without spaces or punctuation: tolerant of OCR spacing ("Dr . A . Mehta").
  static String tight(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9஀-௿%]+'), '');

  /// True when [a] and [b] are the same value up to harmless differences.
  static bool sameValue(String a, String b) {
    final x = tight(a), y = tight(b);
    return x.isNotEmpty && x == y;
  }

  /// Written in the document (exact after normalisation).
  bool inSource(String? value) => check(value) == GroundingMatch.exact;

  GroundingMatch check(String? value) {
    if (value == null || value.trim().isEmpty) return GroundingMatch.none;
    final n = norm(value);
    if (n.isNotEmpty && _containsWholeNumbers(_srcNorm, n)) return GroundingMatch.exact;
    final t = tight(value);
    if (t.length >= 2 && _containsWholeNumbers(_srcTight, t)) return GroundingMatch.exact;
    if (fromOcr && ocrReading(value) != null) return GroundingMatch.ocrVariant;
    // Digit look-alikes (O/0, l/1): never exact, at best for the user to
    // check. Numbers must still match as whole numbers.
    final folded = foldDigitLookalikes(n);
    if (RegExp(r'\d').hasMatch(folded) && _containsWholeNumbers(_srcFolded, folded)) {
      return GroundingMatch.ocrVariant;
    }
    return GroundingMatch.none;
  }

  /// The words of the source that [value] most likely is, when the OCR text
  /// differs from it by a small spelling slip; null otherwise. Requirements:
  /// same number of words, identical digits, every word at least 4 letters
  /// long where it differs, and at most 1 edit per 5 characters.
  String? ocrReading(String value) {
    final words = norm(value).split(' ').where((w) => w.isNotEmpty).toList();
    if (words.isEmpty || tight(value).length < 5) return null;
    final digits = _digits(value);
    for (var i = 0; i + words.length <= _srcWords.length; i++) {
      final window = _srcWords.sublist(i, i + words.length);
      if (_digits(window.join(' ')) != digits) continue;
      var ok = true;
      for (var j = 0; j < words.length && ok; j++) {
        final a = words[j], b = window[j];
        if (a == b) continue;
        final allowed = (a.length > b.length ? a.length : b.length) ~/ 5;
        ok = a.length >= 4 && allowed > 0 && _distance(a, b) <= allowed;
      }
      if (ok && window.join(' ') != words.join(' ')) return window.join(' ');
    }
    return null;
  }

  /// [haystack] contains [needle] without cutting a number in the
  /// haystack: "50 mg" is not in "150 mg" or "500 mg", "5" is not in "1.5".
  static bool _containsWholeNumbers(String haystack, String needle) {
    final cutsStart = _isDigit(needle, 0), cutsEnd = _isDigit(needle, needle.length - 1);
    for (var i = haystack.indexOf(needle); i >= 0; i = haystack.indexOf(needle, i + 1)) {
      final end = i + needle.length;
      final before =
          cutsStart && (_isDigit(haystack, i - 1) || (i > 0 && haystack[i - 1] == '.' && _isDigit(haystack, i - 2)));
      final after =
          cutsEnd &&
          (_isDigit(haystack, end) || (end < haystack.length && haystack[end] == '.' && _isDigit(haystack, end + 1)));
      if (!before && !after) return true;
    }
    return false;
  }

  static bool _isDigit(String s, int i) => i >= 0 && i < s.length && s.codeUnitAt(i) >= 0x30 && s.codeUnitAt(i) <= 0x39;

  static String _digits(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');

  static int _distance(String a, String b) {
    final prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      var diag = prev[0];
      prev[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final tmp = prev[j];
        final sub = diag + (a[i - 1] == b[j - 1] ? 0 : 1);
        final del = prev[j] + 1, ins = prev[j - 1] + 1;
        prev[j] = sub < del ? (sub < ins ? sub : ins) : (del < ins ? del : ins);
        diag = tmp;
      }
    }
    return prev[b.length];
  }
}
