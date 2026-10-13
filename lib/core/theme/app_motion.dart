import 'package:flutter/widgets.dart';

/// Motion tokens. Every animation in the app uses one of these curves and
/// durations, so motion feels like one system: quick, calm, no bounce.
///
/// Rules (see docs/design_system.md):
/// * UI motion stays at or under 300ms; presses are 120ms.
/// * Things that appear ease **out** (fast start, gentle stop) so the
///   screen responds at once.
/// * With reduced motion (MediaQuery.disableAnimations) nothing moves;
///   only short fades remain.
abstract final class AppMotion {
  /// Enter and press: a strong ease-out (fast start, long soft landing).
  static const Curve enter = Cubic(0.23, 1, 0.32, 1);

  /// Exit: a plain ease-in-out, a little quicker than the entrance.
  static const Curve exit = Cubic(0.4, 0, 0.2, 1);

  /// Bottom sheets (drawer-like: quick, then settles).
  static const Curve sheet = Cubic(0.32, 0.72, 0, 1);

  /// Press feedback (scale down / back up).
  static const press = Duration(milliseconds: 120);

  /// Small state changes (Taken / Skipped, chips, expanding rows).
  static const small = Duration(milliseconds: 200);

  /// Pages and sheets.
  static const page = Duration(milliseconds: 250);

  /// Page transition in / out.
  static const pageIn = Duration(milliseconds: 220);
  static const pageOut = Duration(milliseconds: 180);

  /// Tab switches: a very short cross-fade.
  static const tab = Duration(milliseconds: 150);

  /// Distance (logical pixels) pages and list items rise while fading in.
  static const rise = 8.0;

  /// How far a pressed card or button shrinks.
  static const pressScale = 0.97;

  /// Bottom sheets: open with [sheet], close a little faster.
  static const sheetStyle = AnimationStyle(
    curve: sheet,
    duration: page,
    reverseCurve: exit,
    reverseDuration: Duration(milliseconds: 200),
  );

  /// Whether the user asked the system to reduce motion.
  static bool reduced(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}
