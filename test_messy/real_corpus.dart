// TESTING/BENCHMARK ONLY: PRIVATE real-document corpus.
//
// The owner keeps REAL medical documents in test_messy/real/ (git-ignored,
// never committed) together with a hand-checked answer key per document.
// This file loads them as MessyDoc so the existing scoring
// (messy_documents_test.dart / extractor_comparison_test.dart) can be used.
// Step-by-step guide: test_messy/REAL_DOCS_README.md
//
// Per document, in the folder (default test_messy/real, override REAL_DIR):
//   <name>.pdf | <name>.jpg | <name>.jpeg | <name>.png   the document
//   <name>.txt            optional: text to use instead of extraction (e.g.
//                         OCR text copied from the phone). REQUIRED for images
//                         and scanned PDFs: OCR is ML Kit (Android only), so on
//                         the PC only PDFs with a text layer can be read.
//   <name>.answers.json   the answer key (only these are scored)
//   <name>.answers.draft.json   written by real_draft_test.dart; check every
//                         value, fix it, then rename to <name>.answers.json
//
// Privacy: nothing here prints document text or values, only counts and
// file names. [assertPrivate] refuses to run when the folder could be
// committed (inside a git work tree but not ignored, or containing tracked
// files).

import 'dart:convert';
import 'dart:io';

import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';
import 'package:pdfrx/pdfrx.dart';

import 'schema.dart';

const defaultRealDir = 'test_messy/real';

/// The real-document folder: REAL_DIR, or test_messy/real.
String realDir() {
  final env = Platform.environment['REAL_DIR'];
  return (env == null || env.trim().isEmpty) ? defaultRealDir : env.trim();
}

/// Same threshold as LocalDocumentTextExtractor: fewer letters/digits per
/// page than this means a scanned PDF (the app would run OCR on it).
const _minCharsPerPage = 40;

const _imageExt = ['.jpg', '.jpeg', '.png'];

// ------------------------------------------------------------- privacy

/// Throws unless [dir] is safe for real medical documents: either outside
/// any git work tree, or git-ignored and with no tracked files in it.
void assertPrivate(String dir) {
  final d = Directory(dir);
  if (!d.existsSync()) {
    throw StateError('Real-document folder "$dir" does not exist. See test_messy/REAL_DOCS_README.md.');
  }
  final abs = d.absolute.path;
  final top = Process.runSync('git', ['rev-parse', '--show-toplevel'], workingDirectory: abs);
  if (top.exitCode != 0) return; // not inside any git repository
  final ignored = Process.runSync('git', ['check-ignore', '-q', '$abs${Platform.pathSeparator}'], workingDirectory: abs);
  if (ignored.exitCode != 0) {
    throw StateError(
      'REFUSING TO RUN: "$dir" is inside a git repository but is NOT git-ignored, so real medical '
      'documents could be committed. Add the folder to .gitignore first '
      '(the repo ignores test_messy/real/).',
    );
  }
  final tracked = Process.runSync('git', ['ls-files', '--', '.'], workingDirectory: abs);
  if (tracked.exitCode != 0 || (tracked.stdout as String).trim().isNotEmpty) {
    throw StateError(
      'REFUSING TO RUN: files inside "$dir" are tracked by git. Remove them from the index '
      '(git rm --cached) and from history before using this folder.',
    );
  }
}

// --------------------------------------------------------------- files

class RealDocFiles {
  RealDocFiles(this.name);

  final String name;
  File? pdf;
  File? image;
  File? txt;
  File? answers;
  File? draft;

  File? get source => pdf ?? image;
}

/// Groups the folder's files by document name. Report files, the LLM cache
/// and anything unrecognised are ignored.
List<RealDocFiles> scanRealDir(String dir) {
  final byName = <String, RealDocFiles>{};
  for (final f in Directory(dir).listSync().whereType<File>()) {
    final base = f.uri.pathSegments.last;
    final lower = base.toLowerCase();
    String? name;
    void set(String suffix, void Function(RealDocFiles d) assign) {
      if (name != null || !lower.endsWith(suffix)) return;
      name = base.substring(0, base.length - suffix.length);
      if (name!.isEmpty) return;
      assign(byName.putIfAbsent(name!, () => RealDocFiles(name!)));
    }

    set('.answers.draft.json', (d) => d.draft = f);
    set('.answers.json', (d) => d.answers = f);
    set('.pdf', (d) => d.pdf = f);
    for (final ext in _imageExt) {
      set(ext, (d) => d.image = f);
    }
    // Only a .txt that belongs to a document counts as its text.
    if (name == null && lower.endsWith('.txt')) {
      final n = base.substring(0, base.length - 4);
      byName.putIfAbsent(n, () => RealDocFiles(n)).txt = f;
    }
  }
  return byName.values.where((d) => d.source != null || d.txt != null).toList()
    ..sort((a, b) => a.name.compareTo(b.name));
}

