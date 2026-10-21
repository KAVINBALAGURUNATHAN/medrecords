import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/storage/document_file_store.dart';
import '../../../core/utils/clock_time.dart';
import '../../people/domain/patient_identity.dart';
import '../../people/domain/person.dart';
import '../../records/data/drift_hospital_repository.dart';
import '../../records/data/record_ownership.dart';
import '../domain/document_date_kind.dart';
import '../domain/document_repository.dart';
import '../domain/document_type.dart';
import '../domain/follow_up.dart';
import '../domain/medical_details.dart';
import '../domain/medical_document.dart';

class DriftDocumentRepository implements DocumentRepository {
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
    return query.watch().asyncMap((rows) => _withDetails(rows, allDocuments: true));
  }

  @override
  Stream<List<MedicalDocument>> watchSummaries() {
    final table = _db.documents;
    // Every column except extracted_text, so new columns are never missed.
    final columns = [
      for (final c in table.$columns)
        if (c.name != table.extractedText.name) '"${c.name}"',
    ].join(', ');
    // Same order as watchAll (served by documents_timeline_idx).
    return _db
        .customSelect(
          'SELECT $columns FROM "${table.actualTableName}" '
          'ORDER BY document_date DESC, created_at DESC, id DESC',
          readsFrom: {table},
        )
        .watch()
        .asyncMap((rows) => _withDetails([for (final r in rows) table.map(r.data)], allDocuments: true));
  }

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
  Future<Set<int>> idsWithExtractedTextContaining(String term) async {
    final needle = term.toLowerCase();
    if (needle.isEmpty) return const {};
    final glob = _ascii.hasMatch(needle) ? _mayLowercaseToAscii : _mayLowercaseDifferently;
    // A match in SQLite's lowercase is also one in Dart's (the word is
    // already lowercase). Otherwise text that may lowercase differently
    // is returned as t and checked in Dart.
    final rows = await _db.customSelect(
      'SELECT id, CASE WHEN instr(lower(extracted_text), ?1) > 0 THEN NULL ELSE extracted_text END AS t '
      'FROM documents WHERE extracted_text IS NOT NULL '
      'AND (instr(lower(extracted_text), ?1) > 0 OR extracted_text GLOB ?2)',
      variables: [Variable.withString(needle), Variable.withString(glob)],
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
  Future<MedicalDocument?> findByContentHash(String contentHash) async {
    final row = await (_db.select(_db.documents)
          ..where((d) => d.contentHash.equals(contentHash))
          ..limit(1))
        .getSingleOrNull();
    return row == null ? null : (await _withDetails([row])).single;
  }

  @override
  Future<MedicalDocument> importDocument({
    required String sourcePath,
    required NewDocumentMetadata metadata,
  }) async {
    final extension = _extensionOf(sourcePath);
    final kind = DocumentFileKind.fromExtension(extension);
    if (kind == null) throw UnsupportedDocumentFormatException(extension);
    // Whose record: checked before anything is copied or written.
    enforceIdentity(
      person: await _person(metadata.personId),
      savedName: metadata.patientName,
      resolution: metadata.identity,
    );

    // File first, then the rows: the DB never references a missing file.
    final ref = await _files.importCopy(sourcePath, extension: extension);
    try {
      final id = await _db.transaction(() async {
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
                patientIdNumber: Value(_blankToNull(metadata.patientIdNumber)),
                visitId: Value(_blankToNull(metadata.visitId)),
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
                extractedText: Value(_blankToNull(metadata.extractedText)),
                extractionSource: Value(metadata.extractionSource?.name),
                extractionEngine: Value(metadata.extractionEngine?.name),
                contentHash: Value(metadata.contentHash),
                personId: Value(metadata.personId),
                hospitalId: Value(hospitalId),
              ),
            );
        await _insertDetails(id, metadata);
        return id;
      });
      AppLogger.event('document_imported');
      return (await findById(id))!;
    } catch (e) {
      // Roll back the copied file so no orphan remains.
      await _files.delete(ref);
      AppLogger.error('document_import', e);
      rethrow;
    }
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
              patientIdNumber: Value(_blankToNull(metadata.patientIdNumber)),
              visitId: Value(_blankToNull(metadata.visitId)),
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
            ),
          );
      // Details are replaced as a whole: the edited lists are the truth.
      await (_db.delete(_db.labResults)..where((t) => t.documentId.equals(id))).go();
      await (_db.delete(_db.referenceSections)..where((t) => t.documentId.equals(id))).go();
      await (_db.delete(_db.medicines)..where((t) => t.documentId.equals(id))).go();
      await (_db.delete(_db.billItems)..where((t) => t.documentId.equals(id))).go();
      await (_db.delete(_db.imagingReports)..where((t) => t.documentId.equals(id))).go();
      await (_db.delete(_db.medicalBills)..where((t) => t.documentId.equals(id))).go();
      await _insertDetails(id, metadata);
      // Moved to another person: it leaves a visit of the old one.
      await RecordOwnership.dropForeignVisitLinks(_db);
    });
    AppLogger.event('document_updated');
    return (await findById(id))!;
  }

  Future<void> _insertDetails(int id, NewDocumentMetadata m) async {
    for (final (i, t) in m.labResults.indexed) {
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
          ));
    }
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
  }

  @override
  Future<void> assignPerson(int documentId, int? personId, {IdentityResolution? identity}) async {
    await _db.transaction(() async {
      final stored = await (_db.select(_db.documents)..where((d) => d.id.equals(documentId))).getSingleOrNull();
      if (stored != null && stored.personId != personId) {
        enforceIdentity(person: await _person(personId), savedName: stored.patientName, resolution: identity);
      }
      await (_db.update(_db.documents)..where((d) => d.id.equals(documentId)))
          .write(DocumentsCompanion(personId: Value(personId)));
      // A record never stays in another person's visit.
      await RecordOwnership.dropForeignVisitLinks(_db);
    });
    AppLogger.event('document_person_assigned');
  }

  /// The family member [id] as stored now (the name the check compares).
  Future<Person?> _person(int? id) async {
    if (id == null) return null;
    final row = await (_db.select(_db.people)..where((p) => p.id.equals(id))).getSingleOrNull();
    return row == null ? null : Person(id: row.id, name: row.name, relation: row.relation, createdAt: row.createdAt);
  }

  @override
  Future<Uint8List> readOriginal(MedicalDocument document) =>
      _files.read(document.fileRef);

  @override
  Future<void> delete(MedicalDocument document) async {
    // Row first, so the timeline never shows an entry without a file.
    // Details go with it (ON DELETE CASCADE).
    await _db.transaction(
      () => (_db.delete(_db.documents)..where((d) => d.id.equals(document.id)))
          .go(),
    );
    try {
      await _files.delete(document.fileRef);
    } catch (e) {
      AppLogger.error('document_file_delete', e);
    }
    AppLogger.event('document_deleted');
  }

  /// Loads structured details for [rows] with one query per detail table.
  /// With [allDocuments] (rows are every document) the detail tables are
  /// read whole instead of through a long `IN (...)` list.
  Future<List<MedicalDocument>> _withDetails(List<DocumentRow> rows, {bool allDocuments = false}) async {
    if (rows.isEmpty) return const [];
    final ids = rows.map((r) => r.id).toList();
    Expression<bool> forRows(GeneratedColumn<int> documentId) =>
        allDocuments ? const Constant(true) : documentId.isIn(ids);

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
        ),
    ];
  }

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
  }) =>
      MedicalDocument(
        id: row.id,
        type: DocumentType.fromName(row.documentType),
        title: row.title,
        documentDate: row.documentDate,
        documentDateKind: row.documentDate == null ? null : DocumentDateKind.fromDb(row.documentDateKind),
        reportDate: row.reportDate,
        patientIdNumber: row.patientIdNumber,
        visitId: row.visitId,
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
        fileRef: row.filePath,
        fileKind: DocumentFileKind.values.byName(row.fileKind),
        createdAt: row.createdAt,
        personId: row.personId,
        hospitalId: row.hospitalId,
        hospitalVisitId: row.hospitalVisitId,
        labResults: [
          for (final t in labs)
            LabResult(
              testName: t.testName,
              value: t.value,
              unit: t.unit,
              referenceRange: t.referenceRange,
              flag: t.flag,
              method: t.method,
              page: t.page,
            ),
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

  static String? _blankToNull(String? s) {
    final trimmed = s?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
