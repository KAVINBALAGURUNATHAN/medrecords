import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/app_logger.dart';
import '../domain/person.dart';
import '../domain/person_repository.dart';

class DriftPersonRepository implements PersonRepository {
  DriftPersonRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Person>> watchAll() {
    final query = _db.select(_db.people)
      ..orderBy([(p) => OrderingTerm.asc(p.createdAt), (p) => OrderingTerm.asc(p.id)]);
    return query.watch().map((rows) => [for (final r in rows) _toDomain(r)]);
  }

  @override
  Future<Person> add({required String name, String? relation}) async {
    final id = await _db.into(_db.people).insert(PeopleCompanion.insert(
          name: _requireName(name),
          relation: Value(_blankToNull(relation)),
        ));
    AppLogger.event('person_added');
    final row = await (_db.select(_db.people)..where((p) => p.id.equals(id))).getSingle();
    return _toDomain(row);
  }

  @override
  Future<void> rename(int id, {required String name, String? relation}) async {
    await (_db.update(_db.people)..where((p) => p.id.equals(id))).write(PeopleCompanion(
      name: Value(_requireName(name)),
      relation: Value(_blankToNull(relation)),
    ));
    AppLogger.event('person_renamed');
  }

  @override
  Future<void> delete(int id) async {
    await _db.transaction(() async {
      // ON DELETE SET NULL would do this too, but an explicit update lets
      // watchers of the documents table (the timeline) see the change.
      // Their hospital visits go with them (ON DELETE CASCADE); their
      // records stay, unassigned and in no visit.
      await (_db.update(_db.documents)..where((d) => d.personId.equals(id)))
          .write(const DocumentsCompanion(personId: Value(null), hospitalVisitId: Value(null)));
      await (_db.update(_db.appointments)..where((a) => a.personId.equals(id)))
          .write(const AppointmentsCompanion(personId: Value(null), hospitalVisitId: Value(null)));
      await (_db.delete(_db.hospitalVisits)..where((v) => v.personId.equals(id))).go();
      await (_db.update(_db.medicationPlans)..where((p) => p.personId.equals(id)))
          .write(const MedicationPlansCompanion(personId: Value(null)));
      await (_db.update(_db.reminders)..where((r) => r.personId.equals(id)))
          .write(const RemindersCompanion(personId: Value(null)));
      // Their emergency card goes with them (ON DELETE CASCADE would do it
      // too; the explicit delete notifies watchers of the card).
      await (_db.delete(_db.emergencyInfo)..where((e) => e.personId.equals(id))).go();
      await (_db.delete(_db.people)..where((p) => p.id.equals(id))).go();
    });
    AppLogger.event('person_deleted');
  }

  static Person _toDomain(PersonRow r) =>
      Person(id: r.id, name: r.name, relation: r.relation, createdAt: r.createdAt);

  static String _requireName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name', 'must not be blank');
    return trimmed;
  }

  static String? _blankToNull(String? s) {
    final trimmed = s?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