bool _pdfrxReady = false;

/// Text the extractor receives: the sidecar .txt if present, else the PDF
/// text layer exactly like the app (pdfrx loadStructuredText().fullText per
/// page, pages joined by a blank line). Null when it cannot be read on the
/// PC (image or scanned PDF without .txt); [onSkip] gets a reason without
/// any document content.
Future<String?> realDocText(RealDocFiles d, {void Function(String reason)? onSkip}) async {
  if (d.txt != null) return d.txt!.readAsStringSync();
  if (d.pdf != null) {
    if (!_pdfrxReady) {
      await pdfrxInitialize();
      _pdfrxReady = true;
    }
    final PdfDocument doc;
    try {
      doc = await PdfDocument.openFile(d.pdf!.path);
    } catch (e) {
      onSkip?.call('PDF could not be opened (${e.runtimeType}); add ${d.name}.txt with its text');
      return null;
    }
    try {
      final pages = <String>[];
      for (final p in doc.pages) {
        pages.add((await p.loadStructuredText()).fullText);
      }
      final meaningful = pages.join().replaceAll(RegExp(r'[^A-Za-z0-9]'), '').length;
      if (pages.isEmpty || meaningful < _minCharsPerPage * pages.length) {
        onSkip?.call('scanned PDF without a text layer (the app would use OCR); add ${d.name}.txt with its text');
        return null;
      }
      return pages.join('\n\n');
    } finally {
      await doc.dispose();
    }
  }
  onSkip?.call('image without ${d.name}.txt (OCR is Android-only); add the text as ${d.name}.txt');
  return null;
}

// ---------------------------------------------------------- answer key

Object? _unwrap(Object? v) => v is Map ? v['value'] : v;

Expect _expect(Object? v, String where) {
  if (v == null) return const Expect.ignore();
  if (v is! Map) throw FormatException('$where: expected an object {"expect": ..., "value": ...}');
  final kind = v['expect'];
  final value = v['value'];
  if (value != null && value is! String) throw FormatException('$where: "value" must be text or null');
  switch (kind) {
    case 'found':
      if (value == null || value.trim().isEmpty) throw FormatException('$where: "found" needs a value');
      return Expect.found(value);
    case 'missing':
      return const Expect.missing();
    case 'uncertain':
      return Expect.uncertain(value);
    case 'ignore':
      return const Expect.ignore();
    default:
      throw FormatException('$where: "expect" must be found | missing | uncertain | ignore');
  }
}

/// Medicine sub-fields also accept a plain string (found) or null (missing).
Expect _subExpect(Map m, String key, String where) {
  if (!m.containsKey(key)) return const Expect.ignore();
  final v = m[key];
  if (v == null) return const Expect.missing();
  if (v is String) return Expect.found(v);
  return _expect(v, '$where.$key');
}

String? _str(Object? v, String where) {
  final u = _unwrap(v);
  if (u == null) return null;
  if (u is! String) throw FormatException('$where must be text');
  return u;
}

bool _bool(Object? v, bool fallback, String where) {
  final u = _unwrap(v);
  if (u == null) return fallback;
  if (u is! bool) throw FormatException('$where must be true or false');
  return u;
}

/// Number of entries still marked "review": true (left over from a draft).
int countReviewFlags(Object? json) => switch (json) {
  Map m => (m['review'] == true ? 1 : 0) + m.values.fold(0, (a, v) => a + countReviewFlags(v)),
  List l => l.fold(0, (a, v) => a + countReviewFlags(v)),
  _ => 0,
};

