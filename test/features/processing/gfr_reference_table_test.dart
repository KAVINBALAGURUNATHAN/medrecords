import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/record_checks.dart';

// Synthetic text and values only. The fixture mirrors the layout of the
// pdfrx text of a real kidney-function report (four pages, a result table
// per page, the eGFR name wrapped over two lines, the KDIGO GFR category
// table under "Comment:" on page 3, a citation under "Reference:").

const _fixture = 'test/fixtures/synthetic_text/2026-04-02_lab_report_gfr_table.txt';
const _pages = [1, 34, 56, 91];

String _read() => File(_fixture).readAsStringSync().replaceAll('\r\n', '\n');

const _tableLines = [
  'GFR Category Description GFR Range (mL/min/1.73 m²)',
  'G1 & G2 Normal ≥ 60',
  'G3a Mildly to moderately decreased 45–59',
  'G3b Moderately to severely decreased 30-44',
  'G4 Severely decreased 15-29',
  'G5 Kidney failure < 15',
];

/// The fixture with its GFR table replaced by [lines] (OCR variants).
String _withTable(List<String> lines) {
  final text = _read();
  final start = text.indexOf(_tableLines.first);
  final end = text.indexOf(_tableLines.last) + _tableLines.last.length;
  return text.replaceRange(start, end, lines.join('\n'));
}

ExtractedRecord _rules(String text, {bool ocr = false}) => const RuleBasedMedicalExtractor().extractRecord(
      text,
      const DocumentClassifier().classify(text),
      context: ExtractionContext(fromOcr: ocr, pageStartLines: _pages),
    );

List<String> _names(ExtractedRecord r) => [for (final i in r.labResults) i.value.testName];

const _codes = ['G1 & G2', 'G3a', 'G3b', 'G4', 'G5'];
const _descriptions = [
  'Normal',
  'Mildly to moderately decreased',
  'Moderately to severely decreased',
  'Severely decreased',
  'Kidney failure',
];
const _bounds = [(60.0, null), (45.0, 59.0), (30.0, 44.0), (15.0, 29.0), (null, 15.0)];

void _expectGfrRows(ReferenceTable t) {
  expect([for (final r in t.rows) r.code], _codes);
  expect([for (final r in t.rows) r.description], _descriptions);
  expect([for (final r in t.rows) (r.low, r.high)], _bounds);
  expect(t.rows.first.op, '≥');
  expect(t.rows.last.op, '<');
  expect([for (final r in t.rows.skip(1).take(3)) r.op], [null, null, null], reason: 'intervals, no operator');
}

/// No category row became a result, and the patient's eGFR is kept.
void _expectResultsSafe(ExtractedRecord r) {
  final names = _names(r);
  expect(names.where((n) => RegExp(r'^\s*(?:G\s?[1-5]|A[1-3])\b').hasMatch(n)), isEmpty);
  for (final d in _descriptions) {
    expect(names, isNot(contains(d)));
  }
  final egfr = r.labResults.where((i) => i.value.testName.toLowerCase().contains('egfr')).toList();
  expect(egfr, isNotEmpty);
  expect(egfr.every((i) => i.value.value == '91.20' && i.value.unit == 'mL/min/1.73m²'), isTrue);
}

