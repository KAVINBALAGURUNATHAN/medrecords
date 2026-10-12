import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/summary/data/doctor_summary_pdf.dart';
import 'package:medrecords/features/summary/data/doctor_summary_pdf_fonts.dart';
import 'package:medrecords/features/summary/data/shaped_pdf_text.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart' as rx;

void main() {
  test('probe', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadShapingFonts(rootBundle);
    final fonts = await SummaryPdfFonts.loadBundled(rootBundle);
    final cache = ShapedTextCache();
    for (final withTheme in [false, true]) {
      Future<List<int>> build() async {
        final doc = pw.Document(theme: withTheme ? summaryPdfTheme(fonts) : null);
        doc.addPage(pw.Page(
            pageFormat: const PdfPageFormat(200, 30),
            margin: pw.EdgeInsets.zero,
            build: (c) => pw.Table(children: [
                  pw.TableRow(children: [
                    pw.Padding(
                        padding: const pw.EdgeInsets.all(3),
                        child: pw.Text('Lab Report', style: const pw.TextStyle(fontSize: 9))),
                    pw.Padding(
                        padding: const pw.EdgeInsets.all(3),
                        child: cache.widget([const ShapedSpan('10 செப். 2026', color: PdfColors.black)], 9, pw.Text('x'))),
                  ])
                ])));
        return doc.save();
      }

      await build();
      await cache.rasterisePending();
      final bytes = await build();
      await rx.pdfrxInitialize();
      final d = await rx.PdfDocument.openData(bytes as dynamic);
      final page = d.pages.first;
      const s = 10;
      final r = (await page.render(
          width: 200 * s, height: 30 * s, fullWidth: 200.0 * s, fullHeight: 30.0 * s, backgroundColor: 0xFFFFFFFF))!;
      int top(int x0, int x1) {
        for (var y = 0; y < 30 * s; y++) {
          for (var x = x0; x < x1; x++) {
            if (r.pixels[(y * 200 * s + x) * 4] < 128) return y;
          }
        }
        return -1;
      }

      int bottom(int x0, int x1) {
        var last = -1;
        for (var y = 0; y < 30 * s; y++) {
          for (var x = x0; x < x1; x++) {
            if (r.pixels[(y * 200 * s + x) * 4] < 128) last = y;
          }
        }
        return last;
      }

      // ignore: avoid_print
      print('PROBE theme=$withTheme L: ${top(30, 60)}-${bottom(30, 60)}  1: ${top(1030, 1080)}-${bottom(1030, 1080)}');
    }
  });
}