/// Builds a MessyDoc from an answer key. Error messages name the file and
/// field only, never values.
MessyDoc docFromAnswers(String id, String text, Map<String, Object?> j) {
  final w = '$id.answers.json';
  final typeName = _str(j['document_type'], '$w document_type');
  if (typeName == null || !DocumentType.values.any((t) => t.name == typeName)) {
    throw FormatException(
      '$w: document_type must be one of ${DocumentType.values.map((t) => t.name).join(', ')}',
    );
  }
  List<T>? list<T>(String key, T Function(Map m, String where) f) {
    final v = j[key];
    if (v == null) return null;
    if (v is! List) throw FormatException('$w: $key must be a list or null');
    return [
      for (final (i, e) in v.indexed)
        if (e is Map) f(e, '$w $key[$i]') else throw FormatException('$w: $key[$i] must be an object'),
    ];
  }

  String key(Map m, String where) {
    final k = m['name_key'];
    if (k is! String || k.trim().isEmpty) throw FormatException('$where: name_key is required');
    return k.trim().toLowerCase();
  }

  return MessyDoc(
    id: id,
    description: _str(j['description'], '$w description') ?? 'Real document (private)',
    categories: const [],
    text: text,
    expectedType: DocumentType.fromName(typeName),
    typeClear: _bool(j['type_clear'], true, '$w type_clear'),
    fromOcr: _bool(j['from_ocr'], false, '$w from_ocr'),
    doctor: _expect(j['doctor'], '$w doctor'),
    hospital: _expect(j['hospital'], '$w hospital'),
    patient: _expect(j['patient'], '$w patient'),
    date: _expect(j['date'], '$w date'),
    diagnosis: _expect(j['diagnosis'], '$w diagnosis'),
    followUp: _expect(j['follow_up'], '$w follow_up'),
    medicines: list(
      'medicines',
      (m, where) => ExpectedMedicine(
        nameKey: key(m, where),
        dosage: _subExpect(m, 'dosage', where),
        frequency: _subExpect(m, 'frequency', where),
        duration: _subExpect(m, 'duration', where),
        instructions: _subExpect(m, 'instructions', where),
        uncertain: _bool(m['uncertain'], false, '$where.uncertain'),
      ),
    ),
    labResults: list('lab_results', (m, where) {
      final value = _str(m['value'], '$where.value');
      if (value == null) throw FormatException('$where: value is required');
      return ExpectedLab(
        nameKey: key(m, where),
        value: value,
        unit: _str(m['unit'], '$where.unit'),
        range: _str(m['range'], '$where.range'),
        uncertain: _bool(m['uncertain'], false, '$where.uncertain'),
      );
    }),
  );
}

/// Loads every document that has a `<name>.answers.json`. Refuses to run on
/// a folder that is not private (see [assertPrivate]). Prints only file
/// names and counts.
Future<List<MessyDoc>> loadRealCorpus({String? dir}) async {
  final root = dir ?? realDir();
  assertPrivate(root);
  final docs = <MessyDoc>[];
  var noKey = 0;
  for (final d in scanRealDir(root)) {
    if (d.answers == null) {
      noKey++;
      continue;
    }
    final text = await realDocText(d, onSkip: (why) => _log('skipped ${d.name}: $why'));
    if (text == null) continue;
    final json = jsonDecode(d.answers!.readAsStringSync());
    if (json is! Map<String, Object?>) throw FormatException('${d.name}.answers.json must be a JSON object');
    final left = countReviewFlags(json);
    if (left > 0) _log('note: ${d.name}.answers.json still has $left entr${left == 1 ? 'y' : 'ies'} marked "review": true');
    docs.add(docFromAnswers(d.name, text, json));
  }
  _log(
    'real corpus: ${docs.length} document(s) with an answer key'
    '${noKey == 0 ? '' : '; $noKey without one (run real_draft_test.dart, then check and rename the drafts)'}',
  );
  return docs;
}

// --------------------------------------------------------------- drafts

const draftInstructions =
    'DRAFT made by the rule-based extractor: it WILL contain mistakes. Open the document and check EVERY value '
    'against it. For each field set "expect" to found (clearly written: put the exact value), missing (not in the '
    'document), uncertain (present but unreadable/ambiguous) or ignore (do not score). Dates are yyyy-mm-dd. '
    'Add medicines/lab rows the extractor missed and delete rows it invented. name_key is one lower-case word '
    'that must appear in the medicine/test name. document_type is one of: '
    'prescription, labReport, doctorVisit, scan, dischargeSummary, appointment, invoice, vaccination, referral, other. '
    'When everything is checked, rename this file from <name>.answers.draft.json to <name>.answers.json '
    '("review" flags may stay; they are ignored).';

