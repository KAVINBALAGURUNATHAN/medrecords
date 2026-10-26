import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';
import '../domain/person.dart';

/// Whose records the whole app is showing: everyone, one family member, or
/// records not assigned to anyone. One value for every tab (Today, Records,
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
      _value = PersonFilter.all;
    }
    // The stored choice is checked against the family once it is known
    // (now, if the list already arrived; else on the first [reconcile]).
    _startPending = true;
    final known = _known;
    if (known != null) {
      _apply(resolve(_value, known, atStart: true));
      _startPending = false;
    }
    notifyListeners();
  }

  /// Applies at once on every tab and is saved for the next start.
  Future<void> select(PersonFilter filter) async {
    if (filter == _value) return;
    _value = filter;
    notifyListeners();
    await _save();
  }

  /// The family as last seen by [reconcile] (null until then).
  List<Person>? _known;

  /// True from [load] until the stored choice was checked against the
  /// family (the first [reconcile] after it).
  bool _startPending = false;

  /// The one rule every tab follows for a stored or current choice:
  /// - a family member who no longer exists (removed, or the database was
  ///   reset, e.g. after reinstalling while the OS kept the preference)
  ///   becomes Everyone;
  /// - at start only ([atStart]): Unassigned with nobody in the family
  ///   becomes Everyone too (with no family members the two show the same
  ///   records, and a fresh install should open on Everyone, as Today's
  ///   Family card does). Chosen during the session, Unassigned stays.
  static PersonFilter resolve(PersonFilter value, List<Person> people, {bool atStart = false}) {
    final id = value.personId;
    if (id != null && !people.any((p) => p.id == id)) return PersonFilter.all;
    if (atStart && value.isUnassigned && people.isEmpty) return PersonFilter.all;
    return value;
  }

  /// Applies [resolve] with the current family: back to everyone when the
  /// active person was removed. Called centrally whenever the family list
  /// changes (main.dart) and by screens as a safety net. Safe to call
  /// while building: the value changes at once, listeners hear it after.
  void reconcile(Iterable<Person> people) {
    final list = people.toList(growable: false);
    _known = list;
    final atStart = _startPending;
    _startPending = false;
    if (!_apply(resolve(_value, list, atStart: atStart))) return;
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
