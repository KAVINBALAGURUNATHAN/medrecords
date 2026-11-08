import '../../people/domain/patient_identity.dart';
import 'document_date_kind.dart';
import 'document_type.dart';
import 'field_review.dart';
import 'follow_up.dart';
import 'medical_details.dart';
import 'verification_status.dart';

/// File formats the app can import and display.
enum DocumentFileKind {
  pdf,
  image;

  static DocumentFileKind? fromExtension(String extension) {
    switch (extension.toLowerCase().replaceFirst('.', '')) {
      case 'pdf':
        return DocumentFileKind.pdf;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'webp':
        return DocumentFileKind.image;
      default:
        return null;
    }
  }
}

/// One page of a record (v20): its own encrypted file. [rotation] is the
/// quarter turns clockwise the user chose for viewing; the file itself is
/// never changed.
class DocumentPage {
  const DocumentPage({
    required this.id,
    required this.position,
    required this.fileRef,
    required this.kind,
    this.rotation = 0,
    this.contentHash,
  });

  /// Null for a page that is not stored as a page row (not loaded).
  final int? id;
  final int position;

  /// Opaque DocumentFileStore reference, like [MedicalDocument.fileRef].
  final String fileRef;
  final DocumentFileKind kind;
  final int rotation;
  final String? contentHash;
}

/// A medical document as seen by the rest of the app. Independent of Drift,
/// so the UI never depends on the database layer.
///
/// Every value here was confirmed by the user. Null means "not specified".
class MedicalDocument {
  const MedicalDocument({
    required this.id,
    required this.type,
    required this.title,
    required this.fileRef,
    required this.fileKind,
    required this.createdAt,
    this.documentDate,
    this.documentDateKind,
    this.reportDate,
    this.doctor,
    this.doctorRole,
    this.doctorSourceLabel,
    this.hospital,
    this.facilityLocation,
    this.patientName,
    this.patientAge,
    this.patientSex,
    this.department,
    this.diagnosis,
    this.notes,
    this.followUpDate,
    this.followUpTime,
    this.followUpInstructions,
    this.followUpKind,
    this.followUpIntervalValue,
    this.followUpIntervalUnit,
    this.testsOrdered,
    this.extractedText,
    this.extractionSource,
    this.extractionEngine,
    this.contentHash,
    this.personId,
    this.hospitalId,
    this.hospitalVisitId,
    this.labResults = const [],
    this.referenceSections = const [],
    this.medicines = const [],
    this.imaging,
    this.bill,
    this.discharge,
    this.otherDetails = const [],
    this.pages = const [],
    this.unresolvedLabResults = const [],
    this.fieldReviews = const [],
    this.verificationStatus = DocumentVerificationStatus.notChecked,
    this.verifiedAt,
  });

  final int id;

  /// Cloud check of the record (v22); notChecked for older records.
  final DocumentVerificationStatus verificationStatus;

  /// When the cloud check last finished, or null.
  final DateTime? verifiedAt;

  /// Lab rows the user left unresolved on review (v21): kept with the
  /// record and shown only on it. Never in [labResults], so Test Results,
  /// charts, the timeline, summaries and reminders never use them.
  final List<LabResult> unresolvedLabResults;

  /// Review trail of the record's values (v21); empty for values that
  /// passed and for every record saved before v21.
  final List<FieldReview> fieldReviews;

  /// Values still waiting for the user (open reviews and unresolved rows).
  int get openReviewCount => fieldReviews.where((r) => r.status.isOpen).length;

  /// The pages of the record in order (v20); page 1 is [fileRef]. Empty
  /// when not loaded (then the record is shown as its one file).
  final List<DocumentPage> pages;

  /// Number of pages; 1 when [pages] was not loaded.
  int get pageCount => pages.isEmpty ? 1 : pages.length;

  /// [pages], or the single file [fileRef] as page 1 when not loaded.
  List<DocumentPage> get allPages =>
      pages.isEmpty ? [DocumentPage(id: null, position: 0, fileRef: fileRef, kind: fileKind)] : pages;

