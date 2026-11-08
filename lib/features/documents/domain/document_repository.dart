import 'dart:typed_data';

import '../../people/domain/patient_identity.dart';
import '../../people/domain/person.dart';
import 'document_type.dart';
import 'medical_document.dart';

class UnsupportedDocumentFormatException implements Exception {
  const UnsupportedDocumentFormatException(this.extension);
  final String extension;

  @override
  String toString() => 'UnsupportedDocumentFormatException($extension)';
}

/// Saving would store a file that is already saved. [samePerson]: the same
/// family member already has this exact file (always refused). Otherwise
/// the copy belongs to someone else or to no one, and saving needs
/// [NewDocumentMetadata.sharedFileConfirmed].
class DuplicateDocumentException implements Exception {
  const DuplicateDocumentException({required this.existingId, required this.existingPersonId, required this.samePerson});

  final int existingId;
  final int? existingPersonId;
  final bool samePerson;

  @override
  String toString() => 'DuplicateDocumentException(existing: $existingId, samePerson: $samePerson)';
}

/// The only API the UI uses for documents. Implementations hide both the
/// database and the file storage.
abstract interface class DocumentRepository {
  /// All documents with their structured details, newest document date
  /// first (undated documents last). Emits again on every change.
  Stream<List<MedicalDocument>> watchAll();

  /// Same order and details as [watchAll], but without
  /// [MedicalDocument.extractedText] (always null here): the full PDF/OCR
  /// text can be large and lists never show it. Use [findById] for one
  /// complete record (details and edit screens).
  ///
  /// Only the documents of [person] (one person, or the unassigned ones),
  /// filtered in the database together with their details; another
  /// person's documents, lab results or medicines are never loaded.
  /// [PersonFilter.all] (the default) is for screens that intentionally
  /// span everyone (Everyone mode, assigning records).
  Stream<List<MedicalDocument>> watchSummaries({PersonFilter person = PersonFilter.all});

  /// Whether any document exists. Emits again on every change. Cheap: no
  /// rows or details are loaded.
  Stream<bool> watchHasAny();

  /// Ids of documents of [person] whose extracted text contains [term],
  /// ignoring case exactly like `String.toLowerCase` does. Done in the
  /// database so the text is not loaded for every search.
  Future<Set<int>> idsWithExtractedTextContaining(String term, {PersonFilter person = PersonFilter.all});

  /// The complete record [id], whoever it belongs to. Screens opening a
  /// record for the person being viewed use [findOwned].
  Future<MedicalDocument?> findById(int id);

  /// The complete record [id] only when it belongs to [owner] (one person,
  /// or unassigned); null when it is missing or belongs to someone else.
  /// [PersonFilter.all] skips the check (Everyone mode).
  Future<MedicalDocument?> findOwned(int id, PersonFilter owner);

  /// A document whose original file has exactly this SHA-256, if any.
  Future<MedicalDocument?> findByContentHash(String contentHash);

  /// Every document whose original file has exactly this SHA-256, whoever
  /// it belongs to, oldest first (for the duplicate prompts).
  Future<List<MedicalDocument>> findAllByContentHash(String contentHash);

  /// Saved documents of [personId] (null = unassigned) with the same
  /// [type] and event date ([documentDate]; null = undated) whose text
  /// looks like [text] (see `looksLikeSameDocument`), most similar first.
  /// Only that person's, type's and date's rows are read.
  Future<List<MedicalDocument>> findNearDuplicates({
    required int? personId,
    required DocumentType type,
    required DateTime? documentDate,
    required String? text,
  });

  /// Saving for a person the document does not name, or without a clear
  /// name, throws `IdentityNotResolvedException` unless
  /// [NewDocumentMetadata.identity] covers it (see `enforceIdentity`).
  /// Applies to [importDocument], [updateDocument] (when the person or the
  /// patient name changes) and [assignPerson]. Restoring a backup does not
  /// go through this interface.
  ///
  /// A file with the same [NewDocumentMetadata.contentHash] as a saved one
  /// throws [DuplicateDocumentException]: always when it is saved for the
  /// same person, otherwise unless [NewDocumentMetadata.sharedFileConfirmed].
  /// Both checks (whose record, duplicate) run before the file is copied
  /// and again inside the transaction that inserts the row.
  ///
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
  /// The stored original file, import date and duplicate fingerprint are
  /// never changed; the extracted text only with
  /// [NewDocumentMetadata.replacesReading].
  Future<MedicalDocument> updateDocument(MedicalDocument document, NewDocumentMetadata metadata);

  /// Sets (or with null, clears) the family member a record belongs to.
  /// Nothing else about the record changes. Moving it to a person whose
  /// name differs from the record's patient name (or a record without one)
  /// needs [identity].
  Future<void> assignPerson(int documentId, int? personId, {IdentityResolution? identity});

  /// The original file contents, byte-for-byte as imported.
  Future<Uint8List> readOriginal(MedicalDocument document);

  /// Removes the record, its structured details and its stored file.
  Future<void> delete(MedicalDocument document);
}

/// An Unassigned record whose printed patient name matches exactly one
/// family member (see `autoOwner`).
class OwnerSuggestion {
  const OwnerSuggestion({
    required this.documentId,
    required this.person,
    required this.documentName,
    this.title,
    this.date,
  });

  final int documentId;
  final Person person;

  /// The patient name stored on the record (as printed / confirmed).
  final String documentName;

  /// The record's title and date, for the list the user checks.
  final String? title;
  final DateTime? date;

  /// Identifies this suggestion (a record for one member); a rename that
  /// makes the record match someone else is a new suggestion.
  String get key => '$documentId:${person.id}';

  @override
  String toString() => 'OwnerSuggestion(doc $documentId -> person ${person.id})';
}

/// Suggests an owner for records saved Unassigned (for example imported
/// before the family member was added): the one family member their printed
/// patient name matches. Only the stored patient name is evidence, never the
/// selected person. Nothing is ever linked without the user confirming each
/// record ([confirmSuggestion]); records that have a person are never touched.
abstract interface class UnassignedOwnerMatcher {
  /// Unassigned records with a stored patient name that matches exactly one
  /// current family member. Ambiguous names (several members) and names
  /// matching nobody are left out. Nothing is changed.
  Future<List<OwnerSuggestion>> suggestOwnersForUnassigned();

  /// The user confirmed [suggestion]: assigns that one record to its member
  /// through the usual identity check (a verified match). False when the
  /// record got a person in the meantime or no longer exists.
  Future<bool> confirmSuggestion(OwnerSuggestion suggestion);
}