const _formWords = {
  'tab', 'tabs', 'tablet', 'tablets', 'cap', 'caps', 'capsule', 'capsules', 'syp', 'syrup', 'inj', 'injection', //
  'oint', 'ointment', 'drop', 'drops', 'cream', 'gel', 'susp', 'suspension', 'sachet', 'powder', 'lotion',
};

/// Lower-case word identifying a medicine: first word of its name that is
/// not a dosage form or a number.
String nameKeyFor(String name) {
  final words = name.toLowerCase().split(RegExp(r'[^a-z]+')).where((w) => w.length >= 3);
  return words.firstWhere((w) => !_formWords.contains(w), orElse: () => words.firstOrNull ?? name.toLowerCase());
}

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Map<String, Object?> _field(ExtractedField<Object> f, String? Function(Object v) show) => {
  'expect': switch (f.status) {
    ExtractionStatus.found => 'found',
    ExtractionStatus.uncertain => 'uncertain',
    ExtractionStatus.missing => 'missing',
  },
  'value': f.value == null ? null : show(f.value!),
  'review': true,
};

Map<String, Object?> _sub(String? v) => {'expect': v == null ? 'missing' : 'found', 'value': v};

/// Answer-key draft pre-filled from [r]; every entry is marked for review.
Map<String, Object?> draftFromRecord(ExtractedRecord r, {required bool fromOcr}) {
  final followUp = r.followUpDate.isMissing
      ? _field(r.followUpInstructions, (v) => '$v')
      : _field(r.followUpDate, (v) => _iso(v as DateTime));
  return {
    '_instructions': draftInstructions,
    'description': {'value': 'Real document (private)', 'review': true},
    'document_type': {'value': (r.type.value ?? DocumentType.other).name, 'review': true},
    'type_clear': {'value': !r.type.isUncertain, 'review': true},
    'from_ocr': {'value': fromOcr, 'review': true},
    'doctor': _field(r.doctor, (v) => '$v'),
    'hospital': _field(r.hospital, (v) => '$v'),
    'patient': _field(r.patientName, (v) => '$v'),
    'date': _field(r.date, (v) => _iso(v as DateTime)),
    'diagnosis': _field(r.diagnosis, (v) => '$v'),
    'follow_up': followUp,
    'medicines': [
      for (final m in r.medicines)
        {
          'name_key': nameKeyFor(m.value.name),
          'dosage': _sub(m.value.dosage),
          'frequency': _sub(m.value.frequency),
          'duration': _sub(m.value.duration),
          'instructions': _sub(m.value.instructions),
          'uncertain': m.isUncertain,
          'review': true,
        },
    ],
    'lab_results': [
      for (final t in r.labResults)
        {
          'name_key': t.value.testName.toLowerCase(),
          'value': t.value.value ?? '',
          'unit': t.value.unit,
          'range': t.value.referenceRange,
          'uncertain': t.isUncertain,
          'review': true,
        },
    ],
  };
}

/// Writes `<name>.answers.draft.json` for every readable document without an
/// answer key. An existing draft is kept unless [overwrite]. Returns the
/// draft file names written. Prints only file names and counts.
Future<List<String>> writeDrafts({String? dir, bool overwrite = false}) async {
  final root = dir ?? realDir();
  assertPrivate(root);
  final written = <String>[];
  for (final d in scanRealDir(root)) {
    if (d.answers != null) continue;
    if (d.draft != null && !overwrite) {
      _log('kept existing draft for ${d.name} (set REAL_DRAFT_OVERWRITE=1 to replace it)');
      continue;
    }
    final text = await realDocText(d, onSkip: (why) => _log('skipped ${d.name}: $why'));
    if (text == null) continue;
    final fromOcr = d.image != null;
    final c = const DocumentClassifier().classify(text);
    final r = const RuleBasedMedicalExtractor().extractRecord(
      text,
      c,
      context: ExtractionContext(fromOcr: fromOcr, ocrQuality: textQuality(text)),
    );
    final name = '${d.name}.answers.draft.json';
    File('$root${Platform.pathSeparator}$name').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(draftFromRecord(r, fromOcr: fromOcr)),
    );
    written.add(name);
  }
  _log('drafts written: ${written.length}${written.isEmpty ? '' : ' (${written.join(', ')})'}');
  return written;
}

// ignore: avoid_print
void _log(String s) => print('[real] $s');
