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
    notifyListeners();
  }

  /// Applies at once on every tab and is saved for the next start.
  Future<void> select(PersonFilter filter) async {
    if (filter == _value) return;
    _value = filter;
    notifyListeners();
    await _save();
  }

  /// Back to everyone when the active person was removed. Safe to call
  /// while building: the value changes at once, listeners hear it after.
  void reconcile(Iterable<Person> people) {
    final id = _value.personId;
    if (id == null || people.any((p) => p.id == id)) return;
    _value = PersonFilter.all;
    scheduleMicrotask(() {
      if (!_disposed) notifyListeners();
    });
    unawaited(_save());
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
