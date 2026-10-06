import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/widgets/states.dart';
import '../application/onboarding_settings.dart';
import 'onboarding_screen.dart';

enum _Stage { checking, onboarding, done }

/// Shows [OnboardingScreen] once, on the first launch, then [child].
/// People who already have records (an update from a version without
/// onboarding, or a restore) go straight to [child].
class OnboardingGate extends StatefulWidget {
  const OnboardingGate({super.key, required this.settings, required this.child});

  final OnboardingSettings settings;
  final Widget child;

  @override
  State<OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends State<OnboardingGate> {
  late _Stage _stage = widget.settings.done ? _Stage.done : _Stage.checking;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stage == _Stage.checking && !_started) {
      _started = true;
      _checkExistingRecords();
    }
  }

  Future<void> _checkExistingRecords() async {
    var hasRecords = false;
    try {
      hasRecords = (await AppScope.of(context).documents.watchSummaries().first).isNotEmpty;
    } catch (e) {
      AppLogger.error('onboarding_check', e);
    }
    if (hasRecords) await widget.settings.markDone();
    if (mounted) setState(() => _stage = hasRecords ? _Stage.done : _Stage.onboarding);
  }

  Future<void> _finish() async {
    await widget.settings.markDone();
    if (mounted) setState(() => _stage = _Stage.done);
  }

  @override
  Widget build(BuildContext context) => switch (_stage) {
        _Stage.done => widget.child,
        _Stage.checking => const Scaffold(body: LoadingState()),
        _Stage.onboarding => OnboardingScreen(onFinished: _finish),
      };
}
