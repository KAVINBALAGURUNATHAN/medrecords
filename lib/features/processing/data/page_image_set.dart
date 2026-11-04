import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../core/security/app_logger.dart';
import '../../documents/domain/medical_document.dart';
import 'image_quality_probe.dart';
import 'local_document_text_extractor.dart';

/// One file of a record: a path (import) or its bytes (a saved record,
/// decrypted in memory).
class PageFile {
  const PageFile.path(String this.path, this.kind) : bytes = null;
  const PageFile.bytes(Uint8List this.bytes, this.kind) : path = null;

  final String? path;
  final Uint8List? bytes;
  final DocumentFileKind kind;

  Future<Uint8List> read() async => bytes ?? await File(path!).readAsBytes();
}

/// Page images of a record for the cloud check: each photo is a page; a
/// PDF's pages are rendered at the size OCR used, so OCR boxes line up.
class FilePageImageSet implements PageImageSet {
  FilePageImageSet(this._files);

  final List<PageFile> _files;
  PdfDocument? _pdf;
  Uint8List? _pdfBytes;
  String? _pdfHash;

  bool get _isPdf => _files.length == 1 && _files.single.kind == DocumentFileKind.pdf;

  @override
  Future<int> pageCount() async => _isPdf ? (await _openPdf())?.pages.length ?? 0 : _files.length;

  Future<PdfDocument?> _openPdf() async {
    if (_pdf != null) return _pdf;
    try {
      _pdfBytes = await _files.single.read();
      _pdfHash = sha256.convert(_pdfBytes!).toString();
      _pdf = await PdfDocument.openData(_pdfBytes!);
      return _pdf;
    } catch (e) {
      AppLogger.error('page_set_open', e);
      return null;
    }
  }

  @override
  Future<LoadedPageImage?> load(int page) async {
    try {
      if (!_isPdf) {
        if (page < 1 || page > _files.length) return null;
        final bytes = await _files[page - 1].read();
        return LoadedPageImage(source: PageImageSource.encoded(bytes), hash: sha256.convert(bytes).toString());
      }
      final doc = await _openPdf();
      if (doc == null || page < 1 || page > doc.pages.length) return null;
      final p = doc.pages[page - 1];
      final size = LocalDocumentTextExtractor.ocrRenderSize(p.width, p.height);
      final w = max(1, size.width.toInt()), h = max(1, size.height.toInt());
      final rendered = await p.render(
        fullWidth: w.toDouble(),
        fullHeight: h.toDouble(),
        width: w,
        height: h,
        backgroundColor: 0xFFFFFFFF,
      );
      if (rendered == null) return null;
      final Uint8List pixels;
      final (pw, ph) = (rendered.width, rendered.height);
      try {
        pixels = Uint8List.fromList(rendered.pixels);
      } finally {
        rendered.dispose();
      }
      final hash = sha256.convert('${_pdfHash!}:page$page'.codeUnits).toString();
      return LoadedPageImage(source: PageImageSource.bgra(pixels, pw, ph), hash: hash);
    } catch (e) {
      AppLogger.error('page_set_load', e);
      return null;
    }
  }

  @override
  Future<void> close() async {
    await _pdf?.dispose();
    _pdf = null;
    _pdfBytes = null;
  }
}
