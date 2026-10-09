import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/processing/application/document_processing_service.dart';
import 'package:medrecords/features/processing/domain/cloud_document_reader.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/processing/domain/llm_medical_extractor.dart';
import 'package:medrecords/features/processing/domain/medicine_cross_check.dart';
import 'package:medrecords/features/processing/domain/page_image_renderer.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';

// Synthetic data only.
const _printed = 'Dr. S. Kumar MBBS MD\nCity Clinic\nPt: Test Person\nDate: 15/09/26\nRx\nTab Metformin 500\n1-0-1 after food x 30d';

class _Text implements DocumentTextExtractor {
  _Text(this.text, this.method, {this.pageCount = 1});
  final String text;
  final ExtractionMethod method;
  final int pageCount;

  @override
  Future<TextExtractionResult> extract(String path, DocumentFileKind kind, {void Function(String status)? onProgress}) async =>
      TextExtractionResult(text: text, method: method, pageCount: pageCount);
}

class _Renderer implements PageImageRenderer {
  _Renderer(this.pages);
  final int pages;
  final calls = <(String, int, int, int)>[];

  @override
  Future<List<Uint8List>> renderJpegPages(String path,
      {int maxPages = maxCloudPages, int longEdge = cloudLongEdge, int quality = cloudJpegQuality}) async {
    calls.add((path, maxPages, longEdge, quality));
    return [for (var i = 0; i < (pages < maxPages ? pages : maxPages); i++) Uint8List.fromList([0xFF, 0xD8, i])];
  }
}

const _pagesReply = <String, Object?>{
  'document_type': {'status': 'FOUND', 'value': 'prescription'},
  'doctor': {
    'status': 'FOUND',
    'value': 'Dr. A. Rao',
    'evidence': 'Dr. A. Rao',
    'evidence_box': {'page': 1, 'box': [60, 40, 420, 90]},
  },
  'hospital': {
    'status': 'FOUND',
    'value': 'Sun Clinic',
    'evidence': 'Sun Clinic',
    'evidence_box': {'page': 1, 'box': [0, 0, 1000, 1000]}, // whole page: not a box
  },
  'medicines': [
    {
      'name': 'Mucolite SR',
      'frequency': '1-0-1',
      'evidence': 'Mucolite SR 1-0-1',
      'status': 'UNCERTAIN',
      'evidence_box': {'page': 1, 'box': [80, 300, 700, 340]},
    },
    {
      'name': 'Mucolite SR',
      'frequency': '1-0-1',
      'duration': 'x 5d',
      'evidence': 'Mucolite SR 1-0-1 x 5d',
      'status': 'FOUND',
      'evidence_box': {'page': 2, 'box': [80, 120, 700, 160]},
    },
  ],
};

class _Reader implements CloudDocumentReader {
  final texts = <String>[];
  final photos = <int>[];
  final pageSets = <List<CloudPage>>[];

  @override
  Future<CloudReadResult> readText(String text) async {
    texts.add(text);
    return const CloudReadResult(provider: 'gemini', model: 'm-text', reply: _pagesReply);
  }

  @override
  Future<CloudReadResult> readImage(Uint8List bytes, String mimeType) async {
    photos.add(bytes.length);
    return const CloudReadResult(provider: 'gemini', model: 'm-photo', reply: _pagesReply);
  }

  @override
  Future<CloudReadResult> readImages(List<CloudPage> pages) async {
    pageSets.add(pages);
    return const CloudReadResult(provider: 'gemini', model: 'm-pages', reply: _pagesReply);
  }

  @override
  Future<String?> providerName() async => 'gemini';
}

class _Repo implements DocumentRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

DocumentProcessingService _service(DocumentTextExtractor x, {_Reader? reader, PageImageRenderer? renderer}) =>
    DocumentProcessingService(
      textExtractor: x,
      documents: _Repo(),
      fingerprinter: (_) async => 'h',
      cloudReader: reader ?? _Reader(),
      pageRenderer: renderer,
      readFile: (_) async => Uint8List.fromList([1, 2, 3]),
    );

