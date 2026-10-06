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

  /// Same documents, order and details as [watchAll], but without
  /// [MedicalDocument.extractedText] (always null here): the full PDF/OCR
  /// text can be large and lists never show it. Use [findById] for one
  /// complete record (details and edit screens).
  Stream<List<MedicalDocument>> watchSummaries();

  /// Ids of documents whose extracted text contains [term], ignoring case
  /// exactly like `String.toLowerCase` does. Done in the database so the
  /// text is not loaded for every search.
  Future<Set<int>> idsWithExtractedTextContaining(String term);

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

  /// Replaces the user-verified information of an existing record with
  /// [metadata] (all fields, including the person, and structured details,
  /// in one transaction).
  /// The stored original file, import date, extracted text and duplicate
  /// fingerprint are never changed.
  Future<MedicalDocument> updateDocument(MedicalDocument document, NewDocumentMetadata metadata);

  /// Sets (or with null, clears) the family member a record belongs to.
  /// Nothing else about the record changes.
  Future<void> assignPerson(int documentId, int? personId);

  /// Sets the next visit (follow-up) date chosen by the user. Only
  /// follow_up_date changes: document/report dates, extracted fields and
  /// reminders are untouched.
  Future<void> setFollowUpDate(int documentId, DateTime date);

  /// The original file contents, byte-for-byte as imported.
  Future<Uint8List> readOriginal(MedicalDocument document);

  /// Removes the record, its structured details and its stored file.
  Future<void> delete(MedicalDocument document);
}
