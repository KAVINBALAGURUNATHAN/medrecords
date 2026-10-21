import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/summary/data/doctor_summary_pdf.dart';
import 'package:medrecords/features/summary/data/doctor_summary_pdf_fonts.dart';
import 'package:medrecords/features/summary/data/shaped_pdf_text.dart';
import 'package:medrecords/features/summary/data/summary_sharer.dart';
import 'package:medrecords/features/summary/domain/doctor_summary.dart';
import 'package:medrecords/features/summary/domain/summary_text.dart';
import 'package:medrecords/features/trends/domain/lab_values.dart';
import 'package:medrecords/features/trends/domain/test_summary.dart';
import 'package:medrecords/l10n/l10n.dart';
import 'package:pdf/pdf.dart';
import 'package:pdfrx/pdfrx.dart' hide PdfDocument;
import 'package:pdfrx/pdfrx.dart' as pdfrx show PdfDocument;

// Synthetic people and values only.

/// Number of image XObjects in a saved PDF (object dictionaries are not
/// compressed by the pdf package).
int _imageCount(Uint8List pdf) => RegExp(r'/Subtype\s*/Image').allMatches(latin1.decode(pdf)).length;

MedicalDocument _doc(
  int id,
  DateTime? date, {
  DocumentType type = DocumentType.labReport,
  int? personId = 1,
  String? hospital,
  String? doctor,
  String? diagnosis,
  String? age,
  String? sex,
  String? notes,
  List<LabResult> labs = const [],
  List<Medicine> medicines = const [],
}) =>
    MedicalDocument(
      id: id,
      type: type,
      title: 'Doc $id',
      fileRef: '$id.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 1),
      documentDate: date,
      personId: personId,
      hospital: hospital,
      doctor: doctor,
      diagnosis: diagnosis,
      notes: notes,
      patientAge: age,
      patientSex: sex,
      labResults: labs,
      medicines: medicines,
    );

LabResult _lab(String name, String value, {String? unit = 'mg/dL', String? range}) =>
    LabResult(testName: name, value: value, unit: unit, referenceRange: range);

final _person = Person(id: 1, name: 'Test Parent', relation: 'Mother', createdAt: DateTime(2026));
final _now = DateTime(2026, 10, 5, 14, 30);

DoctorSummary _build(List<MedicalDocument> docs, {PersonFilter subject = const PersonFilter.person(1)}) =>
    DoctorSummary.build(
      documents: docs,
      subject: subject,
      person: subject.personId == 1 ? _person : null,
      now: _now,
    );

