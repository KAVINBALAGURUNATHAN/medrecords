import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/features/people/data/drift_person_repository.dart';
import 'package:medrecords/features/people/domain/person_name_key.dart';

/// Family-member names are unique after [personNameKey] (v26). Synthetic
/// names only.
void main() {
  group('personNameKey', () {
    test('trims, collapses whitespace and ignores case', () {
      expect(personNameKey('Kavin'), personNameKey('kavin'));
      expect(personNameKey('Kavin'), personNameKey(' Kavin '));
      expect(personNameKey('Kavin Balagurunathan'), personNameKey('Kavin  Balagurunathan'));
      expect(personNameKey('\tAsha\n Kumar '), 'asha kumar');
      // Different names stay different; punctuation and Tamil kept as typed.
      expect(personNameKey('Asha Kumar'), isNot(personNameKey('Asha Kumari')));
      expect(personNameKey('ஆஷா  குமார்'), 'ஆஷா குமார்');
    });
  });

  group('DriftPersonRepository', () {
    late AppDatabase db;
    late DriftPersonRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = DriftPersonRepository(db);
    });
    tearDown(() => db.close());

    Future<int> count() async => (await db.select(db.people).get()).length;

    for (final (label, second) in [
      ('exact', 'Asha Kumar'),
      ('upper/lower case', 'ASHA kumar'),
      ('leading/trailing spaces', '  Asha Kumar  '),
      ('several spaces', 'Asha    Kumar'),
    ]) {
      test('a duplicate name is refused ($label); nothing is created', () async {
        final first = await repo.add(name: 'Asha Kumar', relation: 'Mother');
        await expectLater(
          repo.add(name: second),
          throwsA(isA<DuplicatePersonNameException>().having((e) => e.existingPersonId, 'existing', first.id)),
        );
        expect(await count(), 1);
      });
    }

    test('renaming to another member\'s name is refused; nothing changes', () async {
      final asha = await repo.add(name: 'Asha Kumar');
      final ravi = await repo.add(name: 'Ravi Kumar');
      await expectLater(
        repo.rename(ravi.id, name: ' asha  KUMAR'),
        throwsA(isA<DuplicatePersonNameException>().having((e) => e.existingPersonId, 'existing', asha.id)),
      );
      final r = await (db.select(db.people)..where((p) => p.id.equals(ravi.id))).getSingle();
      expect((r.name, r.nameKey), ('Ravi Kumar', 'ravi kumar'));
    });

    test('keeping one\'s own name (unchanged, re-cased or re-spaced) is allowed', () async {
      final asha = await repo.add(name: 'Asha Kumar', relation: 'Mother');
      await repo.rename(asha.id, name: 'Asha Kumar', relation: 'Amma');
      await repo.rename(asha.id, name: 'ASHA  kumar', relation: 'Amma');
      final r = await db.select(db.people).getSingle();
      expect((r.name, r.relation, r.nameKey), ('ASHA  kumar', 'Amma', 'asha kumar'));
    });

    test('two people with the same name added at the same moment: exactly one is created', () async {
      final results = await Future.wait([
        repo.add(name: 'Asha Kumar').then<Object>((p) => p).catchError((Object e) => e),
        repo.add(name: 'asha kumar').then<Object>((p) => p).catchError((Object e) => e),
      ]);
      expect(results.whereType<DuplicatePersonNameException>(), hasLength(1));
      expect(await count(), 1);
    });

    test('the unique index refuses a second key even when written directly', () async {
      await repo.add(name: 'Asha Kumar');
      await expectLater(
        db.into(db.people).insert(PeopleCompanion.insert(name: 'Other', nameKey: const Value('asha kumar'))),
        throwsA(anything),
      );
    });

    test('duplicates from before v26 are kept, still block a new member, and can keep their own name', () async {
      // As the migration leaves them: the oldest holds the key, the later NULL.
      await db.customStatement("INSERT INTO people (id, name, name_key) VALUES (1, 'Asha Kumar', 'asha kumar')");
      await db.customStatement("INSERT INTO people (id, name, name_key) VALUES (2, 'asha  kumar', NULL)");
      await expectLater(repo.add(name: 'Asha Kumar'), throwsA(isA<DuplicatePersonNameException>()));
      // The later one can save other details without renaming; no key taken.
      await repo.rename(2, name: 'asha  kumar', relation: 'Aunt');
      final two = await (db.select(db.people)..where((p) => p.id.equals(2))).getSingle();
      expect((two.name, two.relation, two.nameKey), ('asha  kumar', 'Aunt', null));
      // Reported for the user; nothing merged.
      final groups = await repo.findDuplicateGroups();
      expect(groups.single.personIds, [1, 2]);
      // Renamed to a free name: no longer a duplicate, and holds its own key.
      await repo.rename(2, name: 'Asha K', relation: 'Aunt');
      expect(await repo.findDuplicateGroups(), isEmpty);
      final renamed = await (db.select(db.people)..where((p) => p.id.equals(2))).getSingle();
      expect(renamed.nameKey, 'asha k');
    });
  });
}
