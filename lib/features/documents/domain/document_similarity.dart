/// "Same document, different file": a re-scan, another photo or a renamed
/// PDF of a report already saved has a different SHA-256, but nearly the
/// same text. Pure rules, no database.
///
/// The fingerprint is computed on the fly (no column holds it; schema v19
/// is unchanged) and only against the same person's documents of the same
/// type and event date (filtered in SQL), so all documents are never
/// scanned. It only ever leads to a warning, never to a block.
library;

/// Word pairs (2-word shingles): one OCR misread changes at most two
/// shingles, so a re-scan of the same page stays similar, while two
/// different reports that share a letterhead do not.
const nearDuplicateShingleSize = 2;

/// Jaccard similarity of the shingle sets at or above which two texts are
/// treated as the same document. 0.85 tolerates the OCR noise of a re-scan
/// (about 1 misread word in 15) but not a different set of results: a
/// 70-word report with 4 of its values changed scores about 0.79, and two
/// different panels of the same day (blood count, liver tests) far less.
const nearDuplicateThreshold = 0.85;

/// Texts with fewer distinct shingles than this are too short to judge
/// (a photo with a heading only); never reported as duplicates.
const nearDuplicateMinShingles = 15;

final _nonWord = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);

/// Lower case, every run of punctuation or spacing turned into one space.
/// Digits are kept: values are what tell two reports apart.
String normalizeDocumentText(String text) => text.toLowerCase().replaceAll(_nonWord, ' ').trim();

/// The set of [size]-word shingles of [text] after [normalizeDocumentText].
Set<String> wordShingles(String text, {int size = nearDuplicateShingleSize}) {
  final normalized = normalizeDocumentText(text);
  if (normalized.isEmpty) return const {};
  final words = normalized.split(' ');
  if (words.length < size) return {words.join(' ')};
  return {for (var i = 0; i + size <= words.length; i++) words.sublist(i, i + size).join(' ')};
}

/// Jaccard similarity (0..1) of the shingles of [a] and [b]; null when
/// either is too short to judge ([nearDuplicateMinShingles]).
double? documentTextSimilarity(String a, String b) {
  final x = wordShingles(a), y = wordShingles(b);
  if (x.length < nearDuplicateMinShingles || y.length < nearDuplicateMinShingles) return null;
  final common = x.intersection(y).length;
  return common / (x.length + y.length - common);
}

/// [a] and [b] look like the same document read twice.
bool looksLikeSameDocument(String a, String b) => (documentTextSimilarity(a, b) ?? 0) >= nearDuplicateThreshold;
