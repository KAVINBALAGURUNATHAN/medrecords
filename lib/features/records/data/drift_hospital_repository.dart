import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/utils/app_clock.dart';
import '../domain/hospital.dart';
import '../domain/hospital_name.dart';

/// [HospitalRepository] on the app's database.
class DriftHospitalRepository implements HospitalRepository {
  DriftHospitalRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Hospital>> watchAll() => (_db.select(_db.hospitals)
        ..orderBy([(h) => OrderingTerm.asc(h.name.collate(Collate.noCase)), (h) => OrderingTerm.asc(h.id)]))
      .watch()
      .map((rows) => rows.map(hospitalFromRow).toList());

  @override
  Future<Hospital?> findById(int id) async {
    final row = await (_db.select(_db.hospitals)..where((h) => h.id.equals(id))).getSingleOrNull();
    return row == null ? null : hospitalFromRow(row);
  }

  @override
  Future<Hospital> findOrCreate(String name, {String? location}) async {
    final id = await hospitalIdForName(_db, name, location: location);
    if (id == null) throw ArgumentError.value(name, 'name', 'must not be blank');
    return (await findById(id))!;
  }

  @override
  Future<List<HospitalSuggestion>> similar(String name) async {
    final key = hospitalMatchKey(name);
    if (key.isEmpty) return const [];
    final rows = await _db.select(_db.hospitals).get();
    final found = [
      for (final r in rows)
        if (r.matchKey == key || keysSimilar(r.matchKey, key))
          HospitalSuggestion(hospitalFromRow(r), editDistance(r.matchKey, key)),
    ]..sort((a, b) {
        final d = a.distance.compareTo(b.distance);
        return d != 0 ? d : a.hospital.name.toLowerCase().compareTo(b.hospital.name.toLowerCase());
      });
    return found;
  }

  @override
  Future<Hospital> edit(int id, {required String name, String? location}) async {
    final trimmed = name.trim();
    final key = hospitalMatchKey(trimmed);
    if (key.isEmpty) throw ArgumentError.value(name, 'name', 'must not be blank');
    await _db.transaction(() async {
      final other = await (_db.select(_db.hospitals)..where((h) => h.matchKey.equals(key) & h.id.equals(id).not()))
          .getSingleOrNull();
      if (other != null) throw HospitalNameConflictException(other.id);
      await (_db.update(_db.hospitals)..where((h) => h.id.equals(id))).write(HospitalsCompanion(
        name: Value(_clip(trimmed)),
        matchKey: Value(key),
        location: Value(_blankToNull(location)),
        updatedAt: Value(appNow()),
      ));
    });
    AppLogger.event('hospital_edited');
    return (await findById(id))!;
  }

  @override
  Future<void> merge(List<int> sourceIds, int targetId) async {
    final sources = sourceIds.where((s) => s != targetId).toSet().toList();
    if (sources.isEmpty) return;
    await _db.transaction(() async {
      final target = await (_db.select(_db.hospitals)..where((h) => h.id.equals(targetId))).getSingleOrNull();
      if (target == null) throw ArgumentError.value(targetId, 'targetId', 'no such hospital');
      await (_db.update(_db.documents)..where((d) => d.hospitalId.isIn(sources)))
          .write(DocumentsCompanion(hospitalId: Value(targetId)));
      await (_db.update(_db.appointments)..where((a) => a.hospitalId.isIn(sources)))
          .write(AppointmentsCompanion(hospitalId: Value(targetId)));
      await (_db.update(_db.hospitalVisits)..where((v) => v.hospitalId.isIn(sources)))
          .write(HospitalVisitsCompanion(hospitalId: Value(targetId)));
      if (target.location == null) {
        final located = await (_db.select(_db.hospitals)
              ..where((h) => h.id.isIn(sources) & h.location.isNotNull())
              ..orderBy([(h) => OrderingTerm.asc(h.id)])
              ..limit(1))
            .getSingleOrNull();
        if (located != null) {
          await (_db.update(_db.hospitals)..where((h) => h.id.equals(targetId)))
              .write(HospitalsCompanion(location: Value(located.location), updatedAt: Value(appNow())));
        }
      }
      await (_db.delete(_db.hospitals)..where((h) => h.id.isIn(sources))).go();
    });
    AppLogger.event('hospitals_merged');
  }

  @override
  Future<void> delete(int id) async {
    await _db.transaction(() async {
      // ON DELETE SET NULL does this too; explicit updates notify watchers.
      await (_db.update(_db.documents)..where((d) => d.hospitalId.equals(id)))
          .write(const DocumentsCompanion(hospitalId: Value(null)));
      await (_db.update(_db.appointments)..where((a) => a.hospitalId.equals(id)))
          .write(const AppointmentsCompanion(hospitalId: Value(null)));
      await (_db.update(_db.hospitalVisits)..where((v) => v.hospitalId.equals(id)))
          .write(const HospitalVisitsCompanion(hospitalId: Value(null)));
      await (_db.delete(_db.hospitals)..where((h) => h.id.equals(id))).go();
    });
    AppLogger.event('hospital_deleted');
  }

  static String? _blankToNull(String? s) {
    final t = s?.trim();
    return t == null || t.isEmpty ? null : t;
  }
}

Hospital hospitalFromRow(HospitalRow r) => Hospital(
      id: r.id,
      name: r.name,
      location: r.location,
      matchKey: r.matchKey,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    );

String _clip(String name) => name.length > 200 ? name.substring(0, 200) : name;

/// Id of the hospital for a printed / typed [name] (same match key), a new
/// hospital when there is none. Null for a blank name. Used by every save
/// path (documents, appointments) so records are filed the same way; the
/// record keeps its text as entered.
Future<int?> hospitalIdForName(AppDatabase db, String? name, {String? location}) async {
  final trimmed = name?.trim() ?? '';
  final key = hospitalMatchKey(trimmed);
  if (key.isEmpty) return null;
  return db.transaction(() async {
    final existing = await (db.select(db.hospitals)..where((h) => h.matchKey.equals(key))).getSingleOrNull();
    if (existing != null) return existing.id;
    final loc = location?.trim();
    final now = appNow();
    return db.into(db.hospitals).insert(HospitalsCompanion.insert(
          name: _clip(trimmed),
          matchKey: key,
          location: Value(loc == null || loc.isEmpty ? null : loc),
          createdAt: Value(now),
          updatedAt: Value(now),
        ));
  });
}

/// The hospital a save path files a record under: [chosenId] when the
/// user picked a hospital (and it still exists), otherwise the hospital
/// matched from the printed / typed [name] (see [hospitalIdForName]).
Future<int?> chosenOrMatchedHospitalId(AppDatabase db, int? chosenId, String? name, {String? location}) async {
  if (chosenId != null) {
    final exists = await (db.select(db.hospitals)..where((h) => h.id.equals(chosenId))).getSingleOrNull();
    if (exists != null) return chosenId;
  }
  return hospitalIdForName(db, name, location: location);
}
