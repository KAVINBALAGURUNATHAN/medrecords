import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../documents/domain/document_date_kind.dart';
import '../../documents/domain/document_type.dart';
import '../../documents/domain/medical_details.dart';
import '../../people/domain/person.dart';
import '../domain/record_browse.dart';
import '../domain/record_category.dart';

/// [RecordsBrowser] on the app's database. The person is always filtered
/// in SQL; grouping by hospital and date is done on that person's rows.
class DriftRecordsBrowser implements RecordsBrowser {
  DriftRecordsBrowser(this._db);

  final AppDatabase _db;

  @override
  Stream<void> get changes => _db
      .tableUpdates(TableUpdateQuery.onAllTables(
          [_db.documents, _db.appointments, _db.hospitals, _db.hospitalVisits, _db.medicines, _db.people]))
      .map((_) {});

  /// SQL for a document's category (from [RecordCategory.forType], so the
  /// rule lives in one place). `d` is the documents alias.
  static final String documentCategorySql = () {
    const hasMeds = 'EXISTS (SELECT 1 FROM medicines m WHERE m.document_id = d.id)';
    final parts = <String>[];
    for (final t in DocumentType.values) {
      final withMeds = RecordCategory.forType(t, hasMedicines: true).name;
      final without = RecordCategory.forType(t, hasMedicines: false).name;
      parts.add(withMeds == without
          ? "WHEN '${t.name}' THEN '$withMeds'"
          : "WHEN '${t.name}' THEN CASE WHEN $hasMeds THEN '$withMeds' ELSE '$without' END");
    }
    // Unknown stored names load as DocumentType.other.
    final fallback = RecordCategory.forType(DocumentType.other, hasMedicines: false).name;
    return "CASE d.document_type ${parts.join(' ')} ELSE '$fallback' END";
  }();

  /// `<column> = ?` / `IS NULL` for one person or the unassigned records.
  static (String, List<Variable>) personClause(PersonFilter filter, String column) {
    if (filter.isAll) {
      throw ArgumentError.value(filter, 'filter', 'browse one person or the unassigned records; use everyoneSummary');
    }
    if (filter.isUnassigned) return ('$column IS NULL', const []);
    return ('$column = ?', [Variable.withInt(filter.personId!)]);
  }

  /// SQL for a document's event date (the date [relevantDateFor] files it
  /// under; null = date unknown). `d` is the documents alias. Dates are
  /// stored as local midnight, so no truncation is needed. Kept in parity
  /// with [relevantDateFor] by test/features/records/event_date_sql_test.dart:
  /// - appointment slips: the stated appointment day, else the printed date;
  /// - lab reports and scans: the printed date, else the report date;
  /// - discharge summaries: the discharge date (v19 discharge_details),
  ///   else the printed date, else the admission date;
  /// - everything else (and unknown stored types): the printed date only.
  static const String eventDateSql = "CASE WHEN d.document_type = 'appointment' "
      'THEN COALESCE(d.follow_up_date, d.document_date) '
      "WHEN d.document_type = 'dischargeSummary' "
      'THEN COALESCE((SELECT x.discharge_date FROM discharge_details x WHERE x.document_id = d.id), d.document_date, '
      '(SELECT x.admission_date FROM discharge_details x WHERE x.document_id = d.id)) '
      "WHEN d.document_type IN ('labReport', 'scan') "
      'THEN COALESCE(d.document_date, d.report_date) '
      'ELSE d.document_date END';

  /// SQL for whether a document has details the user checked (`d` is the
  /// documents alias), for "Checked by you". True when the text was read
  /// from the file (PDF text / OCR) and reviewed, or any checked value is
  /// stored: lab results, medicines, scan report, bill or bill items, or a
  /// date / doctor / diagnosis / notes / tests field. A file saved with
  /// "Save file only" (source `manual`, nothing else) has none.
  static const String hasDetailsSql =
      "((d.extraction_source IS NOT NULL AND d.extraction_source <> 'manual') "
      'OR EXISTS (SELECT 1 FROM lab_results x WHERE x.document_id = d.id) '
      'OR EXISTS (SELECT 1 FROM medicines x WHERE x.document_id = d.id) '
      'OR EXISTS (SELECT 1 FROM imaging_reports x WHERE x.document_id = d.id) '
      'OR EXISTS (SELECT 1 FROM medical_bills x WHERE x.document_id = d.id) '
      'OR EXISTS (SELECT 1 FROM bill_items x WHERE x.document_id = d.id) '
      'OR COALESCE(d.document_date, d.report_date, d.follow_up_date, d.doctor, d.diagnosis, d.notes, d.tests_ordered) '
      'IS NOT NULL)';

