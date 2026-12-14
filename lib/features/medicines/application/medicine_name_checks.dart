import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/utils/app_clock.dart';
import '../domain/medicine_name_check.dart';

/// Where the online check of one name is.
enum NameCheckPhase { checking, done }

/// The online check of one name: still checking, or its answer (an error
/// or offline reads as [NameCheckResult.unknown]).
class NameCheckState {
  const NameCheckState.checking()
      : phase = NameCheckPhase.checking,
        result = null;
  const NameCheckState.done(NameCheckResult this.result) : phase = NameCheckPhase.done;

  final NameCheckPhase phase;
  final NameCheckResult? result;
}

/// Online checks of medicine names read by AI, kept in memory for this
/// session only (keyed by the normalized name; nothing is stored). Only
/// while [enabled] (cloud AI is on and agreed to); otherwise the feature is
/// silently absent. Names are never logged.
class MedicineNameChecks extends ChangeNotifier {
  MedicineNameChecks({
    required this.verifier,
    required this.isEnabled,
    this.retryAfter = const Duration(minutes: 1),
  });

  /// Names per request.
  static const batchSize = 20;

  /// Longer names are not sent (read as unclear).
  static const maxNameChars = 120;

  final MedicineNameVerifier verifier;

  /// Cloud AI is on and agreed to (checked on every use).
  final bool Function() isEnabled;

  /// A failed name is tried again after this long.
  final Duration retryAfter;

  final _results = <String, NameCheckResult>{};
  final _checking = <String>{};

  /// When a name's check last failed (it may be tried again after [retryAfter]).
  final _failedAt = <String, DateTime>{};

  bool get enabled {
    try {
      return isEnabled();
    } catch (_) {
      return false;
    }
  }

  /// The state of [name]'s check, or null when it is not being checked
  /// (feature off, or a blank name).
  NameCheckState? stateOf(String? name) {
    if (name == null || !enabled) return null;
    final key = normalizeMedicineName(name);
    if (key.isEmpty) return null;
    if (_results[key] case final r?) return NameCheckState.done(r);
    if (!_checking.contains(key) && _failedAt.containsKey(key)) return const NameCheckState.done(NameCheckResult.unknown);
    return const NameCheckState.checking();
  }

  /// Starts checking every name not yet known (in batches). Safe to call on
  /// every build: names already known or being checked are skipped.
  void request(Iterable<String?> names) {
    if (!enabled) return;
    final now = appNow();
    final todo = <String, String>{}; // key -> name as read
    for (final name in names) {
      if (name == null) continue;
      final key = normalizeMedicineName(name);
      if (key.isEmpty || _results.containsKey(key) || _checking.contains(key) || todo.containsKey(key)) continue;
      final failed = _failedAt[key];
      if (failed != null && now.difference(failed) < retryAfter) continue;
      // The service refuses a whole request with an over-long name.
      if (name.trim().length > maxNameChars) {
        _results[key] = NameCheckResult.unknown;
        continue;
      }
      todo[key] = name.trim();
    }
    if (todo.isEmpty) return;
    final entries = todo.entries.toList();
    for (var i = 0; i < entries.length; i += batchSize) {
      _run(entries.sublist(i, i + batchSize > entries.length ? entries.length : i + batchSize));
    }
  }

  Future<void> _run(List<MapEntry<String, String>> batch) async {
    _checking.addAll(batch.map((e) => e.key));
    try {
      final results = await verifier.verifyMedicineNames([for (final e in batch) e.value]);
      for (var i = 0; i < batch.length; i++) {
        final key = batch[i].key;
        if (i < results.length) {
          _results[key] = results[i];
          _failedAt.remove(key);
        } else {
          _failedAt[key] = appNow();
        }
      }
    } catch (e) {
      // AppLogger keeps only the error's type, never the names.
      AppLogger.error('medicine_name_check', e);
      final at = appNow();
      for (final entry in batch) {
        _failedAt[entry.key] = at;
      }
    } finally {
      _checking.removeAll(batch.map((e) => e.key));
      notifyListeners();
    }
  }
}
