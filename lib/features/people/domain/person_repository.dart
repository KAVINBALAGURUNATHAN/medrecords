import 'person.dart';
import 'person_name_key.dart';

/// Family members. Screens use only this interface, never Drift.
abstract interface class PersonRepository {
  /// All people in the order they were added. Emits again on every change.
  Stream<List<Person>> watchAll();

  /// Throws [DuplicatePersonNameException] when another family member has
  /// the same name ([personNameKey]); nothing is created then.
  Future<Person> add({required String name, String? relation});

  /// Throws [DuplicatePersonNameException] when the new name belongs to
  /// another family member. Keeping one's own name (even re-cased or
  /// re-spaced) is always allowed.
  Future<void> rename(int id, {required String name, String? relation});

  /// Family members who already shared a name before names had to be
  /// unique (v26), for the user to resolve. Read-only.
  Future<List<DuplicateNameGroup>> findDuplicateGroups();

  /// Removes the person. Their records are kept and become unassigned;
  /// their emergency card is deleted.
  Future<void> delete(int id);
}