  /// Index in [allPages] of [page] (1-based, as stored with an extracted
  /// row), only when it can be told for sure: a record of several photos
  /// still in the order they were added (page ids rising with position).
  /// Null otherwise (one file, a PDF among the pages, pages reordered or
  /// combined): the viewer then opens at its first page.
  int? pageIndexOf(int? page) {
    if (page == null || page < 1 || pages.length < 2 || page > pages.length) return null;
    final ordered = [...pages]..sort((a, b) => a.position.compareTo(b.position));
    for (final (i, p) in ordered.indexed) {
      if (p.id == null || p.kind != DocumentFileKind.image) return null;
      if (i > 0 && p.id! <= ordered[i - 1].id!) return null;
    }
    return page - 1;
  }

  /// The family member this record belongs to; null = unassigned.
  final int? personId;

  /// The hospital it is filed under (matched from [hospital]); null =
  /// unknown hospital. (v15)
  final int? hospitalId;

  /// The hospital visit it was added to by the user, if any. (v15)
  final int? hospitalVisitId;
  final DocumentType type;
  final String title;

  /// Date written on the document; null when it has none. Never the
  /// import date (that is [createdAt]).
  final DateTime? documentDate;

  /// What kind of date [documentDate] is (v18): from its printed label, or
  /// chosen by the user. Null = unknown, as for every record saved before
  /// v18; never inferred from the document type.
  final DocumentDateKind? documentDateKind;

  /// Date the report was issued, when written separately.
  final DateTime? reportDate;
  final String? doctor;

  /// Role as stated by the document ("Referring doctor"); null if none.
  final String? doctorRole;

  /// Label written before the doctor's name ("Ref Doctor").
  final String? doctorSourceLabel;
  final String? hospital;

  /// Branch / centre location or address of the facility, as written.
  final String? facilityLocation;
  final String? patientName;

  /// Age as written on this document (its age on the document's date).
  final String? patientAge;

  /// Sex as written; null unless the document states it.
  final String? patientSex;

  final String? department;
  final String? diagnosis;
  final String? notes;
  final DateTime? followUpDate;

  /// Time of the next visit, "HH:mm" (24-hour), when written next to the
  /// follow-up date. Null when no time was written (or no date is set).
  final String? followUpTime;
  final String? followUpInstructions;

  /// How the document states the follow-up (v12). Null for records saved
  /// before v12, and when nothing is written; see [followUp].
  final FollowUpKind? followUpKind;

  /// "Review after 4 weeks" -> 4 weeks (v12). Never a date.
  final int? followUpIntervalValue;
  final FollowUpIntervalUnit? followUpIntervalUnit;
  final String? testsOrdered;

  /// Raw text read from the file, kept for reference and search.
  final String? extractedText;

  /// Null for records imported before text extraction existed.
  final ExtractionSource? extractionSource;

  /// What suggested the details (rules / on-device AI / cloud AI).
  final ExtractionEngine? extractionEngine;

  /// SHA-256 of the original file; the same file saved twice has the same
  /// hash. Null for records saved without one.
  final String? contentHash;
  final List<LabResult> labResults;

  /// Reference information printed by the lab (not the patient's results). (v17)
  final List<ReferenceSection> referenceSections;
  final List<Medicine> medicines;
  final ImagingReport? imaging;
  final MedicalBill? bill;

  /// Discharge summary details (v19); null when none were saved.
  final DischargeSummaryDetails? discharge;

  /// "Other details found": printed labelled values no field holds.
  final List<OtherDetail> otherDetails;

  /// Opaque reference understood only by the DocumentFileStore.
  /// Not an absolute path (iOS changes the app container path between
  /// installs/updates, and a future encrypted store may not use paths at all).
  final String fileRef;
  final DocumentFileKind fileKind;

  /// When the file was imported into the app.
  final DateTime createdAt;

  /// What this document says about the next visit: the saved kind and
  /// interval, or (records saved before v12) worked out from the written
  /// follow-up date and instructions. Document information only.
  FollowUpInfo get followUp => followUpKind == null
      ? classifyFollowUp(date: followUpDate, instructions: followUpInstructions)
      : FollowUpInfo(kind: followUpKind, intervalValue: followUpIntervalValue, intervalUnit: followUpIntervalUnit);
}

