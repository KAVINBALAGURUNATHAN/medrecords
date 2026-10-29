import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../documents/domain/document_repository.dart';
import '../domain/patient_identity.dart';
import '../domain/person.dart';
import '../domain/person_repository.dart';

/// Links Unassigned records to a family member once that member exists:
/// records imported before the person was added (or renamed) are matched by
/// their printed patient name only ([UnassignedOwnerMatcher]). Runs once at
/// start and whenever a member is added or renamed; runs never overlap and
/// are idempotent. The selected (active) person is never used.
class OwnerBackfill {
  OwnerBackfill({required UnassignedOwnerMatcher matcher, required PersonRepository people})
      : _matcher = matcher, // ignore: prefer_initializing_formals
        _people = people; // ignore: prefer_initializing_formals

  final UnassignedOwnerMatcher _matcher;
  final PersonRepository _people;

  StreamSubscription<List<Person>>? _sub;
  Future<void> _last = Future.value();

  /// Normalised names by person id, as of the last run.
  Map<int, String>? _seen;

  /// Records linked by runs not yet shown to the user (a screen shows them
  /// once and sets this back to empty).
  final ValueNotifier<List<OwnerSuggestion>> notice = ValueNotifier(const []);

  /// Starts watching the family; the first list (app start) runs at once.
  void start() {
    _sub ??= _people.watchAll().listen(_onPeople, onError: (Object e) => AppLogger.error('owner_backfill_watch', e));
  }

  void _onPeople(List<Person> people) {
    final names = {for (final p in people) p.id: normalizePersonName(p.name)};
    final previous = _seen;
    _seen = names;
    // Removing someone adds no member to match: nothing to do.
    if (previous != null && !names.entries.any((e) => previous[e.key] != e.value)) return;
    unawaited(run());
  }

  /// One backfill run, after any run already going. Returns what it linked.
  Future<List<OwnerSuggestion>> run() {
    final next = _last.then((_) => _matcher.linkUnassignedByPrintedName()).then((linked) {
      if (linked.isNotEmpty) notice.value = [...notice.value, ...linked];
      return linked;
    }, onError: (Object e) {
      AppLogger.error('owner_backfill', e);
      return const <OwnerSuggestion>[];
    });
    _last = next;
    return next;
  }

  /// Waits for the runs started so far (tests).
  Future<void> get idle => _last;

  Future<void> dispose() async {
    await _sub?.cancel();
    _sub = null;
    notice.dispose();
  }
}
