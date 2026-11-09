import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/app_logger.dart';
import '../domain/person.dart';
import '../domain/person_name_key.dart';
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

  /// The family member (other than [exceptId]) whose name has [key], if any.
  /// Older people may have a NULL name_key (shared a name before v26), so
  /// the key is computed from every name, not only from the column.
  Future<int?> _holderOf(String key, {int? exceptId}) async {
    final rows = await (_db.select(_db.people)..orderBy([(p) => OrderingTerm.asc(p.id)])).get();
    for (final r in rows) {
      if (r.id != exceptId && personNameKey(r.name) == key) return r.id;
    }
    return null;
  }

  /// The UNIQUE index on name_key is the final guard (two saves at the same
  /// moment): its violation becomes the same typed refusal.
  Future<T> _guard<T>(String key, Future<T> Function() write, {int? exceptId}) async {
    try {
      return await write();
    } catch (e) {
      if (!_isUniqueViolation(e)) rethrow;
      final holder = await _holderOf(key, exceptId: exceptId);
      throw DuplicatePersonNameException(holder ?? -1);
    }
  }

  static bool _isUniqueViolation(Object e) {
    final s = e.toString();
    return s.contains('UNIQUE constraint failed') && s.contains('name_key');
  }

  @override
  Future<Person> add({required String name, String? relation}) async {
    final clean = _requireName(name);
    final key = personNameKey(clean);
    final id = await _guard(
      key,
      () => _db.transaction(() async {
        final holder = await _holderOf(key);
        if (holder != null) throw DuplicatePersonNameException(holder);
        return _db.into(_db.people).insert(PeopleCompanion.insert(
              name: clean,
              relation: Value(_blankToNull(relation)),
              nameKey: Value(key),
            ));
      }),
    );
    AppLogger.event('person_added');
    final row = await (_db.select(_db.people)..where((p) => p.id.equals(id))).getSingle();
    return _toDomain(row);
  }

  @override
  Future<void> rename(int id, {required String name, String? relation}) async {
    final clean = _requireName(name);
    final key = personNameKey(clean);
    await _guard(
      key,
      () => _db.transaction(() async {
        final current = await (_db.select(_db.people)..where((p) => p.id.equals(id))).getSingleOrNull();
        if (current == null) return;
        final holder = await _holderOf(key, exceptId: id);
        final sameName = personNameKey(current.name) == key;
        // A different name that another family member has: refused.
        if (holder != null && !sameName) throw DuplicatePersonNameException(holder);
        // Keeping one's own name is always allowed. A person who already
        // shared it with someone before v26 keeps a NULL key (the other
        // holds it), so their other details can still be saved.
        await (_db.update(_db.people)..where((p) => p.id.equals(id))).write(PeopleCompanion(
          name: Value(clean),
          relation: Value(_blankToNull(relation)),
          nameKey: Value(holder == null ? key : null),
        ));
      }),
      exceptId: id,
    );
    AppLogger.event('person_renamed');
  }

  @override
  Future<List<DuplicateNameGroup>> findDuplicateGroups() async {
    final rows = await (_db.select(_db.people)..orderBy([(p) => OrderingTerm.asc(p.id)])).get();
    final byKey = <String, List<int>>{};
    for (final r in rows) {
      byKey.putIfAbsent(personNameKey(r.name), () => []).add(r.id);
    }
    return [
      for (final MapEntry(:key, :value) in byKey.entries)
        if (value.length > 1) DuplicateNameGroup(key, value),
    ];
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