void main() {
  group('real layout (pdfrx text layer)', () {
    test('the GFR table is one reference section on page 3, kept verbatim and not for review', () {
      final r = _rules(_read());
      final ref = r.referenceSections.single;
      expect(ref.value.page, 3);
      expect(ref.uncertainReason, isNull);
      expect(ref.value.title, startsWith('Comment:'));
      expect(ref.value.body, _tableLines.join('\n'));
    });

    test('the table is read into exact rows, with the unit from the header', () {
      final t = parseReferenceTable(_rules(_read()).referenceSections.single.value.body);
      expect(t.certain, isTrue);
      expect(t.header, _tableLines.first);
      expect(t.unit, 'mL/min/1.73 m²');
      expect(t.columns, [ReferenceColumn.category, ReferenceColumn.description, ReferenceColumn.range]);
      _expectGfrRows(t);
      expect([for (final r in t.rows) r.range], ['≥ 60', '45–59', '30-44', '15-29', '< 15'], reason: 'as written');
    });

    test('no G row is a result; the patient eGFR and the other results are kept', () {
      final r = _rules(_read());
      _expectResultsSafe(r);
      final egfr = r.labResults.firstWhere((i) => i.value.testName.toLowerCase().contains('egfr')).value;
      expect(egfr.referenceRange, '>60');
      expect(_names(r), containsAll(['SODIUM', 'POTASSIUM', 'CHLORIDE', 'ALBUMIN', 'GLOBULIN', 'A/G RATIO']));
    });

    test('other report sections are unaffected by the table', () {
      final withTable = _rules(_read());
      final without = _rules(_withTable(const []));
      // (Pages are left out: removing the lines moves the later page starts.)
      String row(ExtractedItem<LabResult> i) =>
          [i.value.testName, i.value.value, i.value.unit, i.value.referenceRange, i.uncertainReason].join('|');
      expect([for (final i in withTable.labResults) row(i)], [for (final i in without.labResults) row(i)]);
      expect(without.referenceSections, isEmpty);
    });
  });

  group('OCR-style variants (simulated ML Kit text)', () {
    final variants = <String, List<String>>{
      '">=" for "≥", "-" for "–", "G3 b", tight "<15"': [
        'GFR Category Description GFR Range (mL/min/1.73 m2)',
        'G1 & G2 Normal >= 60',
        'G3a Mildly to moderately decreased 45-59',
        'G3 b Moderately to severely decreased 30 - 44',
        'G4 Severely decreased 15-29',
        'G5 Kidney failure <15',
      ],
      'extra and unicode spaces, "−" minus': [
        'GFR Category   Description    GFR Range (mL/min/1.73 m2)',
        'G1 & G2  Normal   ≥ 60',
        'G3a   Mildly to moderately decreased   45 − 59',
        'G3b Moderately to severely decreased 30-44',
        'G4  Severely decreased  15-29',
        'G5 Kidney failure  < 15',
      ],
      'missing header': _tableLines.sublist(1),
      'columns run together (small print)': [
        'GFR CategoryDescription GFR Range(mL/min/1.73 m²)',
        'G1&G2Normal≥60',
        'G3aMildly to moderately decreased45–59',
        'G3bModerately to severely decreased30-44',
        'G4Severely decreased15-29',
        'G5Kidney failure<15',
      ],
      'description wrapped onto its own line': [
        _tableLines.first,
        'G1 & G2 Normal ≥ 60',
        'G3a Mildly to moderately 45–59',
        'decreased',
        'G3b Moderately to severely 30-44',
        'decreased',
        'G4 Severely decreased 15-29',
        'G5 Kidney failure < 15',
      ],
    };
    for (final MapEntry(key: name, value: lines) in variants.entries) {
      test(name, () {
        final r = _rules(_withTable(lines), ocr: true);
        _expectResultsSafe(r);
        final ref = r.referenceSections.single;
        // Every printed line is kept in the section, as written.
        for (final l in lines) {
          expect(ref.value.body, contains(l.trim()), reason: l);
        }
        final t = parseReferenceTable(ref.value.body);
        expect(t.allRead, isTrue, reason: t.unread.join(' / '));
        _expectGfrRows(t);
        expect(t.certain, isTrue);
      });
    }

    test('"≥" read as "2" is read but marked for review, never silently trusted', () {
      final lines = [..._tableLines]..[1] = 'G1 & G2 Normal 2 60';
      final r = _rules(_withTable(lines), ocr: true);
      _expectResultsSafe(r);
      final ref = r.referenceSections.single;
      expect(ref.value.body, contains('G1 & G2 Normal 2 60'));
      expect(ref.uncertainReason, isNotNull);
      final t = parseReferenceTable(ref.value.body);
      _expectGfrRows(t);
      expect(t.rows.first.inferred, isTrue);
      expect(t.rows.first.range, '2 60', reason: 'shown as written');
      expect(t.certain, isFalse);
    });

    test('a row that cannot be read keeps the section verbatim and flags it for review', () {
      // The range of G3b was lost; another number ran into G4.
      final lines = [..._tableLines]
        ..[3] = 'G3b Moderately to severely decreased'
        ..[4] = 'G4 Severely decreased 15-29 30';
      final r = _rules(_withTable(lines), ocr: true);
      _expectResultsSafe(r);
      final ref = r.referenceSections.single;
      expect(ref.value.body, lines.join('\n'));
      expect(ref.uncertainReason, isNotNull);
      final t = parseReferenceTable(ref.value.body);
      expect(t.allRead, isFalse);
      expect(t.unread, ['G3b Moderately to severely decreased', 'G4 Severely decreased 15-29 30']);
      expect(parseReferenceRows(ref.value.body), isNull, reason: 'shown as written lines');
    });
  });

  group('parseReferenceTable', () {
    test('Range | Category | Description order with units on every row', () {
      final t = parseReferenceTable([
        'GFR Range (mL/min/1.73 m²) GFR Category Description',
        '≥ 90 G1 Normal or high',
        '60 – 89 G2 Mildly decreased',
        '< 15 G5 Kidney failure',
      ].join('\n'));
      expect(t.columns, [ReferenceColumn.range, ReferenceColumn.category, ReferenceColumn.description]);
      expect([for (final r in t.rows) (r.code, r.description, r.low, r.high)], [
        ('G1', 'Normal or high', 90.0, null),
        ('G2', 'Mildly decreased', 60.0, 89.0),
        ('G5', 'Kidney failure', null, 15.0),
      ]);
      expect(t.certain, isTrue);
    });

    test('units written on each row become the table unit', () {
      final t = parseReferenceTable('G1 Normal or high ≥ 90 mL/min/1.73m²\nG2 Mildly decreased 60-89 mL/min/1.73m²');
      expect(t.unit, 'mL/min/1.73m²');
      expect([for (final r in t.rows) r.description], ['Normal or high', 'Mildly decreased']);
      expect([for (final r in t.rows) r.unit], ['mL/min/1.73m²', 'mL/min/1.73m²']);
    });

    test('albuminuria categories A1-A3', () {
      final t = parseReferenceTable([
        'Category ACR (mg/g) Terms',
        'A1 < 30 Normal to mildly increased',
        'A2 30-300 Moderately increased',
        'A3 > 300 Severely increased',
      ].join('\n'));
      expect(t.unit, 'mg/g');
      expect([for (final r in t.rows) (r.code, r.op, r.low, r.high)], [
        ('A1', '<', null, 30.0),
        ('A2', null, 30.0, 300.0),
        ('A3', '>', 300.0, null),
      ]);
      expect(t.rows.first.description, 'Normal to mildly increased');
    });

    test('"G1/G2", "=>", "=<" and "≤"', () {
      final t = parseReferenceTable('G1/G2 Normal =>60\nG4 Severely decreased ≤ 29\nG5 Kidney failure =<15');
      expect([for (final r in t.rows) (r.code, r.op)], [('G1/G2', '≥'), ('G4', '≤'), ('G5', '≤')]);
    });

    test('a wrapped line above its row (two-line OCR cell) is placed but marked as a guess', () {
      final t = parseReferenceTable([
        'GFR Category Description GFR Range',
        'G1 & G2 Normal ≥ 60',
        'Mildly to moderately',
        'G3a decreased 45-59',
      ].join('\n'));
      expect(t.rows[1].description, 'Mildly to moderately decreased');
      expect(t.allRead, isTrue);
      expect(t.certain, isFalse);
    });

    test('a sentence after the table is not taken into a row', () {
      final t = parseReferenceTable('G1 Normal ≥ 60\nG2 Mildly decreased 60-89\nPlease correlate clinically');
      expect(t.unread, ['Please correlate clinically']);
      expect(t.allRead, isFalse);
      expect(t.rows.map((r) => r.description), ['Normal', 'Mildly decreased']);
    });

    test('two ranges on one line are never split between rows', () {
      final t = parseReferenceTable('G3a Mildly decreased 45-59 30-44\nG4 Severely decreased 15-29');
      expect(t.unread, ['G3a Mildly decreased 45-59 30-44']);
      expect(t.rows.single.code, 'G4');
    });
  });

  test('reference sections stay with their own document', () {
    final gfr = _rules(_read());
    final other = const RuleBasedMedicalExtractor().extractRecord(
      File('test/fixtures/synthetic_text/2026-09-15_lab_report_cbc_lipid.txt').readAsStringSync(),
      const DocumentClassifier()
          .classify(File('test/fixtures/synthetic_text/2026-09-15_lab_report_cbc_lipid.txt').readAsStringSync()),
    );
    expect(gfr.referenceSections, hasLength(1));
    expect(other.referenceSections.map((s) => s.value.body).join('\n'), isNot(contains('G3a')));
  });

  test('the review reason for an unclear table is its own message', () {
    expect(RecordChecks.referenceTableUnclearReason, isNot(RecordChecks.checkReferenceInfoReason));
  });
}
