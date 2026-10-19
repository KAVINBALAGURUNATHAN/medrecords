/// Matching hospital / clinic names as people and OCR write them.
///
/// The key decides when two printed names are the SAME hospital
/// ("Apollo Hospitals Pvt. Ltd." and "APOLLO HOSPITAL"). It is stored in
/// `hospitals.match_key` (unique), so changing these rules changes which
/// names are merged automatically from then on; existing hospitals keep
/// their stored key until renamed.
library;

/// Company-form words dropped from the END of a name (repeatedly).
const _trailingNoise = {
  'pvt', 'private', 'ltd', 'limited', 'llp', 'inc', 'co', 'pvtltd', //
};

/// Word spellings folded to one form.
const _wordForms = {
  'hospitals': 'hospital',
  'hosp': 'hospital',
  'hsptl': 'hospital',
  'clinics': 'clinic',
  'centre': 'center',
  'centres': 'center',
  'centers': 'center',
  'labs': 'lab',
  'laboratories': 'laboratory',
  'diagnostics': 'diagnostic',
};

final _punctuation = RegExp(r'[^\p{L}\p{N}\s]', unicode: true);
final _spaces = RegExp(r'\s+');
final _letter = RegExp(r'\p{L}', unicode: true);

/// The normalised key of a hospital name: lowercase, punctuation removed,
/// spaces collapsed, OCR look-alikes inside words fixed (0 -> o, 1 / | -> l
/// in a word that also has letters), common spellings folded
/// ("hospitals" -> "hospital", "centre" -> "center"), a leading "the" and
/// trailing company forms ("pvt ltd", "private limited", "ltd") dropped.
/// Empty for a blank name.
String hospitalMatchKey(String name) {
  final cleaned = name.toLowerCase().replaceAll('|', 'l').replaceAll('&', ' and ').replaceAll(_punctuation, ' ');
  var words = [
    for (final w in cleaned.split(_spaces))
      if (w.isNotEmpty) _fixWord(w),
  ];
  if (words.isEmpty) return '';
  final all = words;
  while (words.length > 1 && words.first == 'the') {
    words = words.sublist(1);
  }
  while (words.length > 1 && _trailingNoise.contains(words.last)) {
    words = words.sublist(0, words.length - 1);
  }
  // A name made only of company words keeps them (never an empty key).
  if (words.length == 1 && _trailingNoise.contains(words.single)) words = all;
  return words.join(' ');
}

String _fixWord(String w) {
  var word = w;
  if (_letter.hasMatch(word)) {
    word = word.replaceAll('0', 'o').replaceAll('1', 'l');
  }
  return _wordForms[word] ?? word;
}

/// Levenshtein distance between two keys (small strings only).
int editDistance(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0);
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      final del = prev[j] + 1;
      final ins = cur[j - 1] + 1;
      final sub = prev[j - 1] + cost;
      cur[j] = del < ins ? (del < sub ? del : sub) : (ins < sub ? ins : sub);
    }
    prev = cur;
  }
  return prev[b.length];
}

/// Largest edit distance between two keys that is still shown as a
/// possible match ("Did you mean ...?"): none for short names, 1 from 5
/// characters, 2 from 10. Suggestions only; never merged automatically.
int similarityThreshold(String key) => key.length >= 10 ? 2 : (key.length >= 5 ? 1 : 0);

/// True when [a] and [b] are close enough to suggest as the same hospital.
bool keysSimilar(String a, String b) {
  if (a.isEmpty || b.isEmpty) return false;
  final limit = similarityThreshold(a.length < b.length ? a : b);
  if ((a.length - b.length).abs() > limit) return false;
  return editDistance(a, b) <= limit;
}