  @override
  Future<List<RecordEntry>> entries(
    PersonFilter filter, {
    RecordCategory? category,
    HospitalRef? hospital,
    DateTime? from,
    DateTime? toExclusive,
    bool undatedOnly = false,
    DocumentType? type,
  }) async {
    final result = <RecordEntry>[];
    final (docWhere, docVars) = personClause(filter, 'd.person_id');
    final catSql = documentCategorySql;
    final where = <String>[docWhere];
    final vars = <Variable>[...docVars];
    if (category != null) {
      where.add('$catSql = ?');
      vars.add(Variable.withString(category.name));
    }
    if (hospital != null) {
      if (hospital.isUnknown) {
        where.add('d.hospital_id IS NULL');
      } else {
        where.add('d.hospital_id = ?');
        vars.add(Variable.withInt(hospital.id!));
      }
    }
    if (type != null) {
      // Unknown stored names load as DocumentType.other.
      where.add(type == DocumentType.other
          ? "(d.document_type = 'other' OR d.document_type NOT IN "
              "(${DocumentType.values.map((t) => "'${t.name}'").join(', ')}))"
          : 'd.document_type = ?');
      if (type != DocumentType.other) vars.add(Variable.withString(type.name));
    }
    if (undatedOnly) where.add('($eventDateSql) IS NULL');
    if (from != null) {
      where.add('($eventDateSql) >= ?');
      vars.add(Variable.withDateTime(from));
    }
    if (toExclusive != null) {
      where.add('($eventDateSql) < ?');
      vars.add(Variable.withDateTime(toExclusive));
    }
    final docRows = await _db.customSelect(
      'SELECT d.id, d.person_id, d.document_type, d.title, d.document_date, d.document_date_kind, d.report_date, d.follow_up_date, d.hospital, '
      'd.hospital_id, h.name AS hospital_name, h.location AS hospital_location, d.hospital_visit_id, '
      'd.extraction_source, d.extraction_engine, d.created_at, '
      '(SELECT x.discharge_date FROM discharge_details x WHERE x.document_id = d.id) AS discharge_date, '
      '(SELECT x.admission_date FROM discharge_details x WHERE x.document_id = d.id) AS admission_date, '
      '$catSql AS category, $eventDateSql AS event_date, $hasDetailsSql AS has_details '
      'FROM documents d LEFT JOIN hospitals h ON h.id = d.hospital_id '
      'WHERE ${where.join(' AND ')} '
      'ORDER BY event_date IS NULL, event_date DESC, d.id DESC',
      variables: vars,
      readsFrom: {
        _db.documents, _db.hospitals, _db.medicines, _db.labResults, _db.imagingReports, _db.medicalBills, _db.billItems, //
        _db.dischargeDetails,
      },
    ).get();
    for (final r in docRows) {
      final cat = RecordCategory.values.byName(r.read<String>('category'));
      final source = r.readNullable<String>('extraction_source');
      final engine = r.readNullable<String>('extraction_engine');
      result.add(RecordEntry(
        source: RecordSource.document,
        id: r.read<int>('id'),
        personId: r.readNullable<int>('person_id'),
        category: cat,
        title: r.read<String>('title'),
        documentType: DocumentType.fromName(r.read<String>('document_type')),
        relevantDate: relevantDateFor(
          cat,
          type: DocumentType.fromName(r.read<String>('document_type')),
          documentDate: r.readNullable<DateTime>('document_date'),
          documentDateKind: DocumentDateKind.fromDb(r.readNullable<String>('document_date_kind')),
          reportDate: r.readNullable<DateTime>('report_date'),
          followUpDate: r.readNullable<DateTime>('follow_up_date'),
          dischargeDate: r.readNullable<DateTime>('discharge_date'),
          admissionDate: r.readNullable<DateTime>('admission_date'),
        ),
        hospitalId: r.readNullable<int>('hospital_id'),
        hospitalName: r.readNullable<String>('hospital_name'),
        printedHospital: r.readNullable<String>('hospital'),
        hospitalVisitId: r.readNullable<int>('hospital_visit_id'),
        extractionSource: ExtractionSource.values.where((s) => s.name == source).firstOrNull,
        extractionEngine: ExtractionEngine.values.where((e) => e.name == engine).firstOrNull,
        hospitalLocation: r.readNullable<String>('hospital_location'),
        addedAt: r.readNullable<DateTime>('created_at'),
        hasDetails: r.read<bool>('has_details'),
      ));
    }
    // Already in compareEntries order (event date desc, undated last, id
    // desc); kept as a stable re-sort for safety.
    result.sort(compareEntries);
    return result;
  }

