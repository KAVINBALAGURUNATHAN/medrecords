import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/clock_time.dart';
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

  @override
  Future<List<RecordEntry>> entries(PersonFilter filter, {RecordCategory? category}) async {
    final result = <RecordEntry>[];
    final (docWhere, docVars) = personClause(filter, 'd.person_id');
    final catSql = documentCategorySql;
    final docRows = await _db.customSelect(
      'SELECT d.id, d.person_id, d.document_type, d.title, d.document_date, d.report_date, d.hospital, '
      'd.hospital_id, h.name AS hospital_name, d.hospital_visit_id, d.extraction_source, d.extraction_engine, '
      '$catSql AS category '
      'FROM documents d LEFT JOIN hospitals h ON h.id = d.hospital_id '
      'WHERE $docWhere${category == null ? '' : ' AND $catSql = ?'}',
      variables: [...docVars, if (category != null) Variable.withString(category.name)],
      readsFrom: {_db.documents, _db.hospitals, _db.medicines},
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
          documentDate: r.readNullable<DateTime>('document_date'),
          reportDate: r.readNullable<DateTime>('report_date'),
        ),
        hospitalId: r.readNullable<int>('hospital_id'),
        hospitalName: r.readNullable<String>('hospital_name'),
        printedHospital: r.readNullable<String>('hospital'),
        hospitalVisitId: r.readNullable<int>('hospital_visit_id'),
        extractionSource: ExtractionSource.values.where((s) => s.name == source).firstOrNull,
        extractionEngine: ExtractionEngine.values.where((e) => e.name == engine).firstOrNull,
      ));
    }
    if (category == null || category == RecordCategory.appointments) {
      final (apWhere, apVars) = personClause(filter, 'a.person_id');
      final apRows = await _db.customSelect(
        'SELECT a.id, a.person_id, a.date, a.time, a.doctor, a.hospital, a.hospital_id, '
        'h.name AS hospital_name, a.hospital_visit_id '
        'FROM appointments a LEFT JOIN hospitals h ON h.id = a.hospital_id WHERE $apWhere',
        variables: apVars,
        readsFrom: {_db.appointments, _db.hospitals},
      ).get();
      for (final r in apRows) {
        final date = r.read<DateTime>('date');
        final doctor = r.readNullable<String>('doctor');
        final hospital = r.readNullable<String>('hospital');
        result.add(RecordEntry(
          source: RecordSource.appointment,
          id: r.read<int>('id'),
          personId: r.readNullable<int>('person_id'),
          category: RecordCategory.appointments,
          title: doctor ?? hospital ?? DocumentType.appointment.label,
          relevantDate: RelevantDate(_day(date), DateKind.appointmentDate),
          hospitalId: r.readNullable<int>('hospital_id'),
          hospitalName: r.readNullable<String>('hospital_name'),
          printedHospital: hospital,
          hospitalVisitId: r.readNullable<int>('hospital_visit_id'),
          appointmentTime: normalizeClockTime(r.readNullable<String>('time')),
        ));
      }
    }
    result.sort(compareEntries);
    return result;
  }

  /// Newest relevant date first, undated last; then documents before
  /// appointments, newest id first.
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
      'SELECT d.person_id AS person_id, $documentCategorySql AS category FROM documents d '
      "UNION ALL SELECT a.person_id AS person_id, '${RecordCategory.appointments.name}' AS category FROM appointments a"
      ') GROUP BY person_id, category',
      readsFrom: {_db.documents, _db.appointments, _db.medicines},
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
  Future<List<HospitalBucket>> hospitalsIn(PersonFilter filter, RecordCategory category) async {
    final counts = <int?, int>{};
    final names = <int, String>{};
    for (final e in await entries(filter, category: category)) {
      counts[e.hospitalId] = (counts[e.hospitalId] ?? 0) + 1;
      if (e.hospitalId != null) names[e.hospitalId!] = e.hospitalName ?? '';
    }
    final known = [
      for (final MapEntry(:key, :value) in counts.entries)
        if (key != null) HospitalBucket(hospitalId: key, name: names[key], recordCount: value),
    ]..sort((a, b) {
        final byName = a.name!.toLowerCase().compareTo(b.name!.toLowerCase());
        return byName != 0 ? byName : a.hospitalId!.compareTo(b.hospitalId!);
      });
    return [
      ...known,
      if (counts[null] case final n?) HospitalBucket(hospitalId: null, name: null, recordCount: n),
    ];
  }

  @override
  Future<List<DateGroup>> dateGroups(PersonFilter filter, RecordCategory category, HospitalRef hospital) async {
    final counts = <DateTime?, int>{};
    for (final e in await entries(filter, category: category)) {
      if (e.hospitalId != hospital.id) continue;
      counts[e.relevantDate.date] = (counts[e.relevantDate.date] ?? 0) + 1;
    }
    final dated = [
      for (final MapEntry(:key, :value) in counts.entries)
        if (key != null) DateGroup(date: key, recordCount: value),
    ]..sort((a, b) => b.date!.compareTo(a.date!));
    return [
      ...dated,
      if (counts[null] case final n?) DateGroup(date: null, recordCount: n),
    ];
  }

  @override
  Future<List<RecordEntry>> records(
    PersonFilter filter,
    RecordCategory category,
    HospitalRef hospital,
    DateTime? date,
  ) async {
    final day = date == null ? null : _day(date);
    return [
      for (final e in await entries(filter, category: category))
        if (e.hospitalId == hospital.id && e.relevantDate.date == day) e,
    ];
  }
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
