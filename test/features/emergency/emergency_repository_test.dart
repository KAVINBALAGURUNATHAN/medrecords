import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/features/emergency/data/drift_emergency_repository.dart';
import 'package:medrecords/features/emergency/domain/emergency_details.dart';
import 'package:medrecords/features/people/data/drift_person_repository.dart';

/// Synthetic data only.
void main() {
  late AppDatabase db;
  late DriftPersonRepository people;
  late DriftEmergencyRepository repo;
  late DateTime now;

  setUp(() {
    now = DateTime(2026, 10, 5, 9, 30);
    db = AppDatabase(NativeDatabase.memory());
    people = DriftPersonRepository(db);
    repo = DriftEmergencyRepository(db, clock: () => now);
  });

  tearDown(() => db.close());

  const full = EmergencyDetails(
    bloodGroup: BloodGroup.abNeg,
    allergies: '  Penicillin  ',
    conditions: 'Type 2 diabetes',
    implantsDevices: 'Pacemaker (synthetic)',
    contact1: EmergencyContact(name: 'Test Contact', phone: '+91 98765 43210', relation: 'Son'),
    contact2: EmergencyContact(name: '  ', phone: '0123'),
    doctorName: 'Dr Test',
    doctorPhone: '011-2345',
    notes: 'Synthetic note',
  );

  test('save inserts, reads back trimmed values and stamps the update time', () async {
    final p = await people.add(name: 'Test Person', relation: 'Me');
    await repo.save(p.id, full);

    final card = (await repo.watchAll().first)[p.id]!;
    expect(card.bloodGroup, BloodGroup.abNeg);
    expect(card.allergies, 'Penicillin');
    expect(card.conditions, 'Type 2 diabetes');
    expect(card.implantsDevices, 'Pacemaker (synthetic)');
    expect(card.contact1.title, 'Test Contact (Son)');
    expect(card.contact1.phone, '+91 98765 43210');
    expect(card.contact2.name, isNull);
    expect(card.contact2.phone, '0123');
    expect(card.doctorName, 'Dr Test');
    expect(card.doctorPhone, '011-2345');
    expect(card.notes, 'Synthetic note');
    expect(card.updatedAt, DateTime(2026, 10, 5, 9, 30));
    final raw = await db.customSelect('SELECT blood_group FROM emergency_info').getSingle();
    expect(raw.read<String>('blood_group'), 'AB-');
  });

  test('save again updates in place and clears emptied fields', () async {
    final p = await people.add(name: 'Test Person');
    await repo.save(p.id, full);
    now = DateTime(2026, 10, 6, 8);
    await repo.save(p.id, const EmergencyDetails(allergies: 'None known', notes: ''));

    final all = await repo.watchAll().first;
    expect(all.length, 1);
    final card = all[p.id]!;
    expect(card.allergies, 'None known');
    expect(card.bloodGroup, isNull);
    expect(card.notes, isNull);
    expect(card.contacts, isEmpty);
    expect(card.updatedAt, DateTime(2026, 10, 6, 8));
  });

  test('saving an all-empty card removes it; delete removes it', () async {
    final a = await people.add(name: 'A');
    final b = await people.add(name: 'B');
    await repo.save(a.id, full);
    await repo.save(b.id, full);
    await repo.save(a.id, const EmergencyDetails(allergies: '   '));
    expect((await repo.watchAll().first).keys, [b.id]);
    await repo.delete(b.id);
    expect(await repo.watchAll().first, isEmpty);
  });

  test('deleting a person deletes their card (repository and FK cascade)', () async {
    final a = await people.add(name: 'A');
    final b = await people.add(name: 'B');
    await repo.save(a.id, full);
    await repo.save(b.id, full);

    final emitted = <Set<int>>[];
    final sub = repo.watchAll().listen((m) => emitted.add(m.keys.toSet()));
    await pumpEventQueue();
    await people.delete(a.id);
    await pumpEventQueue();
    expect(emitted.last, {b.id});

    // Plain SQL delete: the ON DELETE CASCADE foreign key alone.
    await db.customStatement('DELETE FROM people WHERE id = ?', [b.id]);
    expect(await db.select(db.emergencyInfo).get(), isEmpty);
    await sub.cancel();
  });

  test('a card needs an existing person', () async {
    await expectLater(repo.save(999, full), throwsA(anything));
  });

  test('unknown blood group text is rejected by the table', () async {
    final p = await people.add(name: 'A');
    await expectLater(
      db.into(db.emergencyInfo).insert(EmergencyInfoCompanion.insert(
            personId: Value(p.id),
            bloodGroup: const Value('A positive'),
            updatedAt: now,
          )),
      throwsA(anything),
    );
  });
}