void main() {
  test('image-only (scanned) PDF -> page images; text PDF with the details -> text', () async {
    final renderer = _Renderer(2);
    final scanned = _service(_Text('Dr. S. Kumar\nRx\nTab Metformin 500 1-0-1', ExtractionMethod.ocr), renderer: renderer);
    final o1 = await scanned.analyze('scan.pdf', DocumentFileKind.pdf);
    expect(scanned.cloudInputFor(o1, DocumentFileKind.pdf), CloudInput.pages);

    final noText = _service(_Text('', ExtractionMethod.ocr), renderer: renderer);
    final o2 = await noText.analyze('blank.pdf', DocumentFileKind.pdf);
    expect(noText.cloudInputFor(o2, DocumentFileKind.pdf), CloudInput.pages, reason: 'no text layer at all');

    final printed = _service(_Text(_printed, ExtractionMethod.pdfText), renderer: renderer);
    final o3 = await printed.analyze('printed.pdf', DocumentFileKind.pdf);
    expect(DocumentProcessingService.handwritingLikely(o3, DocumentFileKind.pdf), isFalse);
    expect(printed.cloudInputFor(o3, DocumentFileKind.pdf), CloudInput.text);

    // A text layer that yields almost nothing (handwritten notes) -> pages.
    final sparse = _service(_Text('City Clinic\nPhone 0000 0000\nTimings 10 am to 1 pm', ExtractionMethod.pdfText), renderer: renderer);
    final o4 = await sparse.analyze('form.pdf', DocumentFileKind.pdf);
    expect(sparse.cloudInputFor(o4, DocumentFileKind.pdf), CloudInput.pages);

    // Without a renderer nothing changes: text when there is text.
    final old = _service(_Text('Dr. S. Kumar\nRx\nTab Metformin 500 1-0-1', ExtractionMethod.ocr));
    expect(old.cloudInputFor(await old.analyze('scan.pdf', DocumentFileKind.pdf), DocumentFileKind.pdf), CloudInput.text);
    expect(renderer.calls, isEmpty, reason: 'nothing is rendered before consent');
  });

  test('pages are sent whole (up to 6), values UNCERTAIN, boxes validated, repeats cross-checked', () async {
    final reader = _Reader();
    final renderer = _Renderer(9);
    final s = _service(_Text('', ExtractionMethod.ocr, pageCount: 9), reader: reader, renderer: renderer);
    final first = await s.analyze('scan.pdf', DocumentFileKind.pdf);
    expect(s.cloudPageCount(first), (sent: 6, total: 9));

    final o = await s.analyzeWithCloud(first, path: 'scan.pdf', kind: DocumentFileKind.pdf);
    expect(renderer.calls, [('scan.pdf', 6, 1600, 80)]);
    expect(reader.pageSets.single, hasLength(6));
    expect(reader.pageSets.single.every((p) => p.mimeType == 'image/jpeg'), isTrue);
    expect(reader.texts, isEmpty);
    expect(o.cloudInput, CloudInput.pages);
    expect(o.cloudPages, hasLength(6));
    expect(o.cloudModel, 'm-pages');

    // Nothing read from images is FOUND.
    expect(o.record.doctor.isUncertain, isTrue);
    expect(o.record.doctor.reason, LlmMedicalExtractor.unverifiedReason);
    expect(o.record.hospital.isUncertain, isTrue);

    // Valid box kept, whole-page box dropped.
    expect(o.evidence.fields['doctor']?.page, 1);
    expect(o.evidence.fields.containsKey('hospital'), isFalse);

    // Same medicine on pages 1 and 2 with the same dose: one row.
    expect(o.record.medicines, hasLength(1));
    final med = o.record.medicines.single;
    expect(med.value.page, 1);
    expect(med.value.duration, 'x 5d');
    expect(med.isUncertain, isTrue, reason: 'still to be confirmed');
    expect(med.uncertainReason, contains(MedicineCrossCheck.alsoOnPage(2)));
  });

  test('a photo is still sent as one photo; its boxes are on page 1', () async {
    final reader = _Reader();
    final s = _service(_Text(_printed, ExtractionMethod.ocr), reader: reader, renderer: _Renderer(1));
    final first = await s.analyze('p.jpg', DocumentFileKind.image);
    expect(s.cloudInputFor(first, DocumentFileKind.image), CloudInput.image);
    final o = await s.analyzeWithCloud(first, path: 'p.jpg', kind: DocumentFileKind.image);
    expect(reader.photos, [3]);
    expect(reader.pageSets, isEmpty);
    expect(o.cloudPages, hasLength(1));
    expect(o.evidence.fields['doctor']?.page, 1);
    // Page-2 box is not valid for a single photo, so the repeat has no page.
    expect(o.record.medicines, hasLength(2));
  });

  test('rendering failure is a friendly error', () async {
    final s = _service(_Text('', ExtractionMethod.ocr), renderer: _FailingRenderer());
    final first = await s.analyze('scan.pdf', DocumentFileKind.pdf);
    await expectLater(
      s.analyzeWithCloud(first, path: 'scan.pdf', kind: DocumentFileKind.pdf),
      throwsA(isA<LlmException>().having((e) => e.message, 'm', contains('could not be prepared'))),
    );
  });
}

class _FailingRenderer implements PageImageRenderer {
  @override
  Future<List<Uint8List>> renderJpegPages(String path, {int maxPages = 6, int longEdge = 1600, int quality = 80}) =>
      throw const UnreadableDocumentException();
}
