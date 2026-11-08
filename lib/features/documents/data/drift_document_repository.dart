import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/storage/document_file_store.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../people/domain/patient_identity.dart';
import '../../people/domain/person.dart';
import '../../records/data/drift_hospital_repository.dart';
import '../../processing/domain/full_reading_records.dart';
import '../../processing/domain/instruction_reading.dart';
import '../../records/data/record_ownership.dart';
import '../../medicines/domain/medicine_check.dart';
import '../domain/cloud_check_records.dart';
import '../domain/date_suggestion.dart';
import '../domain/document_date_kind.dart';
import '../domain/document_pages.dart';
import '../domain/document_reading_records.dart';
import '../domain/document_repository.dart';
import '../domain/document_similarity.dart';
import '../domain/document_type.dart';
import '../domain/field_review.dart';
import '../domain/follow_up.dart';
import '../domain/hospital_identifiers.dart';
import '../domain/medical_details.dart';
import '../domain/medical_document.dart';
import '../domain/verification_status.dart';

class DriftDocumentRepository
    implements DocumentRepository, DocumentPagesRepository, UnassignedOwnerMatcher, CloudCheckRecords, DocumentReadingRecords, FullReadingRecords, FindingReviewRecords, DateSuggestionRecords {
  DriftDocumentRepository(this._db, this._files);

  final AppDatabase _db;
  final DocumentFileStore _files;

  @override
  Stream<List<MedicalDocument>> watchAll() {
    final query = _db.select(_db.documents)
      ..orderBy([
        // SQLite sorts NULL last in DESC order: undated documents go last.
        (d) => OrderingTerm.desc(d.documentDate),
        (d) => OrderingTerm.desc(d.createdAt),
        (d) => OrderingTerm.desc(d.id),
      ]);
    // Details are written in the same transaction as their document, so a
    // change to `documents` is enough to know when to reload.
    return query.watch().asyncMap((rows) => _withDetails(rows, ownedBy: PersonFilter.all));
  }

  /// `person_id = ?` / `IS NULL` for one person or the unassigned
  /// documents; null for [PersonFilter.all] (no condition).
  static (String, List<Variable>)? _personSql(PersonFilter person, String column) {
    if (person.isAll) return null;
    if (person.isUnassigned) return ('$column IS NULL', const []);
    return ('$column = ?', [Variable.withInt(person.personId!)]);
  }

  /// The same condition as a drift expression on `documents`.
  Expression<bool> _ownedBy(PersonFilter person) => person.isAll
      ? const Constant(true)
      : person.isUnassigned
          ? _db.documents.personId.isNull()
          : _db.documents.personId.equals(person.personId!);

  @override
  Stream<List<MedicalDocument>> watchSummaries({PersonFilter person = PersonFilter.all}) {
    final table = _db.documents;
    // Every column except extracted_text, so new columns are never missed.
    final columns = [
      for (final c in table.$columns)
        if (c.name != table.extractedText.name) '"${c.name}"',
    ].join(', ');
    final owner = _personSql(person, 'person_id');
    // Same order as watchAll (served by documents_timeline_idx; one person
    // by documents_person_id_idx).
    return _db
        .customSelect(
          'SELECT $columns FROM "${table.actualTableName}" '
          '${owner == null ? '' : 'WHERE ${owner.$1} '}'
          'ORDER BY document_date DESC, created_at DESC, id DESC',
          variables: owner?.$2 ?? const [],
          readsFrom: {table},
        )
        .watch()
        .asyncMap((rows) => _withDetails([for (final r in rows) table.map(r.data)], ownedBy: person));
  }

  @override
  Stream<bool> watchHasAny() => _db
      .customSelect(
        'SELECT EXISTS (SELECT 1 FROM "${_db.documents.actualTableName}") AS any_doc',
        readsFrom: {_db.documents},
      )
      .watch()
      .map((rows) => rows.single.read<bool>('any_doc'))
      .distinct();

  /// GLOB matching text with a character outside [ranges] (code points).
  static String _globAnyOutside(List<(int, int)> ranges) =>
      '*[^${[for (final (a, b) in ranges) '${String.fromCharCode(a)}-${String.fromCharCode(b)}'].join()}]*';

  /// SQLite's lower() only changes A-Z; Dart's toLowerCase also changes
  /// other letters. Text that might lowercase differently is checked in
  /// Dart, everything else by SQLite alone. Characters without case: ASCII,
  /// Latin-1 symbols, Indic scripts (Devanagari to Sinhala, including
  /// Tamil), punctuation, arrows, maths, shapes, the replacement character.
  static final _mayLowercaseDifferently = _globAnyOutside(const [
    (0x01, 0x7F), (0xA0, 0xBF), (0x0900, 0x0DFF), (0x2000, 0x206F), //
    (0x2190, 0x23FF), (0x25A0, 0x25FF), (0xFFFD, 0xFFFD),
  ]);

  /// For an ASCII word only the two characters whose Dart lowercase holds
  /// ASCII letters matter: İ (to i + dot) and the Kelvin sign (to k).
  static final _mayLowercaseToAscii = '*[${String.fromCharCode(0x0130)}${String.fromCharCode(0x212A)}]*';

  static final _ascii = RegExp(r'^[\x00-\x7F]*$');

  @override
  Future<Set<int>> idsWithExtractedTextContaining(String term, {PersonFilter person = PersonFilter.all}) async {
    final needle = term.toLowerCase();
    if (needle.isEmpty) return const {};
    final glob = _ascii.hasMatch(needle) ? _mayLowercaseToAscii : _mayLowercaseDifferently;
    // A match in SQLite's lowercase is also one in Dart's (the word is
    // already lowercase). Otherwise text that may lowercase differently
    // is returned as t and checked in Dart.
    // Only the person's documents (person_id = ?3 / IS NULL).
    final owner = person.isAll
        ? null
        : person.isUnassigned
            ? ('person_id IS NULL', const <Variable>[])
            : ('person_id = ?3', [Variable.withInt(person.personId!)]);
    final rows = await _db.customSelect(
      'SELECT id, CASE WHEN instr(lower(extracted_text), ?1) > 0 THEN NULL ELSE extracted_text END AS t '
      'FROM documents WHERE extracted_text IS NOT NULL '
      '${owner == null ? '' : 'AND ${owner.$1} '}'
      'AND (instr(lower(extracted_text), ?1) > 0 OR extracted_text GLOB ?2)',
      variables: [Variable.withString(needle), Variable.withString(glob), ...?owner?.$2],
      readsFrom: {_db.documents},
    ).get();
    return {
      for (final r in rows)
        if (r.readNullable<String>('t') case final text when text == null || text.toLowerCase().contains(needle))
          r.read<int>('id'),
    };
  }

  @override
  Future<MedicalDocument?> findById(int id) async {
    final row = await (_db.select(_db.documents)..where((d) => d.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : (await _withDetails([row])).single;
  }

  @override
  Future<MedicalDocument?> findOwned(int id, PersonFilter owner) async {
    final row = await (_db.select(_db.documents)..where((d) => d.id.equals(id) & _ownedBy(owner)))
        .getSingleOrNull();
    return row == null ? null : (await _withDetails([row])).single;
  }

  @override
  Future<MedicalDocument?> findByContentHash(String contentHash) async {
    final row = await (_db.select(_db.documents)
          ..where((d) => d.contentHash.equals(contentHash))
          ..limit(1))
        .getSingleOrNull();
    return row == null ? null : (await _withDetails([row])).single;
  }

  @override
  Future<List<MedicalDocument>> findAllByContentHash(String contentHash) async {
    final rows = await (_db.select(_db.documents)
          ..where((d) => d.contentHash.equals(contentHash))
          ..orderBy([(d) => OrderingTerm.asc(d.id)]))
        .get();
    return _withDetails(rows);
  }

  @override
  Future<List<MedicalDocument>> findNearDuplicates({
    required int? personId,
    required DocumentType type,
    required DateTime? documentDate,
    required String? text,
  }) async {
    // Compared with the text as it would be stored (identifiers redacted).
    final mine = _redacted(text);
    if (mine == null) return const [];
    final d = _db.documents;
    final date = _dateOnlyOrNull(documentDate);
    // Only this person's documents of this type and date (served by
    // documents_person_id_idx); never every document.
    final rows = await (_db.selectOnly(d)
          ..addColumns([d.id, d.extractedText])
          ..where((personId == null ? d.personId.isNull() : d.personId.equals(personId)) &
              d.documentType.equals(type.name) &
              (date == null ? d.documentDate.isNull() : d.documentDate.equals(date)) &
              d.extractedText.isNotNull()))
        .get();
    final scored = <(int, double)>[
      for (final r in rows)
        if (documentTextSimilarity(mine, r.read(d.extractedText)!) case final s? when s >= nearDuplicateThreshold)
          (r.read(d.id)!, s),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return [
      for (final (id, _) in scored) ?await findById(id),
    ];
  }

  /// The checks every new row goes through ([importDocument]): whose
  /// record ([enforceIdentity]) and the same file saved before.
  Future<void> _checkBeforeInsert(NewDocumentMetadata metadata) async {
    enforceIdentity(
      person: await _person(metadata.personId),
      savedName: metadata.patientName,
      resolution: metadata.identity,
    );
    final hash = metadata.contentHash;
    if (hash == null) return;
    final d = _db.documents;
    final copies = await (_db.selectOnly(d)
          ..addColumns([d.id, d.personId])
          ..where(d.contentHash.equals(hash))
          ..orderBy([OrderingTerm.asc(d.id)]))
        .get();
    if (copies.isEmpty) return;
    final owners = [for (final r in copies) (id: r.read(d.id)!, personId: r.read(d.personId))];
    final mine = metadata.personId;
    for (final c in owners) {
      // Two unassigned copies count as the same person.
      if (c.personId == mine) {
        throw DuplicateDocumentException(existingId: c.id, existingPersonId: c.personId, samePerson: true);
      }
    }
    if (!metadata.sharedFileConfirmed) {
      final first = owners.first;
      throw DuplicateDocumentException(existingId: first.id, existingPersonId: first.personId, samePerson: false);
    }
  }

  @override
  Future<MedicalDocument> importDocument({
    required String sourcePath,
    required NewDocumentMetadata metadata,
  }) =>
      importPages(pages: [NewPage(sourcePath: sourcePath, contentHash: metadata.contentHash)], metadata: metadata);

  @override
  Future<MedicalDocument> importPages({required List<NewPage> pages, required NewDocumentMetadata metadata}) async {
    if (pages.isEmpty) throw ArgumentError('A record needs at least one page');
    final kinds = <DocumentFileKind>[];
    for (final p in pages) {
      final extension = _extensionOf(p.sourcePath);
      final kind = DocumentFileKind.fromExtension(extension);
      if (kind == null) throw UnsupportedDocumentFormatException(extension);
      kinds.add(kind);
    }
    // Whose record and whether it is already saved: checked before
    // anything is copied or written, and again inside the transaction.
    await _checkBeforeInsert(metadata);

    // One timestamp for the folder (medical_records/YYYY/MM) and the row.
    final now = appNow();
    // Files first (each encrypted, verified, renamed), then the rows: the
    // DB never references a missing file. A crash in between leaves
    // unreferenced files that the startup sweep quarantines.
    final refs = <String>[];
    try {
      for (final p in pages) {
        refs.add(await _files.importCopy(p.sourcePath, extension: _extensionOf(p.sourcePath), at: now));
      }
    } catch (e) {
      await _deleteQuietly(refs);
      rethrow;
    }
    final ref = refs.first;
    final kind = kinds.first;
    final int id;
    try {
      id = await _db.transaction(() async {
        // Again, now atomically with the insert: the person may have been
        // renamed, or the same file saved by a concurrent import, since.
        await _checkBeforeInsert(metadata);
        // Filed under the hospital with the same name key; the printed
        // text is stored as entered.
        final hospitalId = await chosenOrMatchedHospitalId(
          _db,
          metadata.hospitalId,
          metadata.hospital,
          location: metadata.facilityLocation,
        );
        final id = await _db.into(_db.documents).insert(
              DocumentsCompanion.insert(
                documentType: metadata.type.name,
                title: metadata.title.trim(),
                documentDate: Value(_dateOnlyOrNull(metadata.documentDate)),
                documentDateKind: Value(_dateKindOrNull(metadata)),
                reportDate: Value(_dateOnlyOrNull(metadata.reportDate)),
                doctor: Value(_blankToNull(metadata.doctor)),
                doctorRole: Value(_blankToNull(metadata.doctorRole)),
                doctorSourceLabel: Value(_blankToNull(metadata.doctorSourceLabel)),
                hospital: Value(_blankToNull(metadata.hospital)),
                filePath: ref,
                fileKind: kind.name,
                patientName: Value(_blankToNull(metadata.patientName)),
                patientAge: Value(_blankToNull(metadata.patientAge)),
                patientSex: Value(_blankToNull(metadata.patientSex)),
                facilityLocation: Value(_blankToNull(metadata.facilityLocation)),
                department: Value(_blankToNull(metadata.department)),
                diagnosis: Value(_blankToNull(metadata.diagnosis)),
                notes: Value(_blankToNull(metadata.notes)),
                followUpDate: Value(_dateOnlyOrNull(metadata.followUpDate)),
                followUpInstructions: Value(_blankToNull(metadata.followUpInstructions)),
                followUpTime: Value(_followUpTimeOrNull(metadata)),
                followUpKind: Value(_followUpOf(metadata).kind?.dbValue),
                followUpIntervalValue: Value(_followUpOf(metadata).intervalValue),
                followUpIntervalUnit: Value(_followUpOf(metadata).intervalUnit?.dbValue),
                testsOrdered: Value(_blankToNull(metadata.testsOrdered)),
                // Labelled hospital identifiers are never stored (v19).
                extractedText: Value(_redacted(metadata.extractedText)),
                extractionSource: Value(metadata.extractionSource?.name),
                extractionEngine: Value(metadata.extractionEngine?.name),
                contentHash: Value(metadata.contentHash),
                personId: Value(metadata.personId),
                hospitalId: Value(hospitalId),
                createdAt: Value(now),
                verificationStatus: Value(metadata.verificationStatus?.dbValue),
              ),
            );
        await _insertDetails(id, metadata);
        for (final (i, r) in refs.indexed) {
          await _db.into(_db.documentPages).insert(DocumentPagesCompanion.insert(
                documentId: id,
                position: i,
                filePath: r,
                fileKind: kinds[i].name,
                contentHash: Value(pages[i].contentHash),
              ));
        }
        return id;
      });
    } catch (e) {
      // Nothing was committed: remove the copied files so no orphan remains.
      await _deleteQuietly(refs);
      AppLogger.error('document_import', e);
      rethrow;
    }
    // Committed: from here on the file belongs to the row and is never
    // deleted, even if reading the row back fails.
    AppLogger.event('document_imported');
    return (await findById(id))!;
  }

  @override
  Future<MedicalDocument> updateDocument(MedicalDocument document, NewDocumentMetadata metadata) async {
    final id = document.id;
    await _db.transaction(() async {
      final stored = await (_db.select(_db.documents)..where((d) => d.id.equals(id))).getSingleOrNull();
      if (stored != null) {
        // Moved to another person: both the saved and the new patient name
        // must belong to them. Same person: only a changed name is checked
        // (records saved earlier were settled when they were saved).
        if (stored.personId != metadata.personId) {
          enforceIdentity(
            person: await _person(metadata.personId),
            savedName: metadata.patientName,
            storedName: stored.patientName,
            resolution: metadata.identity,
          );
        } else if (normalizePersonName(stored.patientName) != normalizePersonName(metadata.patientName)) {
          enforceIdentity(
            person: await _person(metadata.personId),
            savedName: metadata.patientName,
            resolution: metadata.identity,
          );
        }
      }
      final hospital = _blankToNull(metadata.hospital);
      // Same printed hospital: keep its filing (the user may have merged
      // or renamed hospitals). Changed: filed by the new name.
      // A hospital chosen in the picker wins over the printed text.
      final hospitalId = metadata.hospitalId != null
          ? await chosenOrMatchedHospitalId(_db, metadata.hospitalId, hospital, location: metadata.facilityLocation)
          : stored != null && stored.hospital == hospital
          ? stored.hospitalId
          : await hospitalIdForName(_db, hospital, location: metadata.facilityLocation);
      await (_db.update(_db.documents)..where((d) => d.id.equals(id))).write(
            DocumentsCompanion(
              hospitalId: Value(hospitalId),
              documentType: Value(metadata.type.name),
              title: Value(metadata.title.trim()),
              documentDate: Value(_dateOnlyOrNull(metadata.documentDate)),
              documentDateKind: Value(_dateKindOrNull(metadata)),
              reportDate: Value(_dateOnlyOrNull(metadata.reportDate)),
              doctor: Value(_blankToNull(metadata.doctor)),
              doctorRole: Value(_blankToNull(metadata.doctorRole)),
              doctorSourceLabel: Value(_blankToNull(metadata.doctorSourceLabel)),
              hospital: Value(_blankToNull(metadata.hospital)),
              facilityLocation: Value(_blankToNull(metadata.facilityLocation)),
              patientName: Value(_blankToNull(metadata.patientName)),
              patientAge: Value(_blankToNull(metadata.patientAge)),
              patientSex: Value(_blankToNull(metadata.patientSex)),
              department: Value(_blankToNull(metadata.department)),
              diagnosis: Value(_blankToNull(metadata.diagnosis)),
              notes: Value(_blankToNull(metadata.notes)),
              followUpDate: Value(_dateOnlyOrNull(metadata.followUpDate)),
              followUpInstructions: Value(_blankToNull(metadata.followUpInstructions)),
              followUpTime: Value(_followUpTimeOrNull(metadata)),
              followUpKind: Value(_followUpOf(metadata).kind?.dbValue),
              followUpIntervalValue: Value(_followUpOf(metadata).intervalValue),
              followUpIntervalUnit: Value(_followUpOf(metadata).intervalUnit?.dbValue),
              testsOrdered: Value(_blankToNull(metadata.testsOrdered)),
              personId: Value(metadata.personId),
              // Labelled hospital identifiers are never stored (v19).
              extractedText: metadata.replacesReading ? Value(_redacted(metadata.extractedText)) : const Value.absent(),
              extractionSource: metadata.replacesReading ? Value(metadata.extractionSource?.name) : const Value.absent(),
              extractionEngine: metadata.replacesReading ? Value(metadata.extractionEngine?.name) : const Value.absent(),
              verificationStatus: metadata.verificationStatus == null
                  ? const Value.absent()
                  : Value(metadata.verificationStatus!.dbValue),
            ),
          );
      // Details are replaced as a whole: the edited lists are the truth.
      await (_db.delete(_db.labResults)..where((t) => t.documentId.equals(id))).go();
      await (_db.delete(_db.referenceSections)..where((t) => t.documentId.equals(id))).go();
      await (_db.delete(_db.medicines)..where((t) => t.documentId.equals(id))).go();
      await (_db.delete(_db.billItems)..where((t) => t.documentId.equals(id))).go();
      await (_db.delete(_db.imagingReports)..where((t) => t.documentId.equals(id))).go();
      await (_db.delete(_db.medicalBills)..where((t) => t.documentId.equals(id))).go();
      await (_db.delete(_db.dischargeDetails)..where((t) => t.documentId.equals(id))).go();
      await (_db.delete(_db.dischargeItems)..where((t) => t.documentId.equals(id))).go();
      await _insertDetails(id, metadata);
      // Moved to another person: it leaves a visit of the old one.
      await RecordOwnership.dropForeignVisitLinks(_db);
    });
    AppLogger.event('document_updated');
    return (await findById(id))!;
  }

  /// Upserts [reviews] of record [documentId] by field key. A key saved
  /// before keeps its original value and creation time (the first reading
  /// is never overwritten); everything else is updated. Keys not given are
  /// kept: the review trail is never deleted while the record exists.
  @override
  Future<void> saveFieldReviews(int documentId, List<FieldReview> reviews) async {
    if (reviews.isEmpty) return;
    final now = appNow();
    for (final r in reviews) {
      final row = FieldReviewsCompanion.insert(
        documentId: documentId,
        fieldKey: r.fieldKey,
        status: r.status.dbValue,
        originalValue: Value(r.originalValue),
        suggestedValue: Value(r.suggestedValue),
        suggestionSource: Value(r.suggestionSource?.dbValue),
        finalValue: Value(r.finalValue),
        evidenceText: Value(r.evidenceText),
        page: Value(r.page),
        reason: Value(r.reason),
        method: Value(r.method),
        userAction: Value(r.userAction?.dbValue),
        decidedAt: Value(r.decidedAt),
        createdAt: r.createdAt ?? now,
        region: Value(r.region),
      );
      await _db.into(_db.fieldReviews).insert(
            row,
            onConflict: DoUpdate(
              (_) => FieldReviewsCompanion(
                status: row.status,
                suggestedValue: row.suggestedValue,
                suggestionSource: row.suggestionSource,
                finalValue: row.finalValue,
                evidenceText: row.evidenceText,
                page: row.page,
                reason: row.reason,
                method: row.method,
                userAction: row.userAction,
                decidedAt: row.decidedAt,
                region: row.region,
              ),
              target: [_db.fieldReviews.documentId, _db.fieldReviews.fieldKey],
            ),
          );
    }
  }

  /// Records the cloud check state of record [documentId] (v22); [at]
  /// is when a check finished (appNow), kept for cloudChecked and failed.
  @override
  Future<void> setVerificationStatus(int documentId, DocumentVerificationStatus status, {DateTime? at}) =>
      (_db.update(_db.documents)..where((d) => d.id.equals(documentId))).write(
        DocumentsCompanion(verificationStatus: Value(status.dbValue), verifiedAt: Value(at)),
      );

  /// The review trail of record [documentId], oldest first.
  Future<List<FieldReview>> fieldReviewsOf(int documentId) async => [
        for (final r in await (_db.select(_db.fieldReviews)
              ..where((t) => t.documentId.equals(documentId))
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt), (t) => OrderingTerm.asc(t.id)]))
            .get())
          _reviewOf(r),
      ];

  static FieldReview _reviewOf(FieldReviewRow r) => FieldReview(
        id: r.id,
        fieldKey: r.fieldKey,
        status: FieldReviewStatus.fromDb(r.status) ?? FieldReviewStatus.needsReview,
        originalValue: r.originalValue,
        suggestedValue: r.suggestedValue,
        suggestionSource: SuggestionSource.fromDb(r.suggestionSource),
        finalValue: r.finalValue,
        evidenceText: r.evidenceText,
        page: r.page,
        reason: r.reason,
        method: r.method,
        userAction: FieldReviewAction.fromDb(r.userAction),
        decidedAt: r.decidedAt,
        createdAt: r.createdAt,
        region: r.region,
      );

  Future<void> _insertDetails(int id, NewDocumentMetadata m) async {
    // Approved rows first, then the rows left unresolved (approved = false).
    for (final (i, (t, approved)) in [
      for (final t in m.labResults) (t, true),
      for (final t in m.unresolvedLabResults) (t, false),
    ].indexed) {
      final name = _blankToNull(t.testName);
      if (name == null) continue;
      await _db.into(_db.labResults).insert(LabResultsCompanion.insert(
            documentId: id,
            position: i,
            testName: name,
            value: Value(_blankToNull(t.value)),
            unit: Value(_blankToNull(t.unit)),
            referenceRange: Value(_blankToNull(t.referenceRange)),
            flag: Value(_blankToNull(t.flag)),
            method: Value(_blankToNull(t.method)),
            page: Value(t.page),
            approved: Value(approved),
          ));
    }
    await saveFieldReviews(id, m.fieldReviews);
    for (final (i, r) in m.referenceSections.indexed) {
      final body = _blankToNull(r.body);
      if (body == null) continue;
      await _db.into(_db.referenceSections).insert(ReferenceSectionsCompanion.insert(
            documentId: id,
            position: i,
            body: body,
            title: Value(_blankToNull(r.title)),
            page: Value(r.page),
            firstLine: Value(r.firstLine),
          ));
    }
    for (final (i, med) in m.medicines.indexed) {
      final name = _blankToNull(med.name);
      if (name == null) continue;
      await _db.into(_db.medicines).insert(MedicinesCompanion.insert(
            documentId: id,
            position: i,
            name: name,
            dosage: Value(_blankToNull(med.dosage)),
            frequency: Value(_blankToNull(med.frequency)),
            duration: Value(_blankToNull(med.duration)),
            instructions: Value(_blankToNull(med.instructions)),
            page: Value(med.page),
            route: Value(_blankToNull(med.route)),
          ));
    }
    final imaging = m.imaging;
    if (imaging != null && !imaging.isEmpty) {
      await _db.into(_db.imagingReports).insert(ImagingReportsCompanion.insert(
            documentId: Value(id),
            scanType: Value(_blankToNull(imaging.scanType)),
            bodyPart: Value(_blankToNull(imaging.bodyPart)),
            findings: Value(_blankToNull(imaging.findings)),
            impression: Value(_blankToNull(imaging.impression)),
          ));
    }
    final bill = m.bill;
    if (bill != null && !bill.isEmpty) {
      await _db.into(_db.medicalBills).insert(MedicalBillsCompanion.insert(
            documentId: Value(id),
            billNumber: Value(_blankToNull(bill.billNumber)),
            totalAmount: Value(_blankToNull(bill.totalAmount)),
          ));
      for (final (i, item) in bill.items.indexed) {
        final description = _blankToNull(item.description);
        if (description == null) continue;
        await _db.into(_db.billItems).insert(BillItemsCompanion.insert(
              documentId: id,
              position: i,
              description: description,
              amount: Value(_blankToNull(item.amount)),
            ));
      }
    }
    final discharge = m.discharge;
    if (discharge != null && !discharge.isEmpty) {
      await _db.into(_db.dischargeDetails).insert(DischargeDetailsCompanion.insert(
            documentId: Value(id),
            admissionDate: Value(_dateOnlyOrNull(discharge.admissionDate)),
            dischargeDate: Value(_dateOnlyOrNull(discharge.dischargeDate)),
            ward: Value(_blankToNull(discharge.ward)),
            briefHistory: Value(_blankToNull(discharge.briefHistory)),
            presentingComplaints: Value(_blankToNull(discharge.presentingComplaints)),
            pastHistory: Value(_blankToNull(discharge.pastHistory)),
            hospitalCourse: Value(_blankToNull(discharge.hospitalCourse)),
            examination: Value(_blankToNull(discharge.examination)),
            vitals: Value(_blankToNull(discharge.vitals)),
            dischargeCondition: Value(_blankToNull(discharge.dischargeCondition)),
          ));
      for (final kind in DischargeItemKind.values) {
        var position = 0;
        for (final item in discharge.of(kind)) {
          final text = _blankToNull(item.text);
          if (text == null) continue;
          await _db.into(_db.dischargeItems).insert(DischargeItemsCompanion.insert(
                documentId: id,
                kind: kind.dbValue,
                position: position++,
                itemText: text,
                detail: Value(_blankToNull(item.detail)),
                itemDate: Value(_dateOnlyOrNull(item.date)),
                qualifier: Value(kind == DischargeItemKind.diagnosis ? item.stage?.dbValue : null),
                page: Value(item.page),
              ));
        }
      }
    }
    // "Other details found", for any type. A hospital identifier is never
    // stored, whatever label the user wrote.
    var position = 0;
    for (final o in m.otherDetails) {
      final label = _blankToNull(o.label);
      final value = _blankToNull(stripHospitalIdentifiers(o.value));
      if (label == null || value == null || isHospitalIdentifierLabel(label)) continue;
      await _db.into(_db.dischargeItems).insert(DischargeItemsCompanion.insert(
            documentId: id,
            kind: OtherDetail.dbKind,
            position: position++,
            itemText: label,
            detail: Value(value),
            qualifier: Value(_blankToNull(o.section ?? '')),
            page: Value(o.page),
          ));
    }
  }

  @override
  Future<void> assignPerson(int documentId, int? personId, {IdentityResolution? identity}) async {
    await _assign(documentId, personId, identity: identity);
    AppLogger.event('document_person_assigned');
  }

  /// The one write path for a record's person: identity check, update,
  /// visit links. With [onlyIfUnassigned], a record that has a person (or
  /// no longer exists) is left alone and false is returned.
  Future<bool> _assign(int documentId, int? personId, {IdentityResolution? identity, bool onlyIfUnassigned = false}) =>
      _db.transaction(() async {
        final stored = await (_db.select(_db.documents)..where((d) => d.id.equals(documentId))).getSingleOrNull();
        if (onlyIfUnassigned && (stored == null || stored.personId != null)) return false;
        if (stored != null && stored.personId != personId) {
          enforceIdentity(person: await _person(personId), savedName: stored.patientName, resolution: identity);
        }
        await (_db.update(_db.documents)..where((d) => d.id.equals(documentId)))
            .write(DocumentsCompanion(personId: Value(personId)));
        // A record never stays in another person's visit.
        await RecordOwnership.dropForeignVisitLinks(_db);
        return true;
      });

  @override
  Future<List<OwnerSuggestion>> suggestOwnersForUnassigned() async {
    final people = [
      for (final r in await _db.select(_db.people).get())
        Person(id: r.id, name: r.name, relation: r.relation, createdAt: r.createdAt),
    ];
    if (people.isEmpty) return const [];
    final rows = await (_db.selectOnly(_db.documents)
          ..addColumns([_db.documents.id, _db.documents.patientName, _db.documents.title, _db.documents.documentDate])
          ..where(_db.documents.personId.isNull() & _db.documents.patientName.isNotNull())
          ..orderBy([OrderingTerm.asc(_db.documents.id)]))
        .get();
    return [
      for (final r in rows)
        if ((r.read(_db.documents.patientName), r.read(_db.documents.id)!) case (final String name, final int id))
          // The stored name was confirmed on the review screen; whether it was
          // read with doubt is not stored, so only a clear, exact match of one
          // member counts (same rule as a new import).
          if (autoOwner(name, people) case final owner?)
            OwnerSuggestion(
              documentId: id,
              person: owner,
              documentName: name,
              title: r.read(_db.documents.title),
              date: r.read(_db.documents.documentDate),
            ),
    ];
  }

  @override
  Future<bool> confirmSuggestion(OwnerSuggestion suggestion) async {
    final identity = IdentityResolution(
      IdentityDecision.verifiedMatch,
      personId: suggestion.person.id,
      documentName: suggestion.documentName,
    );
    final done = await _assign(suggestion.documentId, suggestion.person.id, identity: identity, onlyIfUnassigned: true);
    if (done) AppLogger.event('document_owner_suggestion_confirmed');
    return done;
  }

  /// The family member [id] as stored now (the name the check compares).
  Future<Person?> _person(int? id) async {
    if (id == null) return null;
    final row = await (_db.select(_db.people)..where((p) => p.id.equals(id))).getSingleOrNull();
    return row == null ? null : Person(id: row.id, name: row.name, relation: row.relation, createdAt: row.createdAt);
  }

  Future<void> _deleteQuietly(List<String> refs) async {
    for (final r in refs) {
      try {
        await _files.delete(r);
      } catch (e) {
        AppLogger.error('document_import_rollback', e);
      }
    }
  }

  // ------------------------------------------------------------ cloud check (v22)

  @override
  Future<void> setLabRowsApproved(int documentId, Map<String, bool> byRowKey) async {
    if (byRowKey.isEmpty) return;
    final rows = await (_db.select(_db.labResults)
          ..where((t) => t.documentId.equals(documentId))
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .get();
    final keys = FieldKeys.labRowKeys(rows.map((r) => r.testName));
    await _db.transaction(() async {
      for (final (i, row) in rows.indexed) {
        final approved = byRowKey[keys[i]];
        if (approved == null || approved == row.approved) continue;
        await (_db.update(_db.labResults)..where((t) => t.id.equals(row.id))).write(LabResultsCompanion(approved: Value(approved)));
      }
    });
  }

  @override
  Future<void> useCloudReading(int documentId, FieldReview review) async {
    final value = review.suggestedValue;
    if (value == null) return;
    final key = review.fieldKey;
    await _db.transaction(() async {
      if (FieldKeys.isPageFinding(key)) {
        // Text the phone missed: added to the record's notes as read.
        final doc = await (_db.select(_db.documents)..where((d) => d.id.equals(documentId))).getSingleOrNull();
        if (doc == null) return;
        final notes = [if ((doc.notes ?? '').trim().isNotEmpty) doc.notes!.trim(), value.trim()].join('\n');
        await (_db.update(_db.documents)..where((d) => d.id.equals(documentId)))
            .write(DocumentsCompanion(notes: Value(_redacted(notes))));
      } else if (key.startsWith('doc.')) {
        final c = _docValue(key.substring(4), value);
        if (c == null) return;
        await (_db.update(_db.documents)..where((d) => d.id.equals(documentId))).write(c);
      } else if (FieldKeys.isLab(key)) {
        final dot = key.lastIndexOf('.');
        final rowKey = key.substring(0, dot), part = key.substring(dot + 1);
        final rows = await (_db.select(_db.labResults)
              ..where((t) => t.documentId.equals(documentId))
              ..orderBy([(t) => OrderingTerm.asc(t.position)]))
            .get();
        final i = FieldKeys.labRowKeys(rows.map((r) => r.testName)).indexOf(rowKey);
        if (i < 0) return;
        await (_db.update(_db.labResults)..where((t) => t.id.equals(rows[i].id))).write(LabResultsCompanion(
              value: part == 'value' ? Value(value) : const Value.absent(),
              unit: part == 'unit' ? Value(value) : const Value.absent(),
              referenceRange: part == 'range' ? Value(value) : const Value.absent(),
              approved: const Value(true),
            ));
      } else if (FieldKeys.isMed(key)) {
        final dot = key.lastIndexOf('.');
        final rowKey = key.substring(0, dot), part = key.substring(dot + 1);
        final rows = await (_db.select(_db.medicines)
              ..where((t) => t.documentId.equals(documentId))
              ..orderBy([(t) => OrderingTerm.asc(t.position)]))
            .get();
        final i = FieldKeys.medRowKeys(rows.map((r) => r.name)).indexOf(rowKey);
        if (i < 0) return;
        Value<String?> v(String p) => part == p ? Value(value) : const Value.absent();
        await (_db.update(_db.medicines)..where((t) => t.id.equals(rows[i].id))).write(MedicinesCompanion(
              name: part == 'name' ? Value(value) : const Value.absent(),
              dosage: v('dosage'),
              frequency: v('frequency'),
              duration: v('duration'),
              route: v('route'),
              instructions: v('instructions'),
            ));
      }
      await saveFieldReviews(documentId, [
        review.copyWith(
          status: FieldReviewStatus.userCorrected,
          finalValue: value,
          userAction: FieldReviewAction.acceptedSuggestion,
          decidedAt: appNow(),
        ),
      ]);
    });
    AppLogger.event('cloud_reading_used');
  }

  @override
  Future<void> keepSavedValue(int documentId, FieldReview review) async {
    await _db.transaction(() async {
      if (FieldKeys.isLab(review.fieldKey)) {
        await setLabRowsApproved(documentId, {review.fieldKey.substring(0, review.fieldKey.lastIndexOf('.')): true});
      }
      await saveFieldReviews(documentId, [
        review.copyWith(
          status: FieldReviewStatus.userVerified,
          finalValue: review.originalValue,
          userAction: FieldReviewAction.rejectedSuggestion,
          decidedAt: appNow(),
        ),
      ]);
    });
  }

  /// A document column set to a cloud reading; null when [field] is not a
  /// plain value of the record (or a date that cannot be read).
  static DocumentsCompanion? _docValue(String field, String value) {
    final v = Value<String?>(value.trim());
    DateTime? date() {
      final m = RegExp(r'^(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{2,4})$').firstMatch(value.trim()) ??
          RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(value.trim());
      if (m == null) return null;
      final iso = m[1]!.length == 4;
      var y = int.parse(iso ? m[1]! : m[3]!);
      if (y < 100) y += 2000;
      final mo = int.parse(m[2]!), d = int.parse(iso ? m[3]! : m[1]!);
      if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
      final dt = DateTime(y, mo, d);
      return dt.month == mo ? dt : null;
    }

    return switch (field) {
      'doctor' => DocumentsCompanion(doctor: v),
      'hospital' => DocumentsCompanion(hospital: v),
      'patientName' => DocumentsCompanion(patientName: v),
      'patientAge' => DocumentsCompanion(patientAge: v),
      'patientSex' => DocumentsCompanion(patientSex: v),
      'facilityLocation' => DocumentsCompanion(facilityLocation: v),
      'department' => DocumentsCompanion(department: v),
      'diagnosis' => DocumentsCompanion(diagnosis: v),
      'notes' => DocumentsCompanion(notes: v),
      'followUpInstructions' => DocumentsCompanion(followUpInstructions: v),
      'testsOrdered' => DocumentsCompanion(testsOrdered: v),
      'date' => date() == null ? null : DocumentsCompanion(documentDate: Value(date())),
      'reportDate' => date() == null ? null : DocumentsCompanion(reportDate: Value(date())),
      'followUpDate' => date() == null ? null : DocumentsCompanion(followUpDate: Value(date())),
      _ => null,
    };
  }

  @override
  Future<Uint8List> readPage(DocumentPage page) => _files.read(page.fileRef);

  @override
  Future<List<MedicalDocument>> awaitingReading() async {
    final rows = await (_db.select(_db.documents)
          ..where((d) =>
              d.verificationStatus.equals(DocumentVerificationStatus.pending.dbValue) & d.extractionEngine.isNull())
          ..orderBy([(d) => OrderingTerm.asc(d.createdAt), (d) => OrderingTerm.asc(d.id)]))
        .get();
    return rows.isEmpty ? const [] : _withDetails(rows);
  }

  @override
  Future<void> saveTypeAndDate(
    int documentId, {
    DocumentType? type,
    DateTime? date,
    DocumentDateKind? dateKind,
    String? patientName,
  }) =>
      _db.transaction(() async {
        final row = await (_db.select(_db.documents)..where((d) => d.id.equals(documentId))).getSingleOrNull();
        // Read before (or removed): nothing to do, never a second write.
        if (row == null || row.extractionEngine != null) return;
        final setType = type != null && type != DocumentType.other && row.documentType == DocumentType.other.name;
        final setDate = date != null && row.documentDate == null;
        final name = patientName?.trim();
        final setName = name != null && name.isNotEmpty && (row.patientName?.trim().isEmpty ?? true);
        // personId is never written here: whose record it is changes only
        // through assignPerson, after the user confirms.
        await (_db.update(_db.documents)..where((d) => d.id.equals(documentId))).write(
          DocumentsCompanion(
            documentType: setType ? Value(type.name) : const Value.absent(),
            title: setType ? Value(type.label) : const Value.absent(),
            documentDate: setDate ? Value(_dateOnlyOrNull(date)) : const Value.absent(),
            documentDateKind: setDate ? Value(dateKind?.dbValue) : const Value.absent(),
            patientName: setName ? Value(name) : const Value.absent(),
            extractionEngine: Value(ExtractionEngine.cloudAi.name),
            verificationStatus: Value(DocumentVerificationStatus.cloudChecked.dbValue),
            verifiedAt: Value(appNow()),
          ),
        );
      });

  // ---- Background full reading (v24): DocumentFindings, DocumentReadingRuns.
  // Writes only those two tables; never medicines, reminders, appointments
  // or a record's follow-up columns.

  @override
  Future<List<MedicalDocument>> awaitingFullReading({required int maxAttempts}) async {
    final d = _db.documents;
    final r = _db.documentReadingRuns;
    final rows = await (_db.select(d).join([leftOuterJoin(r, r.documentId.equalsExp(d.id))])
          ..where(d.verificationStatus.equals(DocumentVerificationStatus.cloudChecked.dbValue) &
              d.extractionEngine.equals(ExtractionEngine.cloudAi.name) &
              d.extractionSource.equals(ExtractionSource.manual.name) &
              (r.documentId.isNull() |
                  (r.state.equals(ReadingRunState.done.dbValue).not() & r.attempts.isSmallerThanValue(maxAttempts))))
          ..orderBy([OrderingTerm.asc(d.createdAt), OrderingTerm.asc(d.id)]))
        .map((row) => row.readTable(d))
        .get();
    return rows.isEmpty ? const [] : _withDetails(rows);
  }

  @override
  Future<void> markReadingProcessing(int documentId) => _db.transaction(() async {
        if (await _documentRow(documentId) == null) return;
        final run = await (_db.select(_db.documentReadingRuns)..where((r) => r.documentId.equals(documentId))).getSingleOrNull();
        await _db.into(_db.documentReadingRuns).insertOnConflictUpdate(DocumentReadingRunsCompanion.insert(
              documentId: Value(documentId),
              state: ReadingRunState.processing.dbValue,
              pages: Value(run?.pages ?? 0),
              attempts: Value(run?.attempts ?? 0),
              errorCode: Value(run?.errorCode),
              updatedAt: appNow(),
            ));
      });

  @override
  Future<void> saveFindings(int documentId, List<DocumentFinding> findings, {required int pages, String? model}) =>
      _db.transaction(() async {
        if (await _documentRow(documentId) == null) return;
        final now = appNow();
        // The family's decisions survive a re-read: confirmed and dismissed
        // findings stay; only pending ones are replaced.
        final reviewed = await (_db.select(_db.documentFindings)
              ..where((f) => f.documentId.equals(documentId) & f.reviewStatus.isNotValue(FindingReviewStatus.pending.dbValue)))
            .get();
        final reviewedKeys = {for (final r in reviewed) _findingKey(r.kind, r.name ?? r.body, r.evidenceText)};
        // A date suggestion (kind document_date) is not the full reading's:
        // never replaced here.
        await (_db.delete(_db.documentFindings)
              ..where((f) =>
                  f.documentId.equals(documentId) &
                  f.reviewStatus.equals(FindingReviewStatus.pending.dbValue) &
                  f.kind.isNotValue(documentDateFindingKind)))
            .go();
        var position = reviewed.isEmpty ? 0 : reviewed.map((r) => r.position).reduce((a, b) => a > b ? a : b) + 1;
        for (final f in findings) {
          if (reviewedKeys.contains(_findingKey(f.kind.dbValue, f.name ?? f.text, f.evidenceText))) continue;
          await _db.into(_db.documentFindings).insert(DocumentFindingsCompanion.insert(
                documentId: documentId,
                kind: f.kind.dbValue,
                state: f.state.dbValue,
                position: position++,
                name: Value(f.name),
                strength: Value(f.strength),
                frequency: Value(f.frequency),
                duration: Value(f.duration),
                route: Value(f.route),
                startDate: Value(f.startDate),
                endDate: Value(f.endDate),
                context: Value(f.context?.dbValue),
                followUpRequired: Value(f.followUpRequired?.dbValue),
                department: Value(f.department),
                doctor: Value(f.doctor),
                timing: Value(f.timing),
                body: Value(f.text),
                page: Value(f.page),
                evidenceText: Value(f.evidenceText),
                needsReview: Value(f.needsReview),
                reviewReason: Value(f.reviewReason?.dbValue),
                model: Value(model),
                readAt: now,
                dose: Value(f.dose),
                followUpDate: Value(f.followUpDate),
                followUpDateKind: Value(f.followUpDateKind?.dbValue),
                hospital: Value(f.hospital),
                handwritten: Value(f.handwritten),
              ));
        }
        final run = await (_db.select(_db.documentReadingRuns)..where((r) => r.documentId.equals(documentId))).getSingleOrNull();
        await _db.into(_db.documentReadingRuns).insertOnConflictUpdate(DocumentReadingRunsCompanion.insert(
              documentId: Value(documentId),
              state: ReadingRunState.done.dbValue,
              pages: Value(pages),
              attempts: Value(run?.attempts ?? 0),
              errorCode: const Value(null),
              updatedAt: now,
            ));
      });

  @override
  Future<void> markReadingFailed(int documentId, String errorCode) => _db.transaction(() async {
        if (await _documentRow(documentId) == null) return;
        final run = await (_db.select(_db.documentReadingRuns)..where((r) => r.documentId.equals(documentId))).getSingleOrNull();
        await _db.into(_db.documentReadingRuns).insertOnConflictUpdate(DocumentReadingRunsCompanion.insert(
              documentId: Value(documentId),
              state: ReadingRunState.failed.dbValue,
              pages: Value(run?.pages ?? 0),
              attempts: Value((run?.attempts ?? 0) + 1),
              errorCode: Value(errorCode),
              updatedAt: appNow(),
            ));
      });

  @override
  Future<ReadingRunState?> readingStateOf(int documentId) async {
    final run = await (_db.select(_db.documentReadingRuns)..where((r) => r.documentId.equals(documentId))).getSingleOrNull();
    return ReadingRunState.fromDb(run?.state);
  }

  @override
  Future<List<DocumentFinding>> findingsOf(int documentId) async {
    final rows = await (_db.select(_db.documentFindings)
          ..where((f) => f.documentId.equals(documentId))
          ..orderBy([(f) => OrderingTerm.asc(f.position)]))
        .get();
    return [
      for (final r in rows) ?_finding(r),
    ];
  }

  static String _findingKey(String kind, String? nameOrText, String? evidence) {
    String n(String? s) => (s ?? '').toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    return '$kind|${n(nameOrText)}|${n(evidence)}';
  }

  static DocumentFinding? _finding(DocumentFindingRow r) {
    final kind = FindingKind.fromDb(r.kind);
    if (kind == null) return null;
    return DocumentFinding(
            id: r.id,
            documentId: r.documentId,
            reviewStatus: FindingReviewStatus.fromDb(r.reviewStatus),
            dose: r.dose,
            followUpDate: r.followUpDate,
            followUpDateKind: FollowUpDateKind.fromDb(r.followUpDateKind),
            hospital: r.hospital,
            handwritten: r.handwritten,
            kind: kind,
            state: FindingState.fromDb(r.state),
            name: r.name,
            strength: r.strength,
            frequency: r.frequency,
            duration: r.duration,
            route: r.route,
            startDate: r.startDate,
            endDate: r.endDate,
            context: r.context == null ? null : MedicineContext.fromDb(r.context),
            followUpRequired: r.followUpRequired == null ? null : FindingState.fromDb(r.followUpRequired),
            department: r.department,
            doctor: r.doctor,
            timing: r.timing,
            text: r.body,
            page: r.page,
            evidenceText: r.evidenceText,
            needsReview: r.needsReview,
            reviewReason: ReviewReason.fromDb(r.reviewReason),
          );
  }

  @override
  Stream<List<FindingForReview>> watchPendingReview() {
    final f = _db.documentFindings;
    final q = _db.select(f)
      ..where((r) =>
          r.reviewStatus.equals(FindingReviewStatus.pending.dbValue) &
          (r.kind.equals(FindingKind.medicine.dbValue) |
              (r.kind.equals(FindingKind.followUp.dbValue) & r.state.isNotValue(FindingState.notMentioned.dbValue))))
      ..orderBy([(r) => OrderingTerm.asc(r.documentId), (r) => OrderingTerm.asc(r.position)]);
    return q.watch().asyncMap((rows) async {
      final docs = <int, MedicalDocument?>{};
      final out = <FindingForReview>[];
      for (final r in rows) {
        final finding = _finding(r);
        if (finding == null) continue;
        final doc = docs.containsKey(r.documentId) ? docs[r.documentId] : (docs[r.documentId] = await findById(r.documentId));
        if (doc != null) out.add(FindingForReview(finding, doc));
      }
      return out;
    });
  }

  @override
  Future<FindingForReview?> findingForReview(int findingId) async {
    final r = await (_db.select(_db.documentFindings)..where((f) => f.id.equals(findingId))).getSingleOrNull();
    final finding = r == null ? null : _finding(r);
    if (finding == null) return null;
    final doc = await findById(r!.documentId);
    return doc == null ? null : FindingForReview(finding, doc);
  }

  @override
  Future<void> setFindingReviewStatus(int findingId, FindingReviewStatus status) => _db.transaction(() async {
        final r = await (_db.select(_db.documentFindings)..where((f) => f.id.equals(findingId))).getSingleOrNull();
        if (r == null) return;
        if (status == FindingReviewStatus.confirmed) {
          final doc = await _documentRow(r.documentId);
          // Whose record it is must be confirmed before anything is acted on.
          if (doc == null || doc.personId == null) throw StateError('record not assigned');
        }
        await (_db.update(_db.documentFindings)..where((f) => f.id.equals(findingId))).write(DocumentFindingsCompanion(
              reviewStatus: Value(status.dbValue),
              reviewedAt: Value(status == FindingReviewStatus.pending ? null : appNow()),
            ));
        AppLogger.event('finding_reviewed status=${status.dbValue}');
      });

  @override
  Future<void> confirmMedicineFinding(int findingId, MedicineCheck check, {required bool confirmedCurrent}) =>
      _db.transaction(() async {
        final r = await (_db.select(_db.documentFindings)..where((f) => f.id.equals(findingId))).getSingleOrNull();
        if (r == null) throw StateError('finding not found');
        final doc = await _documentRow(r.documentId);
        final problems = medicineCheckProblems(
          check,
          assigned: doc?.personId != null,
          pastMedicine: r.context == MedicineContext.historical.dbValue || r.context == MedicineContext.discontinued.dbValue,
          oldPrescription: isOldPrescription(doc?.documentDate, appNow()),
          confirmedCurrent: confirmedCurrent,
        );
        if (problems.isNotEmpty) throw MedicineCheckException(problems);
        await (_db.update(_db.documentFindings)..where((f) => f.id.equals(findingId))).write(DocumentFindingsCompanion(
              reviewStatus: Value(FindingReviewStatus.confirmed.dbValue),
              reviewedAt: Value(appNow()),
            ));
        AppLogger.event('finding_reviewed status=confirmed kind=medicine');
      });

  // ---- Date suggestions (kind document_date in DocumentFindings, no
  // schema change). Never change a record's date without the user's answer.

  @override
  Future<List<MedicalDocument>> awaitingDateSuggestion() async {
    final d = _db.documents;
    final f = _db.documentFindings;
    final asked = _db.selectOnly(f)
      ..addColumns([f.documentId])
      ..where(f.kind.equals(documentDateFindingKind));
    final rows = await (_db.select(d)
          ..where((r) =>
              r.verificationStatus.equals(DocumentVerificationStatus.cloudChecked.dbValue) &
              r.extractionEngine.equals(ExtractionEngine.cloudAi.name) &
              r.extractionSource.equals(ExtractionSource.manual.name) &
              r.documentDate.isNull() &
              r.id.isNotInQuery(asked))
          ..orderBy([(r) => OrderingTerm.asc(r.createdAt), (r) => OrderingTerm.asc(r.id)]))
        .get();
    return rows.isEmpty ? const [] : _withDetails(rows);
  }

  @override
  Future<void> saveDateSuggestion(int documentId, {DateTime? date, String? evidence, int? page, bool handwritten = false}) =>
      _db.transaction(() async {
        final doc = await _documentRow(documentId);
        if (doc == null || doc.documentDate != null) return;
        final existing = await (_db.select(_db.documentFindings)
              ..where((f) => f.documentId.equals(documentId) & f.kind.equals(documentDateFindingKind)))
            .get();
        // The user's answer stays; an unanswered one is replaced.
        if (existing.any((r) => r.reviewStatus != FindingReviewStatus.pending.dbValue && r.state != FindingState.notMentioned.dbValue)) {
          return;
        }
        await (_db.delete(_db.documentFindings)
              ..where((f) => f.documentId.equals(documentId) & f.kind.equals(documentDateFindingKind)))
            .go();
        final day = _dateOnlyOrNull(date);
        await _db.into(_db.documentFindings).insert(DocumentFindingsCompanion.insert(
              documentId: documentId,
              kind: documentDateFindingKind,
              // A reading to confirm, or a marker: nothing to suggest.
              state: day == null ? FindingState.notMentioned.dbValue : FindingState.unclear.dbValue,
              position: 0,
              followUpDate: Value(day),
              evidenceText: Value(day == null ? null : evidence),
              page: Value(day == null ? null : page),
              handwritten: Value(day != null && handwritten),
              needsReview: Value(day != null),
              reviewStatus: Value(day == null ? FindingReviewStatus.dismissed.dbValue : FindingReviewStatus.pending.dbValue),
              readAt: appNow(),
            ));
        AppLogger.event('document_date_suggestion saved=${day != null}');
      });

  @override
  Stream<Map<int, DateSuggestion>> watchDateSuggestions() {
    final q = _db.select(_db.documentFindings)
      ..where((f) =>
          f.kind.equals(documentDateFindingKind) &
          f.reviewStatus.equals(FindingReviewStatus.pending.dbValue) &
          f.followUpDate.isNotNull());
    return q.watch().map((rows) => {
          for (final r in rows)
            r.documentId: DateSuggestion(
              id: r.id,
              documentId: r.documentId,
              date: r.followUpDate!,
              evidence: r.evidenceText,
              page: r.page,
              handwritten: r.handwritten,
            ),
        });
  }

  @override
  Future<void> confirmDateSuggestion(int suggestionId, DateTime date) => _db.transaction(() async {
        final r = await (_db.select(_db.documentFindings)
              ..where((f) => f.id.equals(suggestionId) & f.kind.equals(documentDateFindingKind)))
            .getSingleOrNull();
        if (r == null) return;
        await (_db.update(_db.documents)..where((d) => d.id.equals(r.documentId))).write(DocumentsCompanion(
              documentDate: Value(_dateOnlyOrNull(date)),
              documentDateKind: const Value(null),
            ));
        await (_db.update(_db.documentFindings)..where((f) => f.id.equals(suggestionId))).write(DocumentFindingsCompanion(
              reviewStatus: Value(FindingReviewStatus.confirmed.dbValue),
              reviewedAt: Value(appNow()),
            ));
        AppLogger.event('document_date_confirmed');
      });

  @override
  Future<void> dismissDateSuggestion(int suggestionId) async {
    await (_db.update(_db.documentFindings)
          ..where((f) => f.id.equals(suggestionId) & f.kind.equals(documentDateFindingKind)))
        .write(DocumentFindingsCompanion(
      reviewStatus: Value(FindingReviewStatus.dismissed.dbValue),
      reviewedAt: Value(appNow()),
    ));
    AppLogger.event('document_date_dismissed');
  }

  Future<DocumentRow?> _documentRow(int id) => (_db.select(_db.documents)..where((d) => d.id.equals(id))).getSingleOrNull();

  @override
  Future<Uint8List?> firstPageImage(int documentId) async {
    final row = await (_db.select(_db.documents)..where((d) => d.id.equals(documentId))).getSingleOrNull();
    if (row == null || row.fileKind != DocumentFileKind.image.name) return null;
    return _files.read(row.filePath);
  }

  @override
  Future<void> setPageRotation(int pageId, int quarterTurns) async {
    await (_db.update(_db.documentPages)..where((p) => p.id.equals(pageId)))
        .write(DocumentPagesCompanion(rotation: Value(quarterTurns % 4)));
    // Lists and screens watch `documents`.
    _db.markTablesUpdated({_db.documents});
  }

  @override
  Future<void> reorderPages(int documentId, List<int> pageIds) async {
    await _db.transaction(() async {
      final pages = await (_db.select(_db.documentPages)..where((p) => p.documentId.equals(documentId))).get();
      final byId = {for (final p in pages) p.id: p};
      if (pageIds.length != pages.length ||
          !pageIds.every(byId.containsKey) ||
          pageIds.toSet().length != pageIds.length) {
        throw ArgumentError('pageIds must list every page of the record once');
      }
      for (final (i, id) in pageIds.indexed) {
        await (_db.update(_db.documentPages)..where((p) => p.id.equals(id)))
            .write(DocumentPagesCompanion(position: Value(i)));
      }
      // Page 1 is the record's main file (documents.file_path).
      final first = byId[pageIds.first]!;
      await (_db.update(_db.documents)..where((d) => d.id.equals(documentId)))
          .write(DocumentsCompanion(filePath: Value(first.filePath), fileKind: Value(first.fileKind)));
    });
  }

  @override
  Future<MedicalDocument> combineRecords({required int targetId, required int otherId}) async {
    if (targetId == otherId) throw ArgumentError('A record cannot be combined with itself');
    await _db.transaction(() async {
      final target = await (_db.select(_db.documents)..where((d) => d.id.equals(targetId))).getSingle();
      final other = await (_db.select(_db.documents)..where((d) => d.id.equals(otherId))).getSingle();
      if (target.personId != other.personId) throw StateError('Records of different people are never combined');
      Future<List<DocumentPageRow>> pagesOf(int id) => (_db.select(_db.documentPages)
            ..where((p) => p.documentId.equals(id))
            ..orderBy([(p) => OrderingTerm.asc(p.position), (p) => OrderingTerm.asc(p.id)]))
          .get();
      final targetPages = await pagesOf(targetId);
      final otherPages = await pagesOf(otherId);
      final offset = targetPages.length;
      // The other record's pages move first, so deleting its row (cascade)
      // never deletes a page or its file.
      for (final (i, p) in otherPages.indexed) {
        await (_db.update(_db.documentPages)..where((t) => t.id.equals(p.id)))
            .write(DocumentPagesCompanion(documentId: Value(targetId), position: Value(offset + i)));
      }
      int? shifted(int? page) => page == null ? null : page + offset;
      String key(String? v) => (v ?? '').trim().toLowerCase();

      // Listed details: appended after the target's, exact repeats skipped.
      final labs = await (_db.select(_db.labResults)..where((t) => t.documentId.equals(targetId))).get();
      final labKeys = {for (final l in labs) (key(l.testName), key(l.value), key(l.unit))};
      var pos = labs.length;
      for (final l in await (_db.select(_db.labResults)
            ..where((t) => t.documentId.equals(otherId))
            ..orderBy([(t) => OrderingTerm.asc(t.position)]))
          .get()) {
        if (!labKeys.add((key(l.testName), key(l.value), key(l.unit)))) continue;
        await _db.into(_db.labResults).insert(l.toCompanion(false).copyWith(
              id: const Value.absent(),
              documentId: Value(targetId),
              position: Value(pos++),
              page: Value(shifted(l.page)),
            ));
      }
      final meds = await (_db.select(_db.medicines)..where((t) => t.documentId.equals(targetId))).get();
      final medKeys = {for (final m in meds) (key(m.name), key(m.dosage))};
      pos = meds.length;
      for (final m in await (_db.select(_db.medicines)
            ..where((t) => t.documentId.equals(otherId))
            ..orderBy([(t) => OrderingTerm.asc(t.position)]))
          .get()) {
        if (!medKeys.add((key(m.name), key(m.dosage)))) continue;
        await _db.into(_db.medicines).insert(m.toCompanion(false).copyWith(
              id: const Value.absent(),
              documentId: Value(targetId),
              position: Value(pos++),
              page: Value(shifted(m.page)),
            ));
      }
      final refs = await (_db.select(_db.referenceSections)..where((t) => t.documentId.equals(targetId))).get();
      final refKeys = {for (final r in refs) key(r.body)};
      pos = refs.length;
      for (final r in await (_db.select(_db.referenceSections)
            ..where((t) => t.documentId.equals(otherId))
            ..orderBy([(t) => OrderingTerm.asc(t.position)]))
          .get()) {
        if (!refKeys.add(key(r.body))) continue;
        // Its line numbers pointed into the other record's own text.
        await _db.into(_db.referenceSections).insert(r.toCompanion(false).copyWith(
              id: const Value.absent(),
              documentId: Value(targetId),
              position: Value(pos++),
              page: Value(shifted(r.page)),
              firstLine: const Value(null),
            ));
      }
      final items = await (_db.select(_db.dischargeItems)..where((t) => t.documentId.equals(targetId))).get();
      final itemKeys = {for (final d in items) (d.kind, key(d.itemText))};
      final next = <String, int>{};
      for (final d in items) {
        if (d.position + 1 > (next[d.kind] ?? 0)) next[d.kind] = d.position + 1;
      }
      for (final d in await (_db.select(_db.dischargeItems)
            ..where((t) => t.documentId.equals(otherId))
            ..orderBy([(t) => OrderingTerm.asc(t.position)]))
          .get()) {
        if (!itemKeys.add((d.kind, key(d.itemText)))) continue;
        final p = next[d.kind] ?? 0;
        next[d.kind] = p + 1;
        await _db.into(_db.dischargeItems).insert(d.toCompanion(false).copyWith(
              id: const Value.absent(),
              documentId: Value(targetId),
              position: Value(p),
              page: Value(shifted(d.page)),
            ));
      }
      // The other record's review trail moves with it (a key the combined
      // record already has keeps the combined record's row).
      await _db.customStatement(
        'UPDATE OR IGNORE field_reviews SET document_id = ? WHERE document_id = ?',
        [targetId, otherId],
      );
      // Reminders, plans and appointments made from the other record now
      // point at the combined one.
      await _db.customStatement('UPDATE reminders SET document_id = ? WHERE document_id = ?', [targetId, otherId]);
      await _db.customStatement(
          'UPDATE medication_plans SET document_id = ? WHERE document_id = ?', [targetId, otherId]);
      await _db.customStatement(
          'UPDATE appointments SET source_document_id = ? WHERE source_document_id = ?', [targetId, otherId]);

      final hashes = [for (final p in [...targetPages, ...otherPages]) p.contentHash];
      final text = [target.extractedText, other.extractedText].whereType<String>().where((t) => t.trim().isNotEmpty);
      await (_db.update(_db.documents)..where((d) => d.id.equals(targetId))).write(DocumentsCompanion(
            extractedText: Value(text.isEmpty ? null : text.join('\n\n')),
            contentHash: Value(hashes.contains(null) ? target.contentHash : combinedPagesHash(hashes.cast<String>())),
          ));
      await (_db.delete(_db.documents)..where((d) => d.id.equals(otherId))).go();
    });
    AppLogger.event('documents_combined');
    return (await findById(targetId))!;
  }

  @override
  Future<Uint8List> readOriginal(MedicalDocument document) =>
      _files.read(document.fileRef);

  @override
  Future<void> delete(MedicalDocument document) async {
    // Row first, so the timeline never shows an entry without a file.
    // Details go with it (ON DELETE CASCADE). The file is the one the row
    // points to now (read in the same transaction), not the caller's copy.
    // Every page's file goes with it (v20).
    final fileRefs = await _db.transaction(() async {
      final row = await (_db.select(_db.documents)..where((d) => d.id.equals(document.id))).getSingleOrNull();
      final pages = await (_db.select(_db.documentPages)..where((p) => p.documentId.equals(document.id))).get();
      await (_db.delete(_db.documents)..where((d) => d.id.equals(document.id))).go();
      return {?row?.filePath, for (final p in pages) p.filePath};
    });
    for (final ref in fileRefs) {
      try {
        await _files.delete(ref);
      } catch (e) {
        // Left unreferenced; the startup sweep quarantines it.
        AppLogger.error('document_file_delete', e);
      }
    }
    AppLogger.event('document_deleted');
  }

  /// Loads structured details for [rows] with one query per detail table.
  /// With [ownedBy] (rows are every document of that person filter) the
  /// detail rows are selected by a `document_id IN (SELECT id ...)`
  /// subquery on that person (the whole tables for [PersonFilter.all])
  /// instead of a long `IN (...)` list; never another person's details.
  Future<List<MedicalDocument>> _withDetails(List<DocumentRow> rows, {PersonFilter? ownedBy}) async {
    if (rows.isEmpty) return const [];
    final ids = rows.map((r) => r.id).toList();
    Expression<bool> forRows(GeneratedColumn<int> documentId) => switch (ownedBy) {
          null => documentId.isIn(ids),
          final p when p.isAll => const Constant(true),
          final p => documentId.isInQuery(
              _db.selectOnly(_db.documents)
                ..addColumns([_db.documents.id])
                ..where(_ownedBy(p)),
            ),
        };

    final labs = await (_db.select(_db.labResults)
          ..where((t) => forRows(t.documentId))
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .get();
    final refs = await (_db.select(_db.referenceSections)
          ..where((t) => forRows(t.documentId))
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .get();
    final meds = await (_db.select(_db.medicines)
          ..where((t) => forRows(t.documentId))
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .get();
    final imaging = await (_db.select(_db.imagingReports)
          ..where((t) => forRows(t.documentId)))
        .get();
    final bills = await (_db.select(_db.medicalBills)
          ..where((t) => forRows(t.documentId)))
        .get();
    final items = await (_db.select(_db.billItems)
          ..where((t) => forRows(t.documentId))
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .get();
    final discharge = await (_db.select(_db.dischargeDetails)..where((t) => forRows(t.documentId))).get();
    final dischargeItems = await (_db.select(_db.dischargeItems)
          ..where((t) => forRows(t.documentId))
          ..orderBy([(t) => OrderingTerm.asc(t.kind), (t) => OrderingTerm.asc(t.position)]))
        .get();

    final reviews = await (_db.select(_db.fieldReviews)
          ..where((t) => forRows(t.documentId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt), (t) => OrderingTerm.asc(t.id)]))
        .get();

    final pages = await (_db.select(_db.documentPages)
          ..where((t) => forRows(t.documentId))
          ..orderBy([(t) => OrderingTerm.asc(t.position), (t) => OrderingTerm.asc(t.id)]))
        .get();

    Map<int, List<T>> byDoc<T>(List<T> list, int Function(T) id) {
      final map = <int, List<T>>{};
      for (final x in list) {
        map.putIfAbsent(id(x), () => []).add(x);
      }
      return map;
    }

    final labsByDoc = byDoc(labs, (r) => r.documentId);
    final refsByDoc = byDoc(refs, (r) => r.documentId);
    final medsByDoc = byDoc(meds, (r) => r.documentId);
    final itemsByDoc = byDoc(items, (r) => r.documentId);
    final imagingByDoc = {for (final r in imaging) r.documentId: r};
    final billByDoc = {for (final r in bills) r.documentId: r};
    final dischargeByDoc = {for (final r in discharge) r.documentId: r};
    final dischargeItemsByDoc = byDoc(dischargeItems, (r) => r.documentId);
    final pagesByDoc = byDoc(pages, (r) => r.documentId);
    final reviewsByDoc = byDoc(reviews, (r) => r.documentId);

    return [
      for (final row in rows)
        _toDomain(
          row,
          labs: labsByDoc[row.id] ?? const [],
          refs: refsByDoc[row.id] ?? const [],
          meds: medsByDoc[row.id] ?? const [],
          imaging: imagingByDoc[row.id],
          bill: billByDoc[row.id],
          billItems: itemsByDoc[row.id] ?? const [],
          discharge: dischargeByDoc[row.id],
          dischargeItems: dischargeItemsByDoc[row.id] ?? const [],
          pages: pagesByDoc[row.id] ?? const [],
          reviews: reviewsByDoc[row.id] ?? const [],
        ),
    ];
  }

  static LabResult _labOf(LabResultRow t) => LabResult(
        testName: t.testName,
        value: t.value,
        unit: t.unit,
        referenceRange: t.referenceRange,
        flag: t.flag,
        method: t.method,
        page: t.page,
      );

  /// The kind of the document date; none without a date.
  static String? _dateKindOrNull(NewDocumentMetadata m) =>
      m.documentDate == null ? null : m.documentDateKind?.dbValue;

  static MedicalDocument _toDomain(
    DocumentRow row, {
    required List<LabResultRow> labs,
    required List<ReferenceSectionRow> refs,
    required List<MedicineRow> meds,
    required ImagingReportRow? imaging,
    required MedicalBillRow? bill,
    required List<BillItemRow> billItems,
    DischargeDetailsRow? discharge,
    List<DischargeItemRow> dischargeItems = const [],
    List<DocumentPageRow> pages = const [],
    List<FieldReviewRow> reviews = const [],
  }) =>
      MedicalDocument(
        id: row.id,
        fieldReviews: [for (final r in reviews) _reviewOf(r)],
        unresolvedLabResults: [
          for (final t in labs)
            if (!t.approved) _labOf(t),
        ],
        pages: [
          for (final p in pages)
            DocumentPage(
              id: p.id,
              position: p.position,
              fileRef: p.filePath,
              kind: DocumentFileKind.values.byName(p.fileKind),
              rotation: p.rotation % 4,
              contentHash: p.contentHash,
            ),
        ],
        type: DocumentType.fromName(row.documentType),
        title: row.title,
        documentDate: row.documentDate,
        documentDateKind: row.documentDate == null ? null : DocumentDateKind.fromDb(row.documentDateKind),
        reportDate: row.reportDate,
        doctor: row.doctor,
        doctorRole: row.doctorRole,
        doctorSourceLabel: row.doctorSourceLabel,
        hospital: row.hospital,
        patientName: row.patientName,
        patientAge: row.patientAge,
        patientSex: row.patientSex,
        facilityLocation: row.facilityLocation,
        department: row.department,
        diagnosis: row.diagnosis,
        notes: row.notes,
        followUpDate: row.followUpDate,
        followUpInstructions: row.followUpInstructions,
        followUpTime: row.followUpDate == null ? null : normalizeClockTime(row.followUpTime),
        followUpKind: FollowUpKind.fromDb(row.followUpKind),
        followUpIntervalValue: row.followUpIntervalValue,
        followUpIntervalUnit: FollowUpIntervalUnit.fromDb(row.followUpIntervalUnit),
        testsOrdered: row.testsOrdered,
        extractedText: row.extractedText,
        extractionSource: ExtractionSource.values
            .where((s) => s.name == row.extractionSource)
            .firstOrNull,
        extractionEngine: ExtractionEngine.values
            .where((e) => e.name == row.extractionEngine)
            .firstOrNull,
        contentHash: row.contentHash,
        verificationStatus: DocumentVerificationStatus.fromDb(row.verificationStatus),
        verifiedAt: row.verifiedAt,
        fileRef: row.filePath,
        fileKind: DocumentFileKind.values.byName(row.fileKind),
        createdAt: row.createdAt,
        personId: row.personId,
        hospitalId: row.hospitalId,
        hospitalVisitId: row.hospitalVisitId,
        labResults: [
          for (final t in labs)
            if (t.approved) _labOf(t),
        ],
        referenceSections: [
          for (final r in refs) ReferenceSection(title: r.title, body: r.body, page: r.page, firstLine: r.firstLine),
        ],
        medicines: [
          for (final m in meds)
            Medicine(
              name: m.name,
              dosage: m.dosage,
              frequency: m.frequency,
              duration: m.duration,
              instructions: m.instructions,
              page: m.page,
              route: m.route,
            ),
        ],
        imaging: imaging == null
            ? null
            : ImagingReport(
                scanType: imaging.scanType,
                bodyPart: imaging.bodyPart,
                findings: imaging.findings,
                impression: imaging.impression,
              ),
        bill: bill == null && billItems.isEmpty
            ? null
            : MedicalBill(
                billNumber: bill?.billNumber,
                totalAmount: bill?.totalAmount,
                items: [
                  for (final i in billItems)
                    BillItem(description: i.description, amount: i.amount),
                ],
              ),
        discharge: discharge == null && dischargeItems.every((i) => i.kind == OtherDetail.dbKind)
            ? null
            : DischargeSummaryDetails(
                admissionDate: discharge?.admissionDate,
                dischargeDate: discharge?.dischargeDate,
                ward: discharge?.ward,
                briefHistory: discharge?.briefHistory,
                presentingComplaints: discharge?.presentingComplaints,
                pastHistory: discharge?.pastHistory,
                hospitalCourse: discharge?.hospitalCourse,
                examination: discharge?.examination,
                vitals: discharge?.vitals,
                dischargeCondition: discharge?.dischargeCondition,
                items: [
                  for (final i in dischargeItems)
                    if (DischargeItemKind.fromDb(i.kind) case final kind?)
                      DischargeItem(
                        kind: kind,
                        text: i.itemText,
                        detail: i.detail,
                        date: i.itemDate,
                        stage: DiagnosisStage.fromDb(i.qualifier),
                        page: i.page,
                      ),
                ],
              ),
        otherDetails: [
          for (final i in dischargeItems)
            if (i.kind == OtherDetail.dbKind) OtherDetail(label: i.itemText, value: i.detail ?? '', page: i.page, section: i.qualifier),
        ],
      );

  static String _extensionOf(String path) {
    final name = path.split(RegExp(r'[/\\]')).last;
    final dot = name.lastIndexOf('.');
    return dot <= 0 ? '' : name.substring(dot + 1).toLowerCase();
  }

  static DateTime? _dateOnlyOrNull(DateTime? d) =>
      d == null ? null : DateTime(d.year, d.month, d.day);

  /// The follow-up as given, or classified from the written date and
  /// instructions (never from the document date).
  static FollowUpInfo _followUpOf(NewDocumentMetadata m) => m.followUpKind != null
      ? FollowUpInfo(kind: m.followUpKind, intervalValue: m.followUpIntervalValue, intervalUnit: m.followUpIntervalUnit)
      : classifyFollowUp(date: m.followUpDate, instructions: _blankToNull(m.followUpInstructions));

  /// The visit time only goes with a follow-up date.
  static String? _followUpTimeOrNull(NewDocumentMetadata m) =>
      m.followUpDate == null ? null : normalizeClockTime(m.followUpTime);

  static String? _redacted(String? text) {
    final t = _blankToNull(text);
    return t == null ? null : redactHospitalIdentifiers(t);
  }

  static String? _blankToNull(String? s) {
    final trimmed = s?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
