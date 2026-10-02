// TESTING ONLY (throwaway): extracts the real pdfrx text layer of every PDF
// in this folder to <name>.txt, exactly as LocalDocumentTextExtractor does
// (loadStructuredText().fullText per page, pages joined with '\n\n').
// Run: flutter test test_messy/pdf_corpus/_extract_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';

void main() {
  test('extract pdf text', () async {
    await pdfrxInitialize();
    final dir = Directory('test_messy/pdf_corpus');
    final pdfs = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.pdf'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    expect(pdfs, isNotEmpty);
    for (final f in pdfs) {
      final doc = await PdfDocument.openFile(f.path);
      final pages = <String>[];
      for (final page in doc.pages) {
        pages.add((await page.loadStructuredText()).fullText);
      }
      await doc.dispose();
      final out = File(f.path.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '.txt'));
      out.writeAsStringSync(pages.join('\n\n'));
      // ignore: avoid_print
      print('${out.path}: ${pages.length} page(s)');
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
