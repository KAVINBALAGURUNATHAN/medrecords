import 'dart:typed_data';

import 'medical_document.dart';

class UnsupportedDocumentFormatException implements Exception {
  const UnsupportedDocumentFormatException(this.extension);
  final String extension;

  @override
  String toString() => 'UnsupportedDocumentFormatException($extension)';
}

/// The only API the UI uses for documents. Implementations hide both the
/// database and the file storage.
abstract interface class DocumentRepository {
  /// All documents with their structured details, newest document date
  /// first (undated documents last). Emits again on every change.
  Stream<List<MedicalDocument>> watchAll();

  Future<MedicalDocument?> findById(int id);

  /// A document whose original file has exactly this SHA-256, if any.
  Future<MedicalDocument?> findByContentHash(String contentHash);

  /// Copies the file at [sourcePath] into private storage and records its
  /// metadata and structured details. The source file is never modified.
  /// If any step fails, no partial record or orphan file is left behind.
  Future<MedicalDocument> importDocument({
    required String sourcePath,
    required NewDocumentMetadata metadata,
  });

  /// The original file contents, byte-for-byte as imported.
  Future<Uint8List> readOriginal(MedicalDocument document);

  /// Removes the record, its structured details and its stored file.
  Future<void> delete(MedicalDocument document);
}
