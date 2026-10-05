import 'person.dart';

/// Family members. Screens use only this interface, never Drift.
abstract interface class PersonRepository {
  /// All people in the order they were added. Emits again on every change.
  Stream<List<Person>> watchAll();

  Future<Person> add({required String name, String? relation});

  Future<void> rename(int id, {required String name, String? relation});

  /// Removes the person. Their records are kept and become unassigned;
  /// their emergency card is deleted.
  Future<void> delete(int id);
}
