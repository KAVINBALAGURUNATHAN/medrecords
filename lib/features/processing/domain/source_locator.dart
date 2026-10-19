/// Where a value appears in a document's text, for showing the user the
/// evidence behind an extracted field.
class SourceMatch {
  const SourceMatch({required this.lineNumber, required this.line, required this.start, required this.end});

  /// 1-based line number in the document text.
  final int lineNumber;

  /// The whole line, as read from the document.
  final String line;

  /// The matched part of [line] is `line.substring(start, end)`.
  final int start;
  final int end;
}

/// Finds a value in the document text, tolerating only harmless
/// differences (case, spacing, punctuation between words), so the line the
/// value came from can be shown with the value highlighted.
class SourceLocator {
  SourceLocator(String source) : _lines = source.split(RegExp(r'\r?\n'));

  final List<String> _lines;

  static final _word = RegExp(r'[A-Za-z0-9஀-௿%]+');

  /// Up to [max] lines containing [value], in document order. Empty when
  /// the value is not written in the text (e.g. typed by the user).
  List<SourceMatch> find(String value, {int max = 3}) {
    final pattern = _patternFor(value);
    if (pattern == null) return const [];
    final out = <SourceMatch>[];
    for (final (i, line) in _lines.indexed) {
      final m = pattern.firstMatch(line);
      if (m == null) continue;
      out.add(SourceMatch(lineNumber: i + 1, line: line, start: m.start, end: m.end));
      if (out.length == max) break;
    }
    return out;
  }

  /// Like [find], for a value that may be wrapped over up to [span] lines
  /// ("eGFR - ESTIMATED GLOMERULAR" / "FILTRATION RATE"). Each match starts
  /// on its [SourceMatch.lineNumber]; [SourceMatch.line] is that line joined
  /// with the following ones (so a value printed after the wrapped name can
  /// be checked in it). Single-line matches are found too.
  List<SourceMatch> findWrapped(String value, {int span = 3, int max = 3}) {
    final pattern = _patternFor(value);
    if (pattern == null) return const [];
    final out = <SourceMatch>[];
    for (var i = 0; i < _lines.length; i++) {
      final joined = _lines.sublist(i, (i + span).clamp(0, _lines.length)).join(' ');
      final m = pattern.firstMatch(joined);
      // Only where the value starts on this line (not a later one).
      if (m == null || m.start >= _lines[i].length) continue;
      out.add(SourceMatch(lineNumber: i + 1, line: joined, start: m.start, end: m.end));
      if (out.length == max) break;
    }
    return out;
  }

  /// Words of [value] in order, separated by anything that is not a letter
  /// or digit ("500mg" = "500 mg", "Dr.A.Rao" = "Dr. A. Rao"); whole numbers
  /// only. Null when [value] has no words.
  static RegExp? _patternFor(String value) {
    final words = _word.allMatches(value).map((m) => RegExp.escape(m[0]!)).toList();
    if (words.isEmpty) return null;
    return RegExp(
      '(?<![A-Za-z0-9])${words.join(r'[^A-Za-z0-9]*')}(?![0-9])',
      caseSensitive: false,
    );
  }
}
