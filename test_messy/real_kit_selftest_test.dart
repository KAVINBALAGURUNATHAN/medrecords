// TESTING ONLY: self-test of the real-document kit with SYNTHETIC files.
//
// Everything is written to a fresh directory in the system temp folder
// (never test_messy/real). The "documents" are obviously fake placeholders
// marked SYNTHETIC; no real or realistic patient data.
//
// Run: flutter test test_messy/real_kit_selftest_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'extractor_comparison_test.dart' as cmp;
import 'messy_documents_test.dart' as harness;
import 'real_corpus.dart';

const _txtDoc = '''
SYNTHETIC TEST DATA - NOT A REAL PATIENT
Example Test Clinic
Dr. Test Doctor
Patient: Sample Person
Date: 01/02/2026
Rx
Tab Metformin 500mg 1-0-1 x 30d after food
Review after 2 weeks
''';

const _pdfLines = [
  'SYNTHETIC TEST DATA - NOT A REAL PATIENT',
  'Example Test Laboratory',
  'Patient: Sample Person',
  'Date: 03/02/2026',
  'Test Result Unit Reference Range',
  'Haemoglobin 13.5 g/dL 12.0 - 15.0',
];

/// Minimal one-page PDF with a real text layer (Helvetica, ASCII only).
List<int> _pdf(List<String> lines) {
  String esc(String s) => s.replaceAll(r'\', r'\\').replaceAll('(', r'\(').replaceAll(')', r'\)');
  final content = 'BT /F1 11 Tf 14 TL 50 800 Td ${lines.map((l) => '(${esc(l)}) Tj T*').join(' ')} ET';
  final objs = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents 4 0 R '
        '/Resources << /Font << /F1 5 0 R >> >> >>',
    '<< /Length ${content.length} >>\nstream\n$content\nendstream',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
  ];
  final b = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (final (i, o) in objs.indexed) {
    offsets.add(b.length);
    b.write('${i + 1} 0 obj\n$o\nendobj\n');
  }
  final xref = b.length;
  b
    ..write('xref\n0 ${objs.length + 1}\n0000000000 65535 f \n')
    ..writeAll(offsets.map((o) => '${o.toString().padLeft(10, '0')} 00000 n \n'))
    ..write('trailer\n<< /Size ${objs.length + 1} /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n');
  return ascii.encode(b.toString());
}

Map<String, Object?> _f(String expect, [String? value]) => {'expect': expect, 'value': value};

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('real_kit_selftest_'));
  tearDown(() => dir.deleteSync(recursive: true));

  String p(String name) => '${dir.path}${Platform.pathSeparator}$name';

  test('load, draft, score and report on synthetic files', () async {
    File(p('synthetic_rx.txt')).writeAsStringSync(_txtDoc);
    File(p('synthetic_rx.answers.json')).writeAsStringSync(
      jsonEncode({
        'document_type': 'prescription',
        'type_clear': true,
        'from_ocr': false,
        'doctor': _f('found', 'Dr. Test Doctor'),
        'hospital': _f('found', 'Example Test Clinic'),
        'patient': _f('found', 'Sample Person'),
        'date': _f('ignore'),
        'diagnosis': _f('missing'),
        'follow_up': _f('found', '2 weeks'),
        'medicines': [
          {
            'name_key': 'metformin',
            'dosage': _f('found', '500mg'),
            'frequency': '1-0-1',
            'duration': _f('found', '30d'),
            'instructions': _f('found', 'after food'),
          },
        ],
        'lab_results': null,
      }),
    );
    File(p('synthetic_lab.pdf')).writeAsBytesSync(_pdf(_pdfLines));
    // Image without a .txt: cannot be read on the PC, must be skipped.
    File(p('synthetic_photo.png')).writeAsBytesSync([0x89, 0x50, 0x4E, 0x47]);

    // Only the document with an answer key is in the corpus.
    var docs = await loadRealCorpus(dir: dir.path);
    expect(docs.map((d) => d.id), ['synthetic_rx']);
    expect(docs.single.medicines!.single.frequency.kind.name, 'found');

    // Draft for the PDF (read through pdfrx); the image is skipped.
    final drafts = await writeDrafts(dir: dir.path);
    expect(drafts, ['synthetic_lab.answers.draft.json']);
    final draft = jsonDecode(File(p(drafts.single)).readAsStringSync()) as Map<String, Object?>;
    expect(draft['_instructions'], contains('rename'));
    expect((draft['doctor']! as Map)['review'], isTrue);
    expect(countReviewFlags(draft), greaterThan(5));
    // An existing draft is not overwritten.
    expect(await writeDrafts(dir: dir.path), isEmpty);

    // Owner "checks" the draft and renames it: it becomes part of the corpus.
    File(p(drafts.single)).renameSync(p('synthetic_lab.answers.json'));
    docs = await loadRealCorpus(dir: dir.path);
    expect(docs.map((d) => d.id), ['synthetic_lab', 'synthetic_rx']);
    expect(docs.first.text, contains('SYNTHETIC TEST DATA'));

    // Rules report (messy_documents_test scoring).
    final results = docs.map(harness.runDoc).toList();
    expect(results.every((r) => r.crash == null), isTrue);
    // The draft came from the rules, so the rules agree with it everywhere.
    expect(results.first.passed, isTrue);
    File(p('REPORT_REAL_RULES.md')).writeAsStringSync(harness.buildReport(results, realDocs: true));

    // Comparison report (extractor_comparison_test scoring).
    final engine = await cmp.makeEngine('rules', const {});
    for (final d in docs) {
      engine.runs.add(await cmp.runOne(d, engine.extractor));
    }
    final report = cmp.buildComparison([engine], selfTest: false, realDocs: true);
    File(p('REPORT_REAL.md')).writeAsStringSync(report);
    expect(report, contains('PRIVATE REAL documents'));
    expect(File(p('REPORT_REAL.md')).existsSync(), isTrue);
  });

  test('cloud engines on real documents need REAL_ALLOW_CLOUD=1', () {
    expect(cmp.realCloudRefusal(['rules', 'gemini'], const {}), contains('REAL_ALLOW_CLOUD=1'));
    expect(cmp.realCloudRefusal(['rules', 'gemini'], const {'REAL_ALLOW_CLOUD': '1'}), isNull);
    expect(cmp.realCloudRefusal(['rules', 'ollama'], const {}), isNull);
  });

  test('invalid answer keys are rejected without echoing values', () async {
    File(p('bad.txt')).writeAsStringSync('SYNTHETIC');
    File(p('bad.answers.json')).writeAsStringSync(
      jsonEncode({'document_type': 'prescription', 'doctor': _f('maybe', 'SECRET-VALUE')}),
    );
    await expectLater(
      loadRealCorpus(dir: dir.path),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', isNot(contains('SECRET-VALUE')))),
    );
  });

  test('refuses a folder inside a git repository that is not ignored', () {
    final git = Process.runSync('git', ['init', '-q', dir.path]);
    expect(git.exitCode, 0);
    final docs = Directory(p('docs'))..createSync();
    expect(() => assertPrivate(docs.path), throwsA(isA<StateError>()));
    File(p('.gitignore')).writeAsStringSync('docs/\n');
    assertPrivate(docs.path); // ignored now: allowed
  });

  test('the default folder test_messy/real is ignored by git', () {
    final r = Process.runSync('git', ['check-ignore', '-q', '$defaultRealDir/']);
    expect(r.exitCode, 0, reason: 'add "test_messy/real/" to .gitignore');
  });
}