void main() {
  test('a lab report with only a report date is dated by it, as in Health', () {
    final report = MedicalDocument(
      id: 50,
      type: DocumentType.labReport,
      title: 'Report-date-only lab',
      fileRef: '50.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 1),
      reportDate: DateTime(2026, 9, 10),
      personId: 1,
      diagnosis: 'Synthetic finding',
      labResults: [_lab('Glucose', '101')],
    );
    final summary = _build([report]);
    final health = buildTestResults([report], now: _now);
    expect(health.undated, isEmpty);
    expect(summary.undatedLabReports, 0);
    expect(summary.labTests.single.latest.date, health.tests.single.latest.date);
    expect(summary.labTests.single.latest.date, DateTime(2026, 9, 10));
    expect(summary.firstDate, DateTime(2026, 9, 10));
    expect(summary.diagnoses.single.date, DateTime(2026, 9, 10));
    expect(summary.documents.single.date, DateTime(2026, 9, 10));
  });

  group('lab results', () {
    test('latest value with date, then up to 4 previous values oldest first', () {
      final docs = [
        for (var m = 1; m <= 6; m++)
          _doc(m, DateTime(2026, m, 10), labs: [
            _lab(m.isEven ? 'Creatinine, Serum' : 'CREATININE', '0.${60 + m}', range: '0.6 - 1.1'),
          ]),
      ];
      final s = _build(docs.reversed.toList());
      expect(s.labTests, hasLength(1));
      final t = s.labTests.single;
      expect(t.name, 'Creatinine'); // readable form of the latest report's name
      expect(t.latest.value, '0.66');
      expect(t.latest.date, DateTime(2026, 6, 10));
      expect(t.latest.referenceRange, '0.6 - 1.1');
      expect(t.latestWithUnit, '0.66 mg/dL');
      expect([for (final p in t.previous) p.value], ['0.62', '0.63', '0.64', '0.65']);
      expect([for (final p in t.previous) p.date.month], [2, 3, 4, 5]);
      expect(previousValuesText(t), startsWith('0.62 (10 Feb 2026), 0.63'));
    });

    test('different units are never mixed', () {
      final s = _build([
        _doc(1, DateTime(2026, 1, 1), labs: [_lab('Glucose', '100', unit: 'mg/dL')]),
        _doc(2, DateTime(2026, 2, 1), labs: [_lab('Glucose', '5.6', unit: 'mmol/L')]),
        _doc(3, DateTime(2026, 3, 1), labs: [_lab('glucose', '110', unit: 'mg/dl')]),
      ]);
      expect(s.labTests, hasLength(2));
      final mg = s.labTests.firstWhere((t) => t.unit!.toLowerCase() == 'mg/dl');
      final mmol = s.labTests.firstWhere((t) => t.unit == 'mmol/L');
      expect(mg.latest.value, '110');
      expect([for (final p in mg.previous) p.value], ['100']);
      expect(mmol.latest.value, '5.6');
      expect(mmol.previous, isEmpty);
    });

    test('High / Low only when value and range are plainly numeric', () {
      final s = _build([
        _doc(1, DateTime(2026, 1, 1), labs: [
          _lab('A high', '12', range: '1 - 10'),
          _lab('B low', '0.5', range: '1 - 10'),
          _lab('C within', '5', range: '1 - 10'),
          _lab('D text range', '50', range: 'Adults: 1 - 10'),
          _lab('E text value', 'Positive', range: 'Negative'),
          _lab('F below', '<5', range: '1 - 10'),
          _lab('G no range', '99'),
        ]),
      ]);
      final flags = {for (final t in s.labTests) t.name: t.latest.flagLabel};
      expect(flags, {
        'A high': 'High',
        'B low': 'Low',
        'C within': null,
        'D text range': null,
        'E text value': null,
        'F below': null,
        'G no range': null,
      });
      expect(s.labTests.firstWhere((t) => t.name == 'A high').latest.position, RangePosition.high);
      expect(s.labTests.firstWhere((t) => t.name == 'D text range').latest.position, isNull);
      // Non-numeric results are still listed as written.
      expect(s.labTests.firstWhere((t) => t.name == 'E text value').latest.value, 'Positive');
    });

    test('empty results are skipped and a repeated row in one report counts once', () {
      final s = _build([
        _doc(1, DateTime(2026, 1, 1), labs: [
          _lab('Urea', '30'),
          _lab('Urea', '31'),
          _lab('Sodium', ' '),
        ]),
      ]);
      expect(s.labTests.map((t) => t.name), ['Urea']);
      expect(s.labTests.single.latest.value, '30');
      expect(s.labTests.single.previous, isEmpty);
    });
  });

  group('medicines', () {
    test('only prescriptions from the last 180 days, newest first, as prescribed', () {
      final s = _build([
        _doc(1, DateTime(2026, 9, 20), type: DocumentType.prescription, doctor: 'Dr. Example',
            medicines: const [Medicine(name: 'Test tablet 10 mg', dosage: '1 tablet', frequency: 'Twice a day', duration: '5 days')]),
        _doc(2, DateTime(2026, 4, 8), type: DocumentType.prescription, // 180 days before 5 Oct
            medicines: const [Medicine(name: 'Edge syrup')]),
        _doc(3, DateTime(2026, 4, 7), type: DocumentType.prescription, // 181 days
            medicines: const [Medicine(name: 'Old capsule')]),
        _doc(4, DateTime(2026, 9, 1), type: DocumentType.dischargeSummary,
            medicines: const [Medicine(name: 'Not a prescription')]),
        _doc(5, null, type: DocumentType.prescription, medicines: const [Medicine(name: 'Undated drop')]),
      ]);
      expect(s.medicines.map((m) => m.name), ['Test tablet 10 mg', 'Edge syrup']);
      final m = s.medicines.first;
      expect(m.dosage, '1 tablet');
      expect(m.frequency, 'Twice a day');
      expect(m.duration, '5 days');
      expect(m.doctor, 'Dr. Example');
      expect(m.prescribedOn, DateTime(2026, 9, 20));
      expect(prescribedLine(m), 'As prescribed on 20 Sep 2026 by Dr. Example');
      expect(prescribedLine(s.medicines[1]), 'As prescribed on 8 Apr 2026');
      expect(medicineDetails(m), '1 tablet · Twice a day · 5 days');
      expect(s.undatedPrescriptions, 1);
    });
  });

  group('diagnoses', () {
    test('only as written in documents, with date and source; nothing inferred', () {
      final s = _build([
        _doc(1, DateTime(2026, 3, 1), type: DocumentType.dischargeSummary,
            hospital: 'Test Hospital', diagnosis: '  Test condition A  '),
        // High values are never turned into a diagnosis.
        _doc(2, DateTime(2026, 5, 1), labs: [_lab('Creatinine', '9.0', range: '0.6 - 1.1')],
            notes: 'Kidney panel'),
        _doc(3, null, type: DocumentType.doctorVisit, doctor: 'Dr. Example', diagnosis: 'Test condition B'),
        _doc(4, DateTime(2026, 6, 1), diagnosis: '   '),
      ]);
      expect(s.diagnoses.map((d) => d.text), ['Test condition A', 'Test condition B']);
      expect(s.diagnoses.first.date, DateTime(2026, 3, 1));
      expect(s.diagnoses.first.source, 'Discharge Summary, Test Hospital');
      expect(s.diagnoses.last.date, isNull);
      expect(s.diagnoses.last.source, 'Doctor Visit, Dr. Example');
      expect(summaryDate(s.diagnoses.last.date), dateNotWritten);
    });
  });

  group('patient and documents', () {
    test('latest age/gender as written with its document date; person name and relation', () {
      final s = _build([
        _doc(1, DateTime(2025, 1, 1), age: '60 Y', sex: 'F'),
        _doc(2, DateTime(2026, 2, 1), age: '61 Years'),
        _doc(3, null, age: '99', sex: 'Female'),
        _doc(4, DateTime(2026, 9, 1)),
      ]);
      expect(s.name, 'Test Parent');
      expect(s.relation, 'Mother');
      expect(s.title, 'Health summary — Test Parent (Mother)');
      expect(s.age!.text, '61 Years');
      expect(s.age!.date, DateTime(2026, 2, 1));
      expect(writtenValueText(s.age!), '61 Years (as written on 1 Feb 2026)');
      expect(s.sex!.text, 'F'); // a dated document wins over an undated one
      expect(s.sex!.date, DateTime(2025, 1, 1));
    });

    test('undated documents: listed last, excluded from results and date range', () {
      final s = _build([
        _doc(1, null, labs: [_lab('Urea', '40')], hospital: 'Lab U'),
        _doc(2, DateTime(2026, 1, 15), labs: [_lab('Urea', '30')], hospital: 'Lab A'),
        _doc(3, DateTime(2026, 8, 3), type: DocumentType.scan),
        _doc(4, DateTime(2026, 8, 3), personId: 2, labs: [_lab('Urea', '99')]), // someone else
      ]);
      expect(s.documents.map((d) => d.id), [3, 2, 1]);
      expect(s.documents.last.date, isNull);
      expect(s.firstDate, DateTime(2026, 1, 15));
      expect(s.lastDate, DateTime(2026, 8, 3));
      expect(recordsRangeText(s), '15 Jan 2026 – 3 Aug 2026');
      expect(s.labTests.single.latest.value, '30');
      expect(s.labTests.single.previous, isEmpty);
      expect(s.undatedLabReports, 1);
      expect(documentSourceText(s.documents[1]), 'Lab Report, Lab A');
    });

    test('unassigned records and an empty person', () {
      final docs = [_doc(1, DateTime(2026, 1, 1), personId: null), _doc(2, DateTime(2026, 1, 2))];
      final un = _build(docs, subject: PersonFilter.unassigned);
      expect(un.name, DoctorSummary.unassignedName);
      expect(un.relation, isNull);
      expect(un.documents.map((d) => d.id), [1]);

      final empty = DoctorSummary.build(
        documents: docs,
        subject: const PersonFilter.person(7),
        person: Person(id: 7, name: 'Test Child', relation: 'test child', createdAt: DateTime(2026)),
        now: _now,
      );
      expect(empty.isEmpty, isTrue);
      expect(empty.relation, isNull); // same as the name, ignoring case
      expect(empty.displayName, 'Test Child');
      expect(empty.firstDate, isNull);
    });
  });

  group('PDF', () {
    DoctorSummary sample() => _build([
          _doc(1, DateTime(2026, 9, 1), hospital: 'Test Lab', age: '61 Y', sex: 'F', labs: [
            _lab('Creatinine', '1.4', range: '0.6 - 1.1'),
            _lab('HbA1c', '6.1', unit: '%', range: '≤ 5.6'),
          ]),
          _doc(2, DateTime(2026, 3, 1), labs: [_lab('Creatinine', '0.9', range: '0.6 - 1.1')]),
          _doc(3, DateTime(2026, 9, 20), type: DocumentType.prescription, doctor: 'Dr. Example',
              medicines: const [Medicine(name: 'Test tablet', dosage: '1', frequency: '1-0-1')]),
          _doc(4, null, type: DocumentType.dischargeSummary, diagnosis: 'Test condition — “quoted”'),
        ]);

    test('generates non-empty bytes that start with %PDF', () async {
      final bytes = await buildDoctorSummaryPdf(sample());
      expect(bytes.length, greaterThan(1000));
      expect(ascii.decode(bytes.sublist(0, 4)), '%PDF');
    });

    test('non-Latin text (Tamil) does not crash; it is replaced and noted', () async {
      final s = _build([
        _doc(1, DateTime(2026, 9, 1), hospital: 'சென்னை மருத்துவமனை', diagnosis: 'காய்ச்சல்',
            labs: [_lab('ஹீமோகுளோபின்', '13.1', unit: 'g/dL')]),
      ]);
      final bytes = await buildDoctorSummaryPdf(s);
      expect(ascii.decode(bytes.sublist(0, 4)), '%PDF');
    });

    test('pdfSafeText keeps Latin text and typographic marks, replaces the rest', () {
      expect(pdfSafeText('Café 5 µg/dL').text, 'Café 5 µg/dL');
      expect(pdfSafeText('Café').replaced, isFalse);
      expect(pdfSafeText('a — b').text, 'a \u0097 b'); // WinAnsi em dash
      expect(pdfSafeText('≤ 5.6').text, '<= 5.6');
      final tamil = pdfSafeText('Test காய்ச்சல்');
      expect(tamil.replaced, isTrue);
      expect(tamil.text, startsWith('Test ?'));
    });

    group('Indian-script fallback fonts', () {
      late SummaryPdfFonts fonts;
      setUpAll(() async {
        TestWidgetsFlutterBinding.ensureInitialized();
        // Loaded through the asset bundle: also checks the pubspec assets.
        fonts = (await SummaryPdfFonts.loadBundled(rootBundle))!;
      });

      const tamilName = 'சென்னை மருத்துவமனை'; // synthetic "Chennai hospital"
      const tamilTest = 'ஹீமோகுளோபின்'; // "haemoglobin"
      const hindi = 'बुखार'; // "fever"
      final emoji = String.fromCharCodes([0x1F600]);

      test('bundled fonts cover Tamil and Devanagari characters', () {
        for (final rune in '$tamilName$tamilTest$hindi'.runes.where((r) => r != 0x20)) {
          expect(fonts.supports(rune), isTrue, reason: 'U+${rune.toRadixString(16)}');
        }
        expect(fonts.supports(0x1F600), isFalse); // emoji: still replaced
        expect(fonts.regular, hasLength(2));
        expect(fonts.bold, hasLength(2));
      });

      test('pdfSafeText keeps Tamil when a fallback font supports it', () {
        final r = pdfSafeText('Hb $tamilTest 13.1 $emoji', fallbackSupports: fonts.supports);
        expect(r.text, 'Hb $tamilTest 13.1 ?');
        final plain = pdfSafeText('Hb $tamilTest', fallbackSupports: fonts.supports);
        expect(plain.replaced, isFalse);
      });

      test('the theme uses Helvetica with the Tamil / Devanagari fallback', () {
        final doc = buildDoctorSummaryDocument(_build([_doc(1, DateTime(2026, 9, 1))]), fonts: fonts);
        final style = doc.theme!.defaultTextStyle;
        expect(style.fontFallback, fonts.regular);
        expect(summaryPdfTheme(null).defaultTextStyle.fontFallback, isEmpty);
      });

      test('mixed English / Tamil summary builds with every glyph found', () async {
        final s = _build([
          _doc(1, DateTime(2026, 9, 1), hospital: tamilName, diagnosis: 'Fever / காய்ச்சல் / $hindi',
              labs: [_lab(tamilTest, '13.1', unit: 'g/dL', range: '12 - 16')]),
        ]);
        final printed = <String>[];
        final bytes = await runZoned(
          () => buildDoctorSummaryPdf(s, fonts: fonts),
          zoneSpecification: ZoneSpecification(print: (_, _, _, line) => printed.add(line)),
        );
        expect(ascii.decode(bytes.sublist(0, 4)), '%PDF');
        // The pdf package prints this (debug) for each character no font has.
        expect(printed.where((l) => l.contains('Unable to find a font')), isEmpty);
        // Tamil and Devanagari fonts are embedded (font names are not compressed).
        // Tamil / Devanagari runs are shaped images.
        expect(_imageCount(bytes), greaterThan(0));
        // Kept for manual inspection.
        final out = File('build/test_out/doctor_summary_tamil.pdf');
        out.parent.createSync(recursive: true);
        out.writeAsBytesSync(bytes);
      });

      group('complex-script shaping', () {
        setUpAll(() async => expect(await loadShapingFonts(rootBundle), isTrue));
        tearDown(() => setCurrentLocale(AppLanguages.english));

        DoctorSummary tamilSummary() => _build([
              _doc(1, DateTime(2026, 9, 1), hospital: 'சென்னை மருத்துவமனை', diagnosis: 'கை வலி / $hindi', labs: [
                _lab('Creatinine', '1.4', range: '0.6 - 1.1'),
                _lab(tamilTest, '13.1', unit: 'g/dL', range: '12 - 16'),
              ]),
              _doc(2, DateTime(2026, 9, 20), type: DocumentType.prescription,
                  medicines: const [Medicine(name: 'Test tablet', dosage: '1', frequency: '1-0-1')]),
            ]);

        test('Tamil summary: complex-script runs become images, Latin stays text', () async {
          setCurrentLocale(AppLanguages.tamil);
          final sw = Stopwatch()..start();
          final bytes = await buildDoctorSummaryPdf(tamilSummary(), fonts: fonts);
          sw.stop();
          expect(ascii.decode(bytes.sublist(0, 4)), '%PDF');
          expect(_imageCount(bytes), greaterThan(10)); // headings, labels, Tamil cells
          // Build time and file size stay reasonable.
          expect(sw.elapsed, lessThan(const Duration(seconds: 15)));
          expect(bytes.length, lessThan(600 * 1024));

          await pdfrxInitialize();
          final doc = await pdfrx.PdfDocument.openData(bytes);
          addTearDown(doc.dispose);
          final text = (await doc.pages.first.loadText())!.fullText;
          // Latin-only runs are real (searchable) PDF text...
          expect(text, contains('Creatinine'));
          expect(text, contains('Test tablet'));
          expect(text, contains('0.6 - 1.1'));
          // ...and no Tamil / Devanagari is left as unshaped glyphs.
          expect(needsShaping(text), isFalse, reason: text);
        });

        test('English summary is all text, no images', () async {
          final s = _build([
            _doc(1, DateTime(2026, 9, 1), hospital: 'Test Lab', labs: [_lab('Creatinine', '1.4', range: '0.6 - 1.1')]),
          ]);
          final bytes = await buildDoctorSummaryPdf(s, fonts: fonts);
          expect(_imageCount(bytes), 0);
        });

        test('each run is laid out at the width the PDF gives it (wrapping)', () async {
          setCurrentLocale(AppLanguages.tamil);
          final cache = ShapedTextCache();
          final s = tamilSummary();
          await buildDoctorSummaryDocument(s, fonts: fonts, shaped: cache).save();
          expect(cache.hasPending, isTrue);
          await cache.rasterisePending();
          await buildDoctorSummaryDocument(s, fonts: fonts, shaped: cache).save();
          expect(cache.hasPending, isFalse); // second pass finds every run
          expect(cache.length, greaterThan(10));

          // A long run wraps to several lines within the given width.
          final long = [ShapedSpan(List.filled(12, 'சென்னை மருத்துவமனை').join(' '), color: PdfColors.black)];
          expect(cache.lookup(long, 10, 120), isNull);
          final oneLine = [const ShapedSpan('சென்னை', color: PdfColors.black)];
          expect(cache.lookup(oneLine, 10, 120), isNull);
          await cache.rasterisePending();
          final wrapped = cache.lookup(long, 10, 120)!;
          final single = cache.lookup(oneLine, 10, 120)!;
          expect(wrapped.width, lessThanOrEqualTo(120));
          expect(wrapped.height, greaterThan(single.height * 5));
          expect(single.width, lessThan(60));
          expect(single.pixelWidth, (single.width * cache.scale).round());
        });

        test('multi-page Tamil summary: two passes find every run', () async {
          setCurrentLocale(AppLanguages.tamil);
          final s = _build([
            for (var i = 1; i <= 60; i++) _doc(i, DateTime(2026, 1 + i % 9, 1 + i % 27), hospital: 'சென்னை மருத்துவமனை $i'),
          ]);
          final cache = ShapedTextCache();
          await buildDoctorSummaryDocument(s, fonts: fonts, shaped: cache).save();
          await cache.rasterisePending();
          final doc = buildDoctorSummaryDocument(s, fonts: fonts, shaped: cache);
          await doc.save();
          expect(cache.hasPending, isFalse);
          expect(doc.document.pdfPageList.pages.length, greaterThan(1));
        });

        test('needsShaping: Tamil and Devanagari only', () {
          expect(needsShaping('சென்னை'), isTrue);
          expect(needsShaping('Hb $hindi'), isTrue);
          expect(needsShaping('Café — 5 µg/dL ≤ 5.6'), isFalse);
        });
      });
    });
  });

  test('a new summary file replaces earlier ones in the temporary folder', () async {
    final root = await Directory.systemTemp.createTemp('summary_test');
    addTearDown(() => root.delete(recursive: true));
    final dir = Directory('${root.path}/${OsSummarySharer.folderName}');
    final first = await writeSummaryFile(dir, Uint8List.fromList([1, 2]), 'old.pdf');
    expect(first.existsSync(), isTrue);
    final second = await writeSummaryFile(dir, Uint8List.fromList([3]), 'new.pdf');
    expect(first.existsSync(), isFalse);
    expect(second.readAsBytesSync(), [3]);
    expect(dir.listSync(), hasLength(1));
  });
}
