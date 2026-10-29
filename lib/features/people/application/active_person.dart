import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';
import '../domain/person.dart';

/// Whose records the whole app is showing: one family member, or records
/// not assigned to anyone. There is no "everyone" choice: [PersonFilter.all]
/// only means "not settled yet" (before the family is known, or a value
/// saved by an older version) and [resolve] turns it into the default. One value for every tab (Today, Records,
/// Visits, Medicines, Missed doses, Trends ...), and the default owner of
/// everything added while it is set. Kept with the other preferences in the
/// OS secure store, so the app opens on the same person next time.
class ActivePerson extends ChangeNotifier {
  ActivePerson(SecretStore this._store);

  /// Not saved anywhere (tests, or an app without settings storage).
  ActivePerson.inMemory() : _store = null;

  static const key = 'people.active';

  final SecretStore? _store;
  PersonFilter _value = PersonFilter.all;

  PersonFilter get value => _value;

  Future<void> load() async {
    final store = _store;
    if (store == null) return;
    try {
      _value = decode(await store.read(key));
    } catch (e) {
      AppLogger.error('active_person_load', e);
      _value = PersonFilter.all; // settled by the first [reconcile]
    }
    // The stored choice is checked against the family once it is known
    // (now, if the list already arrived; else on the first [reconcile]).
    final known = _known;
    if (known != null) _apply(resolve(_value, known));
    notifyListeners();
  }

  /// Applies at once on every tab and is saved for the next start.
  /// [PersonFilter.all] is not a choice and is ignored.
  Future<void> select(PersonFilter filter) async {
    if (filter == _value || filter.isAll) return;
    _value = filter;
    notifyListeners();
    await _save();
  }

  /// The family as last seen by [reconcile] (null until then).
  List<Person>? _known;

  /// The one rule every tab follows for a stored or current choice:
  /// - a family member who still exists stays chosen;
  /// - Unassigned stays chosen (the user picked it);
  /// - otherwise (the member was removed, nothing chosen yet, or the old
  ///   "Everyone" value): the first family member in the order they were
  ///   added, or Unassigned when there are no family members.
  /// Never based on any record's owner; never [PersonFilter.all].
  static PersonFilter resolve(PersonFilter value, List<Person> people) {
    final id = value.personId;
    if (id != null && people.any((p) => p.id == id)) return value;
    if (value.isUnassigned) return value;
    return people.isNotEmpty ? PersonFilter.person(people.first.id) : PersonFilter.unassigned;
  }

  /// Applies [resolve] with the current family: the default person when
  /// the active person was removed or none is settled yet (saved, so an
  /// old "Everyone" value is replaced). Called centrally whenever the family list
  /// changes (main.dart) and by screens as a safety net. Safe to call
  /// while building: the value changes at once, listeners hear it after.
  void reconcile(Iterable<Person> people) {
    final list = people.toList(growable: false);
    _known = list;
    if (!_apply(resolve(_value, list))) return;
    scheduleMicrotask(() {
      if (!_disposed) notifyListeners();
    });
  }

  /// Sets and saves [next]; false when nothing changed.
  bool _apply(PersonFilter next) {
    if (next == _value) return false;
    _value = next;
    unawaited(_save());
    return true;
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> _save() async {
    try {
      await _store?.write(key, encode(_value));
    } catch (e) {
      AppLogger.error('active_person_save', e);
    }
  }

  static String encode(PersonFilter f) => f.isAll
      ? 'all'
      : f.isUnassigned
      ? 'unassigned'
      : 'person:${f.personId}';

  static PersonFilter decode(String? s) {
    if (s == 'unassigned') return PersonFilter.unassigned;
    if (s != null && s.startsWith('person:')) {
      final id = int.tryParse(s.substring(7));
      if (id != null) return PersonFilter.person(id);
    }
    return PersonFilter.all;
  }
}