/// User-verified information for a document being imported.
/// Null fields are stored as NULL, never as placeholder text.
class NewDocumentMetadata {
  const NewDocumentMetadata({
    required this.type,
    required this.title,
    this.documentDate,
    this.documentDateKind,
    this.reportDate,
    this.doctor,
    this.doctorRole,
    this.doctorSourceLabel,
    this.hospital,
    this.facilityLocation,
    this.patientName,
    this.patientAge,
    this.patientSex,
    this.department,
    this.diagnosis,
    this.notes,
    this.followUpDate,
    this.followUpTime,
    this.followUpInstructions,
    this.followUpKind,
    this.followUpIntervalValue,
    this.followUpIntervalUnit,
    this.testsOrdered,
    this.extractedText,
    this.extractionSource,
    this.extractionEngine,
    this.contentHash,
    this.personId,
    this.hospitalId,
    this.labResults = const [],
    this.referenceSections = const [],
    this.medicines = const [],
    this.imaging,
    this.bill,
    this.discharge,
    this.otherDetails = const [],
    this.identity,
    this.sharedFileConfirmed = false,
    this.unresolvedLabResults = const [],
    this.fieldReviews = const [],
    this.verificationStatus,
    this.replacesReading = false,
  });

  /// Analyzing a saved record: an update also stores [extractedText],
  /// [extractionSource] and [extractionEngine]. An ordinary edit never does.
  final bool replacesReading;

  /// Cloud check state to save (v22); null keeps the saved one (editing)
  /// or leaves it "not checked".
  final DocumentVerificationStatus? verificationStatus;

  /// Lab rows the user left unresolved (saved with approved = false). (v21)
  final List<LabResult> unresolvedLabResults;

  /// Review trail to save with the record, upserted by field key; an
  /// existing row keeps its original value and creation time. (v21)
  final List<FieldReview> fieldReviews;

  final DocumentType type;
  final String title;
  final DateTime? documentDate;

  /// How the user settled whose record this is, checked again by the
  /// repository against the names on the record (see `enforceIdentity`).
  /// Required whenever the document's name does not match [personId]'s
  /// name or there is no clear name; never stored.
  final IdentityResolution? identity;

  /// The user was told this exact file is already saved for another
  /// family member (or unassigned) and chose to save it anyway. Never
  /// covers a copy the same person already has. Never stored.
  final bool sharedFileConfirmed;

  /// What kind of date [documentDate] is (v18): from its printed label, or
  /// chosen by the user. Null = unknown, as for every record saved before
  /// v18; never inferred from the document type.
  final DocumentDateKind? documentDateKind;

  /// Date the report was issued, when written separately.
  final DateTime? reportDate;
  final String? doctor;

  /// Role as stated by the document ("Referring doctor"); null if none.
  final String? doctorRole;

  /// Label written before the doctor's name ("Ref Doctor").
  final String? doctorSourceLabel;
  final String? hospital;

  /// Branch / centre location or address of the facility, as written.
  final String? facilityLocation;
  final String? patientName;

  /// Age as written on this document (its age on the document's date).
  final String? patientAge;

  /// Sex as written; null unless the document states it.
  final String? patientSex;

  final String? department;
  final String? diagnosis;
  final String? notes;
  final DateTime? followUpDate;

  /// Time of the next visit, "HH:mm" (24-hour), when written next to the
  /// follow-up date. Null when no time was written (or no date is set).
  final String? followUpTime;
  final String? followUpInstructions;

  /// How the document states the follow-up (v12). Null for records saved
  /// before v12, and when nothing is written; see [followUp].
  final FollowUpKind? followUpKind;

  /// "Review after 4 weeks" -> 4 weeks (v12). Never a date.
  final int? followUpIntervalValue;
  final FollowUpIntervalUnit? followUpIntervalUnit;
  final String? testsOrdered;
  final String? extractedText;
  final ExtractionSource? extractionSource;
  final ExtractionEngine? extractionEngine;

  /// SHA-256 of the original file, for duplicate detection.
  final String? contentHash;

  /// The family member this record belongs to; null = unassigned.
  final int? personId;

  /// The hospital the user chose in the hospital picker; null = file it
  /// by the printed [hospital] text (same name key). (v15)
  final int? hospitalId;
  final List<LabResult> labResults;

  /// Reference information printed by the lab (not the patient's results). (v17)
  final List<ReferenceSection> referenceSections;
  final List<Medicine> medicines;
  final ImagingReport? imaging;
  final MedicalBill? bill;

  /// Discharge summary details (v19); saved only for discharge summaries.
  final DischargeSummaryDetails? discharge;

  /// "Other details found" as the user kept them, for any document type.
  final List<OtherDetail> otherDetails;
}
