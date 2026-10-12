import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/summary/data/doctor_summary_pdf.dart';
import 'package:medrecords/features/summary/data/doctor_summary_pdf_fonts.dart';
import 'package:medrecords/features/summary/domain/doctor_summary.dart';
import 'package:medrecords/l10n/l10n.dart';
import 'package:pdfrx/pdfrx.dart';

/// Dev tool, skipped unless `PDF_PNG_OUT` is set: builds a Tamil doctor
/// summary (synthetic data) and renders its pages to PNG with pdfrx, plus a
/// reference rendering of the same words by Flutter's own text engine, so
/// the PDF's Tamil shaping can be checked by eye.
///
///   PDF_PNG_OUT=/some/dir flutter test test/dev/summary_pdf_render_test.dart
void main() {
  final out = Platform.environment['PDF_PNG_OUT'];

  test('render Tamil summary PDF pages to PNG', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = Directory(out!)..createSync(recursive: true);
    setCurrentLocale(AppLanguages.tamil);
    final fonts = (await SummaryPdfFonts.loadBundled(rootBundle))!;
    MedicalDocument d(int id, String title, DateTime date,
            {DocumentType type = DocumentType.labReport,
            String? hospital,
            String? diagnosis,
            List<LabResult> labs = const [],
            List<Medicine> medicines = const []}) =>
        MedicalDocument(
          id: id,
          type: type,
          title: title,
          fileRef: '$id.pdf',
          fileKind: DocumentFileKind.pdf,
          createdAt: DateTime(2026, 10, 1),
          documentDate: date,
          personId: 1,
          hospital: hospital,
          diagnosis: diagnosis,
          labResults: labs,
          medicines: medicines,
        );
    final summary = DoctorSummary.build(
      documents: [
        d(1, 'இரத்தப் பரிசோதனை', DateTime(2026, 9, 10), hospital: 'சென்னை மருத்துவமனை', labs: const [
          LabResult(testName: 'Creatinine', value: '1.9', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
          LabResult(testName: 'ஹீமோகுளோபின்', value: '13.1', unit: 'g/dL', referenceRange: '12 - 16'),
        ]),
        d(2, 'Panel B', DateTime(2026, 3, 5), hospital: 'Test Lab', labs: const [
          LabResult(testName: 'Creatinine', value: '0.8', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
        ]),
        d(3, 'மருந்துச் சீட்டு', DateTime(2026, 9, 1),
            type: DocumentType.prescription,
            hospital: 'கை மருத்துவம், சென்னை',
            medicines: const [Medicine(name: 'Metformin 500 mg', dosage: '1 tablet', frequency: '1-0-1')]),
        d(4, 'Discharge', DateTime(2026, 8, 1),
            type: DocumentType.dischargeSummary,
            diagnosis: 'காய்ச்சல், கை வலி, தலைவலி (बुखार) — fever with a long description that has to wrap onto '
                'a second line செல்வி கொடுத்த மருந்து'),
      ],
      subject: const PersonFilter.person(1),
      person: Person(id: 1, name: 'Test Self', relation: 'Me', createdAt: DateTime(2026, 1, 1)),
      now: DateTime(2026, 10, 5),
    );
    final sw = Stopwatch()..start();
    final bytes = await buildDoctorSummaryPdf(summary, fonts: fonts);
    // ignore: avoid_print
    print('PDF ${bytes.length} bytes in ${sw.elapsedMilliseconds} ms');
    File('${dir.path}/summary_tamil.pdf').writeAsBytesSync(bytes);

    await pdfrxInitialize();
    final doc = await PdfDocument.openData(bytes);
    var n = 0;
    for (final page in doc.pages) {
      n++;
      const scale = 3.0;
      final w = (page.width * scale).round(), h = (page.height * scale).round();
      final r = (await page.render(
          fullWidth: w.toDouble(), fullHeight: h.toDouble(), width: w, height: h, backgroundColor: 0xFFFFFFFF))!;
      final image = img.Image.fromBytes(
          width: r.width, height: r.height, bytes: r.pixels.buffer, numChannels: 4, order: img.ChannelOrder.bgra);
      File('${dir.path}/page$n.png').writeAsBytesSync(img.encodePng(image));
      // Close-up of the documents table (bottom half of page 1).
      if (n == 1) {
        final crop = img.copyCrop(image, x: 0, y: image.height * 7 ~/ 10, width: image.width, height: image.height ~/ 5);
        File('${dir.path}/page1_table_closeup.png').writeAsBytesSync(img.encodePng(crop));
        final rows = img.copyCrop(image, x: image.width ~/ 15, y: image.height * 73 ~/ 100, width: image.width * 4 ~/ 10, height: image.height ~/ 12);
        File('${dir.path}/page1_rows_zoom.png').writeAsBytesSync(img.encodePng(rows));
      }
      r.dispose();
    }
    await doc.dispose();

    // Reference: the same words drawn by Flutter (HarfBuzz).
    final loader = FontLoader('RefTamil')..addFont(rootBundle.load('assets/fonts/NotoSansTamil-Regular.ttf'));
    await loader.load();
    final pb = ui.ParagraphBuilder(ui.ParagraphStyle(fontFamily: 'RefTamil', fontSize: 28))
      ..pushStyle(ui.TextStyle(color: const ui.Color(0xFF000000)))
      ..addText('சென்னை  கை  தெரியாது  நோயாளி  பரிசோதனைகள்  செல்வி');
    final p = pb.build()..layout(const ui.ParagraphConstraints(width: 1200));
    final rec = ui.PictureRecorder();
    ui.Canvas(rec)
      ..drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src)
      ..drawParagraph(p, const ui.Offset(10, 10));
    final ref = await rec.endRecording().toImage(1220, (p.height + 20).ceil());
    final png = await ref.toByteData(format: ui.ImageByteFormat.png);
    File('${dir.path}/flutter_reference.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, skip: out == null ? 'set PDF_PNG_OUT to render' : null, timeout: const Timeout(Duration(minutes: 3)));
}
