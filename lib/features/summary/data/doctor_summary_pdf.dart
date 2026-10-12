import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/utils/date_format.dart';
import '../../trends/domain/lab_values.dart';
import '../domain/doctor_summary.dart';
import '../../medicines/domain/dose_log.dart';
import '../../people/domain/person.dart' show isMeRelation;
import '../domain/summary_text.dart';
import 'doctor_summary_pdf_fonts.dart';
import 'shaped_pdf_text.dart';
import '../../../l10n/l10n.dart';

/// Unicode characters the built-in PDF fonts can draw through
/// WinAnsiEncoding, mapped to their byte in that encoding.
const _winAnsi = <int, int>{
  0x20AC: 0x80, 0x201A: 0x82, 0x0192: 0x83, 0x201E: 0x84, 0x2026: 0x85, //
  0x2020: 0x86, 0x2021: 0x87, 0x02C6: 0x88, 0x2030: 0x89, 0x0160: 0x8A,
  0x2039: 0x8B, 0x0152: 0x8C, 0x017D: 0x8E, 0x2018: 0x91, 0x2019: 0x92,
  0x201C: 0x93, 0x201D: 0x94, 0x2022: 0x95, 0x2013: 0x96, 0x2014: 0x97,
  0x02DC: 0x98, 0x2122: 0x99, 0x0161: 0x9A, 0x203A: 0x9B, 0x0153: 0x9C,
  0x017E: 0x9E, 0x0178: 0x9F,
};

/// Look-alikes for common symbols outside WinAnsi.
const _lookAlikes = <int, String>{
  0x2264: '<=', 0x2265: '>=', 0x2212: '-', 0x2010: '-', 0x2011: '-', //
  0x2032: "'", 0x2033: '"', 0x00A0: ' ', 0x2009: ' ', 0x202F: ' ',
  0x200B: '', 0xFEFF: '', 0x200C: '', 0x200D: '',
};

/// Placeholder for characters the built-in fonts cannot draw.
const unsupportedCharPlaceholder = '?';

/// Text the built-in (Latin) PDF fonts, plus any fallback font for which
/// [fallbackSupports] is true (bundled Tamil / Devanagari), can draw.
/// Other characters (emoji, other scripts…) become
/// [unsupportedCharPlaceholder]; the PDF then carries a note to check the
/// originals. With [keepUnicode] (text shaped by Flutter, see
/// shaped_pdf_text.dart) typographic marks stay as Unicode instead of
/// WinAnsi bytes. Never throws.
({String text, bool replaced}) pdfSafeText(
  String input, {
  bool Function(int rune)? fallbackSupports,
  bool keepUnicode = false,
}) {
  final out = StringBuffer();
  var replaced = false;
  for (final rune in input.runes) {
    if (rune == 0x0A || (rune >= 0x20 && rune <= 0x7E) || (rune >= 0xA1 && rune <= 0xFF)) {
      out.writeCharCode(rune);
    } else if (fallbackSupports != null && rune > 0xFF && fallbackSupports(rune)) {
      out.writeCharCode(rune);
    } else if (_winAnsi[rune] case final code?) {
      out.writeCharCode(keepUnicode ? rune : code);
    } else if (_lookAlikes[rune] case final s?) {
      out.write(s);
    } else if (rune == 0x09 || rune == 0x0D) {
      out.write(' ');
    } else if (rune >= 0x0300 && rune <= 0x036F) {
      // Combining accent: drop it, keep the base letter.
    } else {
      out.write(unsupportedCharPlaceholder);
      replaced = true;
    }
  }
  return (text: out.toString(), replaced: replaced);
}

const _primary = PdfColor.fromInt(0xFF1565C0);
const _navy = PdfColor.fromInt(0xFF12304A);
const _muted = PdfColor.fromInt(0xFF5F7182);
const _border = PdfColor.fromInt(0xFFD9E4EF);
const _lightBlue = PdfColor.fromInt(0xFFE8F1FB);
const _highRed = PdfColor.fromInt(0xFFC23B3B);

/// Builds the theme of the summary PDF: built-in Helvetica for Latin text,
/// with [fonts] (if any) as per-character fallback for Indian scripts.
pw.ThemeData summaryPdfTheme(SummaryPdfFonts? fonts) => pw.ThemeData.withFont(
      base: pw.Font.helvetica(),
      bold: pw.Font.helveticaBold(),
      italic: pw.Font.helveticaOblique(),
      boldItalic: pw.Font.helveticaBoldOblique(),
      fontFallback: fonts?.regular ?? const [],
    );