  /// Newest relevant date first, undated last; then newest id first.
  /// Documents only: scheduled visits (appointments) are not records.
  static int compareEntries(RecordEntry a, RecordEntry b) {
    final da = a.relevantDate.date;
    final db = b.relevantDate.date;
    if (da != db) {
      if (da == null) return 1;
      if (db == null) return -1;
      return db.compareTo(da);
    }
    if (a.source != b.source) return a.source.index.compareTo(b.source.index);
    return b.id.compareTo(a.id);
  }

  @override
  Future<Map<RecordCategory, int>> categoryCounts(PersonFilter filter) async {
    final counts = {for (final c in RecordCategory.values) c: 0};
    for (final e in await entries(filter)) {
      counts[e.category] = counts[e.category]! + 1;
    }
    return counts;
  }

  @override
  Future<List<PersonCategorySummary>> everyoneSummary() async {
    final rows = await _db.customSelect(
      'SELECT person_id, category, count(*) AS n FROM ('
      'SELECT d.person_id AS person_id, $documentCategorySql AS category FROM documents d'
      ') GROUP BY person_id, category',
      readsFrom: {_db.documents, _db.medicines},
    ).get();
    final byPerson = <int?, Map<RecordCategory, int>>{};
    Map<RecordCategory, int> empty() => {for (final c in RecordCategory.values) c: 0};
    final people = await (_db.select(_db.people)..orderBy([(p) => OrderingTerm.asc(p.id)])).get();
    for (final p in people) {
      byPerson[p.id] = empty();
    }
    for (final r in rows) {
      final person = r.readNullable<int>('person_id');
      final counts = byPerson.putIfAbsent(person, empty);
      counts[RecordCategory.values.byName(r.read<String>('category'))] = r.read<int>('n');
    }
    return [
      for (final p in people) PersonCategorySummary(personId: p.id, counts: byPerson[p.id]!),
      if (byPerson[null] case final unassigned?) PersonCategorySummary(personId: null, counts: unassigned),
    ];
  }

  @override
  Future<List<HospitalBucket>> hospitalsIn(PersonFilter filter, RecordCategory category) async =>
      bucketsOf(await entries(filter, category: category));

  /// Hospitals of [entries] by name, the unknown bucket last.
  static List<HospitalBucket> bucketsOf(List<RecordEntry> entries) => hospitalBucketsOf(entries);

  @override
  Future<List<DateGroup>> dateGroups(PersonFilter filter, RecordCategory category, HospitalRef hospital) async =>
      dateGroupsOf(await entries(filter, category: category, hospital: hospital), hospital);

  /// Dates of [entries] at [hospital], newest first, "date unknown" last.
  static List<DateGroup> dateGroupsOf(List<RecordEntry> entries, HospitalRef hospital) =>
      dateGroupsIn(entries, hospital);

  @override
  Future<List<RecordEntry>> records(
    PersonFilter filter,
    RecordCategory category,
    HospitalRef hospital,
    DateTime? date,
  ) async =>
      recordsOf(await _recordsOn(filter, category, hospital, date), hospital, date);

  /// [category] records at [hospital] on [date] (null = date unknown),
  /// filtered in SQL.
  Future<List<RecordEntry>> _recordsOn(
    PersonFilter filter,
    RecordCategory category,
    HospitalRef hospital,
    DateTime? date,
  ) {
    if (date == null) return entries(filter, category: category, hospital: hospital, undatedOnly: true);
    final day = DateTime(date.year, date.month, date.day);
    return entries(
      filter,
      category: category,
      hospital: hospital,
      from: day,
      toExclusive: DateTime(day.year, day.month, day.day + 1),
    );
  }

  /// [entries] at [hospital] on [date] (null = date unknown).
  static List<RecordEntry> recordsOf(List<RecordEntry> entries, HospitalRef hospital, DateTime? date) =>
      recordsAt(entries, hospital, date);
}
