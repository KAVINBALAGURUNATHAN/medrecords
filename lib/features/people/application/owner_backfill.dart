import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';
import '../../documents/domain/document_repository.dart';
import '../domain/patient_identity.dart';
import '../domain/person.dart';
import '../domain/person_repository.dart';

/// Suggests a family member for Unassigned records once that member exists:
/// records imported before the person was added (or renamed) whose printed
/// patient name matches exactly one member ([UnassignedOwnerMatcher]).
/// Nothing is linked automatically: each suggestion waits for the user to
/// confirm it ([confirm]) or keep the record Unassigned ([dismiss]).
/// Recomputed at start, whenever a member is added or renamed, and on
/// [run]; runs never overlap. The selected (active) person is never used.
class OwnerBackfill {
  OwnerBackfill({required UnassignedOwnerMatcher matcher, required PersonRepository people, SecretStore? store})
      : _matcher = matcher, // ignore: prefer_initializing_formals
        _people = people, // ignore: prefer_initializing_formals
        _store = store; // ignore: prefer_initializing_formals

  /// Suggestions the user kept Unassigned ([OwnerSuggestion.key], comma
  /// separated), so they are not offered again.
  static const dismissedKey = 'owner_suggestions_dismissed';

  final UnassignedOwnerMatcher _matcher;
  final PersonRepository _people;
  final SecretStore? _store;

  StreamSubscription<List<Person>>? _sub;
  Future<void> _last = Future.value();

  /// Normalised names by person id, as of the last run.
  Map<int, String>? _seen;

  Set<String>? _dismissed;

  /// Unassigned records that may belong to a member, not yet confirmed or
  /// dismissed. Never changes a record by itself.
  final ValueNotifier<List<OwnerSuggestion>> suggestions = ValueNotifier(const []);

  /// Starts watching the family; the first list (app start) runs at once.
  void start() {
    _sub ??= _people.watchAll().listen(_onPeople, onError: (Object e) => AppLogger.error('owner_backfill_watch', e));
  }

  void _onPeople(List<Person> people) {
    final names = {for (final p in people) p.id: normalizePersonName(p.name)};
    final previous = _seen;
    _seen = names;
    if (previous != null && names.length == previous.length && !names.entries.any((e) => previous[e.key] != e.value)) {
      return;
    }
    unawaited(run());
  }

  Future<Set<String>> _loadDismissed() async {
    if (_dismissed case final d?) return d;
    var raw = '';
    try {
      raw = await _store?.read(dismissedKey) ?? '';
    } catch (e) {
      AppLogger.error('owner_suggestions_read', e);
    }
    return _dismissed = {for (final k in raw.split(',')) if (k.isNotEmpty) k};
  }

  /// Recomputes [suggestions], after any run already going.
  Future<List<OwnerSuggestion>> run() {
    final next = _last.then((_) async {
      final dismissed = await _loadDismissed();
      final found = await _matcher.suggestOwnersForUnassigned();
      final open = [for (final s in found) if (!dismissed.contains(s.key)) s];
      suggestions.value = open;
      return open;
    }).catchError((Object e) {
      AppLogger.error('owner_backfill', e);
      return const <OwnerSuggestion>[];
    });
    _last = next;
    return next;
  }

  void _drop(OwnerSuggestion s) =>
      suggestions.value = [for (final x in suggestions.value) if (x.key != s.key) x];

  /// The user confirmed [s]: the record is assigned to the member (verified
  /// match). False when it could not be (assigned meanwhile, renamed).
  Future<bool> confirm(OwnerSuggestion s) async {
    var done = false;
    try {
      done = await _matcher.confirmSuggestion(s);
    } catch (e) {
      AppLogger.error('owner_suggestion_confirm', e);
    }
    _drop(s);
    return done;
  }

  /// "Keep unassigned": the record stays as it is and [s] is not offered
  /// again (remembered in the secure store; this session if that fails).
  Future<void> dismiss(OwnerSuggestion s) async {
    final dismissed = await _loadDismissed();
    dismissed.add(s.key);
    _drop(s);
    try {
      await _store?.write(dismissedKey, dismissed.join(','));
    } catch (e) {
      AppLogger.error('owner_suggestions_write', e);
    }
  }

  /// Waits for the runs started so far (tests).
  Future<void> get idle => _last;

  Future<void> dispose() async {
    await _sub?.cancel();
    _sub = null;
    suggestions.dispose();
  }
}
