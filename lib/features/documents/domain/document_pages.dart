import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'medical_document.dart';

/// The duplicate fingerprint of a record made of several page files: the
/// SHA-256 of its pages' SHA-256s, sorted, so the same photos saved again
/// (in any order) are recognised as the same record. A single page keeps
/// its own file hash, exactly as before v20.
String combinedPagesHash(List<String> pageHashes) {
  if (pageHashes.length == 1) return pageHashes.single;
  final sorted = [...pageHashes]..sort();
  return sha256.convert(utf8.encode(sorted.join('\n'))).toString();
}

/// A new page to store: the picked file and its SHA-256.
class NewPage {
  const NewPage({required this.sourcePath, this.contentHash});

  final String sourcePath;
  final String? contentHash;
}

/// Multi-page records (v20). Implemented by the app's repository next to
/// DocumentRepository; kept separate so simple implementations of that
/// interface (tests, previews) need not know about pages.
abstract interface class DocumentPagesRepository {
  /// Like DocumentRepository.importDocument, for a record made of [pages]
  /// in order (at least one). Each page is copied and encrypted as its own
  /// file; [NewDocumentMetadata.contentHash] should be [combinedPagesHash]
  /// of the page hashes. If any step fails, no partial record or file
  /// remains.
  Future<MedicalDocument> importPages({required List<NewPage> pages, required NewDocumentMetadata metadata});

  /// The decrypted bytes of page 1 of [documentId] when it is a photo
  /// (for list thumbnails); null for a PDF or a missing record.
  Future<Uint8List?> firstPageImage(int documentId);

  /// The decrypted bytes of one page.
  Future<Uint8List> readPage(DocumentPage page);

  /// Sets the viewing rotation of a page (quarter turns clockwise, 0-3).
  Future<void> setPageRotation(int pageId, int quarterTurns);

  /// Puts the pages of [documentId] in the order of [pageIds] (all its
  /// pages, each once). Page 1 becomes the record's main file.
  Future<void> reorderPages(int documentId, List<int> pageIds);

  /// Appends the pages of [otherId] to [targetId] (both must belong to the
  /// same person) and removes the record [otherId]. Its page files are
  /// kept (now pages of [targetId]); its lab results, medicines, reference
  /// sections and listed discharge items are appended to [targetId]
  /// (duplicates skipped) and its text is appended. Other single-value
  /// fields of [otherId] are not kept: the caller must have told the user.
  Future<MedicalDocument> combineRecords({required int targetId, required int otherId});
}