/// A4 PDF of [summary]. Latin text uses the PDF built-in Helvetica fonts.
/// With [fonts] (see [SummaryPdfFonts.loadBundled]) Tamil and Devanagari
/// runs are shaped by Flutter's text engine and embedded as images (see
/// shaped_pdf_text.dart); if that is unavailable they are drawn glyph by
/// glyph with the bundled Noto fonts. Without [fonts] they become "?".
Future<Uint8List> buildDoctorSummaryPdf(DoctorSummary summary, {SummaryPdfFonts? fonts}) async {
  if (fonts == null) return buildDoctorSummaryDocument(summary).save();
  final shaped = ShapedTextCache();
  // Pass 1 records each complex-script run with the width layout gives it;
  // the runs are rasterised; pass 2 finds them all (column and page widths
  // never depend on how a run is drawn). Later passes are a safety net; a
  // run still missing after them is drawn glyph by glyph.
  for (var pass = 1;; pass++) {
    final bytes = await buildDoctorSummaryDocument(summary, fonts: fonts, shaped: shaped).save();
    if (!shaped.hasPending || pass == 3) return bytes;
    // Fonts are only registered with the text engine when there is
    // something to shape (an all-English summary is a single pass).
    if (!await loadShapingFonts()) return buildDoctorSummaryDocument(summary, fonts: fonts).save();
    await shaped.rasterisePending();
  }
}

