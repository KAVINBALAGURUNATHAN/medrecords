import 'dart:async';
import 'dart:ui' show FrameTiming;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Opt-in frame statistics for measuring smoothness on a device:
/// `flutter build apk --profile --dart-define=FRAME_STATS=true`.
///
/// Off by default (a compile-time constant, so normal builds drop it).
/// Logs only timings, never any record data.
abstract final class FrameStats {
  static const enabled = bool.fromEnvironment('FRAME_STATS');

  static final _startup = Stopwatch();
  static final _build = <int>[];
  static final _raster = <int>[];
  static final _total = <int>[];
  static Timer? _flush;

  /// Call first thing in main().
  static void markMainStart() {
    if (enabled) _startup.start();
  }

  /// Logs the time since main() started, for startup phases.
  static void mark(String phase) {
    if (enabled) debugPrint('FRAME_STATS phase $phase at_ms=${_startup.elapsedMilliseconds}');
  }

  /// Call after runApp(): logs main() → first frame, then batches of
  /// frame timings after each burst of activity.
  static void start() {
    if (!enabled) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        debugPrint('FRAME_STATS first_frame_ms=${_startup.elapsedMilliseconds}');
      });
    });
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  static void _onTimings(List<FrameTiming> timings) {
    for (final t in timings) {
      _build.add(t.buildDuration.inMicroseconds);
      _raster.add(t.rasterDuration.inMicroseconds);
      _total.add(t.totalSpan.inMicroseconds);
    }
    _flush?.cancel();
    _flush = Timer(const Duration(milliseconds: 1500), _report);
  }

  static String _pct(List<int> values, double p) {
    final sorted = [...values]..sort();
    final i = ((sorted.length - 1) * p).round();
    return (sorted[i] / 1000).toStringAsFixed(1);
  }

  static void _report() {
    if (_total.isEmpty) return;
    // A frame is janky when build or raster alone misses the 16.7 ms budget.
    final janky = [
      for (var i = 0; i < _total.length; i++)
        if (_build[i] > 16667 || _raster[i] > 16667) i,
    ].length;
    debugPrint(
      'FRAME_STATS frames=${_total.length} janky=$janky '
      '(${(100 * janky / _total.length).toStringAsFixed(1)}%) '
      'build_p50=${_pct(_build, .5)} build_p90=${_pct(_build, .9)} build_p99=${_pct(_build, .99)} '
      'raster_p50=${_pct(_raster, .5)} raster_p90=${_pct(_raster, .9)} raster_p99=${_pct(_raster, .99)} '
      'build_max=${_pct(_build, 1)} raster_max=${_pct(_raster, 1)}',
    );
    _build.clear();
    _raster.clear();
    _total.clear();
  }
}
