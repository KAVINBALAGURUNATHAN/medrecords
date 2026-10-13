import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/scheduler.dart';

import '../theme/app_motion.dart';

/// Scales its child down a little (to 0.97) while a finger is on it, and
/// back on release: the tactile "press" of a physical button. Wrap tappable
/// cards and buttons; the child keeps handling the tap itself.
///
/// Nothing scales with reduced motion, and the press is released as soon as
/// the finger starts to scroll, so lists never wobble while scrolling.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.enabled = true});

  final Widget child;

  /// False for disabled buttons: no feedback for something that does nothing.
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;
  Offset? _down;

  void _set(bool pressed) {
    if (_pressed != pressed && mounted) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || AppMotion.reduced(context)) return widget.child;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) {
        _down = e.position;
        _set(true);
      },
      onPointerMove: (e) {
        // A scroll or drag, not a press.
        if (_down != null && (e.position - _down!).distance > kTouchSlop) _set(false);
      },
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _pressed ? AppMotion.pressScale : 1,
        duration: AppMotion.press,
        curve: AppMotion.enter,
        child: widget.child,
      ),
    );
  }
}

/// Marks a list whose items fade up once, staggered, when the list first
/// appears (see [StaggerItem]). Items built later (scrolling, new data,
/// rebuilds) appear at once: the entrance never replays and never blocks.
class StaggerScope extends StatefulWidget {
  const StaggerScope({super.key, required this.child});

  final Widget child;

  @override
  State<StaggerScope> createState() => _StaggerScopeState();
}

class _StaggerScopeState extends State<StaggerScope> {
  /// Becomes true after the frame in which the first items appeared.
  bool _closed = false;
  bool _closing = false;

  /// Whether an item mounting now belongs to the first appearance.
  bool claim() {
    if (_closed) return false;
    if (!_closing) {
      _closing = true;
      SchedulerBinding.instance.addPostFrameCallback((_) => _closed = true);
    }
    return true;
  }

  @override
  Widget build(BuildContext context) => _StaggerMarker(state: this, child: widget.child);
}

class _StaggerMarker extends InheritedWidget {
  const _StaggerMarker({required this.state, required super.child});

  final _StaggerScopeState state;

  @override
  bool updateShouldNotify(_StaggerMarker oldWidget) => false;
}

/// One item of a [StaggerScope] list: fades in while rising 8px, 200ms,
/// starting [index] x 40ms after the list appears. Only the first
/// [maxAnimated] items animate. With reduced motion it only fades, quickly.
class StaggerItem extends StatefulWidget {
  const StaggerItem({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  static const maxAnimated = 8;
  static const step = Duration(milliseconds: 40);

  @override
  State<StaggerItem> createState() => _StaggerItemState();
}

class _StaggerItemState extends State<StaggerItem> with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _curve;

  @override
  void initState() {
    super.initState();
    final scope = context.getInheritedWidgetOfExactType<_StaggerMarker>()?.state;
    if (scope == null || widget.index >= StaggerItem.maxAnimated || !scope.claim()) return;
    final delay = StaggerItem.step * widget.index;
    final total = delay + AppMotion.small;
    final c = AnimationController(vsync: this, duration: total);
    _controller = c;
    _curve = CurvedAnimation(
      parent: c,
      curve: Interval(delay.inMicroseconds / total.inMicroseconds, 1, curve: AppMotion.enter),
    );
    c.forward();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = _curve;
    if (curve == null) return widget.child;
    final fade = FadeTransition(opacity: curve, child: widget.child);
    if (AppMotion.reduced(context)) return fade;
    return AnimatedBuilder(
      animation: curve,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, AppMotion.rise * (1 - curve.value)),
        child: child,
      ),
      child: fade,
    );
  }
}

/// Cross-fades a status change (Taken / Skipped / Undo) with a 4px slide,
/// 180ms. With reduced motion: a short fade only.
class StatusSwitcher extends StatelessWidget {
  const StatusSwitcher({super.key, required this.child});

  final Widget child;

  static const duration = Duration(milliseconds: 180);

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    return AnimatedSwitcher(
      duration: reduced ? const Duration(milliseconds: 120) : duration,
      switchInCurve: AppMotion.enter,
      switchOutCurve: AppMotion.exit,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) {
        final fade = FadeTransition(opacity: animation, child: child);
        if (reduced) return fade;
        return SlideTransition(
          position: Tween(begin: const Offset(0, 0.12), end: Offset.zero).animate(animation),
          child: fade,
        );
      },
      child: child,
    );
  }
}

/// A small "done" pop: the child grows from 0.9 to 1.0 once when it first
/// appears (no overshoot, no bounce). Static with reduced motion.
class CheckPop extends StatelessWidget {
  const CheckPop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1),
      duration: AppMotion.small,
      curve: AppMotion.enter,
      builder: (context, s, child) => Transform.scale(scale: s, child: child),
      child: child,
    );
  }
}

/// Dialogs open by scaling up from 0.96 while fading in (200ms, ease-out)
/// and close with a quicker fade. With reduced motion they only fade.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
}) {
  final theme = Theme.of(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: theme.dialogTheme.barrierColor ?? Colors.black54,
    transitionDuration: AppMotion.small,
    useRootNavigator: useRootNavigator,
    pageBuilder: (context, _, _) => SafeArea(child: Builder(builder: builder)),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: AppMotion.enter, reverseCurve: AppMotion.exit);
      final fade = FadeTransition(opacity: curved, child: child);
      if (AppMotion.reduced(context)) return fade;
      return ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(curved), child: fade);
    },
  );
}
