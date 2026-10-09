import 'dart:typed_data';

/// Renders whole PDF pages to compressed images for "Read handwriting with
/// cloud AI" (only after the user's consent). Whole pages, never crops:
/// crops that cut through handwriting cause misreads.
abstract interface class PageImageRenderer {
  /// The first [maxPages] pages of the PDF at [path] as JPEG images whose
  /// long edge is at most [longEdge] pixels. Throws on an unreadable file.
  Future<List<Uint8List>> renderJpegPages(
    String path, {
    int maxPages = maxCloudPages,
    int longEdge = cloudLongEdge,
    int quality = cloudJpegQuality,
  });
}

/// At most this many pages of one document are sent in one request (the
/// service accepts 6).
const maxCloudPages = 6;

/// Long edge of a page image sent to cloud AI: enough for handwriting,
/// small enough for a phone upload (~150-400 KB per page).
const cloudLongEdge = 1600;
const cloudJpegQuality = 80;
