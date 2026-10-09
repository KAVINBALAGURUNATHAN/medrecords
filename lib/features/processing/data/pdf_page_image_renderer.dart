import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdfrx/pdfrx.dart';

import '../../../core/security/app_logger.dart';
import '../domain/page_image_renderer.dart';
import '../domain/text_extraction.dart';

/// [PageImageRenderer] with pdfrx (render) and package:image (JPEG). Pages
/// are rendered in memory and never written to disk.
class PdfPageImageRenderer implements PageImageRenderer {
  const PdfPageImageRenderer();

  @override
  Future<List<Uint8List>> renderJpegPages(
    String path, {
    int maxPages = maxCloudPages,
    int longEdge = cloudLongEdge,
    int quality = cloudJpegQuality,
  }) async {
    final PdfDocument doc;
    try {
      doc = await PdfDocument.openFile(path);
    } catch (e) {
      AppLogger.error('pdf_render_open', e);
      throw const UnreadableDocumentException();
    }
    try {
      final out = <Uint8List>[];
      for (final page in doc.pages.take(maxPages)) {
        final scale = longEdge / max(page.width, page.height);
        final w = max(1, (page.width * scale).round());
        final h = max(1, (page.height * scale).round());
        final rendered = await page.render(
          fullWidth: w.toDouble(),
          fullHeight: h.toDouble(),
          width: w,
          height: h,
          backgroundColor: 0xFFFFFFFF,
        );
        if (rendered == null) continue;
        final Uint8List pixels;
        final (pw, ph) = (rendered.width, rendered.height);
        try {
          pixels = Uint8List.fromList(rendered.pixels);
        } finally {
          rendered.dispose();
        }
        // JPEG encoding is pure Dart: keep it off the UI isolate.
        out.add(await Isolate.run(() => encodeBgraAsJpeg(pixels, pw, ph, quality: quality)));
      }
      return out;
    } finally {
      await doc.dispose();
    }
  }

  /// BGRA8888 pixels -> JPEG bytes.
  static Uint8List encodeBgraAsJpeg(Uint8List bgra, int width, int height, {int quality = cloudJpegQuality}) {
    final image = img.Image.fromBytes(
      width: width,
      height: height,
      bytes: bgra.buffer,
      bytesOffset: bgra.offsetInBytes,
      numChannels: 4,
      order: img.ChannelOrder.bgra,
    );
    return img.encodeJpg(image, quality: quality);
  }
}