/// The summary as a [pw.Document] (before saving), see [buildDoctorSummaryPdf].
/// Headings and labels are in the app's language ([currentL10n]); Tamil
/// needs [fonts] (Noto Sans Tamil). With [shaped], text runs containing
/// Tamil / Devanagari are taken from that cache as shaped images (and
/// recorded there when missing); Latin-only text is always PDF text.
pw.Document buildDoctorSummaryDocument(DoctorSummary summary, {SummaryPdfFonts? fonts, ShapedTextCache? shaped}) {
  final l = currentL10n;
  var replaced = false;
  final boldFallback = fonts?.bold ?? const <pw.Font>[];
  String t(String s, {bool keepUnicode = false}) {
    final r = pdfSafeText(s, fallbackSupports: fonts?.supports, keepUnicode: keepUnicode);
    if (r.replaced) replaced = true;
    return r.text;
  }

  bool shape(String s) => shaped != null && needsShaping(s);

  pw.Widget plainText(String s, {double size = 10, bool bold = false, PdfColor? color}) => pw.Text(
        t(s),
        style: pw.TextStyle(
          fontSize: size,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          fontFallback: bold ? boldFallback : const [],
          color: color ?? _navy,
        ),
      );

  pw.Widget text(String s, {double size = 10, bool bold = false, PdfColor? color}) => shape(s)
      ? shaped!.widget(
          [ShapedSpan(t(s, keepUnicode: true), bold: bold, color: color ?? _navy)],
          size,
          plainText(s, size: size, bold: bold, color: color),
        )
      : plainText(s, size: size, bold: bold, color: color);

  pw.Widget section(String title) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 16, bottom: 6),
        child: pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 3),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: _primary, width: 1)),
          ),
          child: text(title, size: 13, bold: true, color: _primary),
        ),
      );

  pw.Widget none(String s) => text(s, color: _muted);

  pw.Widget cell(String s, {bool bold = false, PdfColor? color}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        child: text(s, size: 9, bold: bold, color: color),
      );

  pw.Widget plainField(String label, String value) => pw.RichText(
          text: pw.TextSpan(
            style: const pw.TextStyle(fontSize: 10, color: _navy),
            children: [
              pw.TextSpan(text: t('$label: '), style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontFallback: boldFallback)), // l10n-ignore: label is already localized
              pw.TextSpan(text: t(value)),
            ],
          ),
        );

  pw.Widget field(String label, String value) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 3),
        child: shape('$label$value')
            ? shaped!.widget(
                [
                  ShapedSpan(t('$label: ', keepUnicode: true), bold: true, color: _navy), // l10n-ignore: label is already localized
                  ShapedSpan(t(value, keepUnicode: true), color: _navy),
                ],
                10,
                plainField(label, value),
              )
            : plainField(label, value),
      );

  final s = summary;
  final range = recordsRangeText(s);
  final body = <pw.Widget>[
    text(s.title, size: 18, bold: true),
    pw.SizedBox(height: 4),
    text(generatedLine(s), color: _muted),
    pw.SizedBox(height: 4),
    text(summaryIntro, size: 9, color: _muted),

    section(l.sumPatient),
    field(l.sumName, s.name),
    if (s.relation != null) field(l.sumRelation, isMeRelation(s.relation) ? l.relationMe : s.relation!),
    field(l.sumAge, s.age == null ? l.sumNotWritten : writtenValueText(s.age!)),
    field(l.sumGender, s.sex == null ? l.sumNotWritten : writtenValueText(s.sex!)),
    field(l.sumRecordsDated, range ?? l.sumNoDated),

    section(l.sumRecentTests),
    if (s.labTests.isEmpty)
      none(l.sumNoTests)
    else
      pw.Table(
        border: pw.TableBorder.all(color: _border, width: 0.5),
        columnWidths: const {
          0: pw.FlexColumnWidth(2.2),
          1: pw.FlexColumnWidth(2),
          2: pw.FlexColumnWidth(1.5),
          3: pw.FlexColumnWidth(1.1), // room for one word, also in Tamil
          4: pw.FlexColumnWidth(2.9),
        },
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: _lightBlue),
            repeat: true,
            children: [
              for (final h in [l.sumColTest, l.sumColLatest, l.sumColRange, l.sumColFlag, l.sumColPrevious])
                cell(h, bold: true),
            ],
          ),
          for (final test in s.labTests)
            pw.TableRow(children: [
              cell(test.name, bold: true),
              cell('${test.latestWithUnit}\n${formatShortDate(test.latest.date)}'),
              cell(test.latest.referenceRange ?? '—'),
              cell(test.latest.flagLabel ?? '',
                  bold: true,
                  color: test.latest.position == RangePosition.high ? _highRed : _navy),
              cell(previousValuesText(test)),
            ]),
        ],
      ),
    if (s.labTests.isNotEmpty) ...[
      pw.SizedBox(height: 4),
      text(l.sumFlagNote, size: 8, color: _muted),
    ],
    if (s.undatedLabReports > 0) ...[
      pw.SizedBox(height: 4),
      text(undatedLabNote(s.undatedLabReports), size: 8, color: _muted),
    ],

    section(l.sumMedicinesRecent),
    text(l.sumMedicinesNote(DoctorSummary.medicineWindowDays), size: 8, color: _muted),
    pw.SizedBox(height: 4),
    if (s.medicines.isEmpty) none(l.sumNoMedicines(DoctorSummary.medicineWindowDays)),
    for (final m in s.medicines)
      pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 5),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            text(m.name, bold: true),
            if (medicineDetails(m).isNotEmpty) text(medicineDetails(m), size: 9),
            text(prescribedLine(m), size: 9, color: _muted),
          ],
        ),
      ),
    if (s.undatedPrescriptions > 0) text(undatedPrescriptionNote(s.undatedPrescriptions), size: 8, color: _muted),
    if (s.doses case final d?) ...[
      pw.SizedBox(height: 4),
      text(summaryDoseLine(d, days: DoctorSummary.doseWindowDays), bold: true),
      if (s.missedDoses.isNotEmpty) ...[
        text(summaryMissedHeading, size: 9, color: _muted),
        for (final m in s.missedDoses) text(summaryMissedLine(m.name, m.missed, m.total), size: 9),
      ],
      text(doseSourceNote, size: 8, color: _muted),
    ],

    section(l.sumDiagnoses),
    if (s.diagnoses.isEmpty) none(l.sumNoDiagnoses),
    for (final d in s.diagnoses)
      pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 5),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            text(d.text),
            text('${summaryDate(d.date)} · ${d.source}', size: 9, color: _muted),
          ],
        ),
      ),

    section(l.sumDocumentsIncluded),
    pw.Table(
      border: pw.TableBorder.all(color: _border, width: 0.5),
      columnWidths: const {
        0: pw.FlexColumnWidth(1.3),
        1: pw.FlexColumnWidth(1.6),
        2: pw.FlexColumnWidth(2.2),
        3: pw.FlexColumnWidth(2.2),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _lightBlue),
          repeat: true,
          children: [for (final h in [l.sumColDate, l.sumColType, l.sumColTitle, l.sumColHospital]) cell(h, bold: true)],
        ),
        for (final d in s.documents)
          pw.TableRow(children: [
            cell(summaryDate(d.date)),
            cell(d.type.label),
            cell(d.title),
            cell(d.hospital ?? '—'),
          ]),
      ],
    ),
  ];

  // Added after the body is built, so it knows whether anything was replaced.
  final fontNote = replaced
      ? [
          pw.SizedBox(height: 12),
          text(l.sumFontNote(unsupportedCharPlaceholder), size: 8, color: _muted),
        ]
      : const <pw.Widget>[];

  final doc = pw.Document(
    title: l.sumHealthSummary,
    creator: 'MedRecords',
    theme: summaryPdfTheme(fonts),
  );
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(40, 40, 40, 36),
    footer: (context) => pw.Container(
      margin: const pw.EdgeInsets.only(top: 12),
      padding: const pw.EdgeInsets.only(top: 4),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _border, width: 0.5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(child: text(summaryDisclaimer, size: 8, color: _muted)),
          // Fixed width, so the disclaimer's width never depends on how the
          // page number is drawn (shaped runs are cached per width).
          pw.Container(
            width: 72,
            alignment: pw.Alignment.centerRight,
            child: text(l.sumPage(context.pageNumber, context.pagesCount), size: 8, color: _muted),
          ),
        ],
      ),
    ),
    build: (context) => [...body, ...fontNote],
  ));
  return doc;
}
