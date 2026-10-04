import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import '../application/app_lock_controller.dart';
import '../data/device_authenticator.dart';

/// Wraps the whole app (MaterialApp.builder), so the lock sits above every
/// route — including screens opened by an incoming share — and dialogs.
/// While locked, the app underneath is excluded from focus, semantics and
/// hit testing.
class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.controller, required this.child});

  final AppLockController controller;
  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: widget.controller.handleLifecycle);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, child) {
        final c = widget.controller;
        final hidden = c.obscured;
        return Stack(
          children: [
            ExcludeFocus(
              excluding: hidden,
              child: ExcludeSemantics(
                excluding: hidden,
                child: IgnorePointer(ignoring: hidden, child: child),
              ),
            ),
            if (c.locked)
              Positioned.fill(child: LockScreen(controller: c))
            else if (hidden)
              const Positioned.fill(child: _PrivacyCover()),
          ],
        );
      },
      child: widget.child,
    );
  }
}

class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.controller});

  final AppLockController controller;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String? _message;

  Future<void> _unlock() async {
    setState(() => _message = null);
    final result = await widget.controller.unlock();
    if (!mounted) return;
    setState(() {
      _message = switch (result) {
        DeviceAuthResult.success => null,
        DeviceAuthResult.failed => null,
        DeviceAuthResult.lockedOut => 'Too many attempts. Wait a moment, or unlock your phone first, then try again.',
        DeviceAuthResult.notAvailable =>
          'This phone no longer has a screen lock. Set a PIN, pattern or password in the phone’s settings to unlock.',
        DeviceAuthResult.error => 'Could not check your identity. Please try again.',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: AppColors.background,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: const BoxDecoration(color: AppColors.lightBlue, shape: BoxShape.circle),
                    child: const Icon(Icons.lock_outline, size: 48, color: AppColors.primary),
                  ),
                  const SizedBox(height: 24),
                  Semantics(
                    header: true,
                    child: Text(
                      'Medical Records is locked',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600, color: AppColors.navy),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Use your fingerprint, face, or phone PIN, pattern or password to open your records.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: PrimaryButton(
                      label: 'Unlock',
                      icon: Icons.lock_open_outlined,
                      loading: widget.controller.authenticating,
                      loadingLabel: 'Unlocking…',
                      onPressed: _unlock,
                    ),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _message!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.errorStrong),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Plain cover drawn while the app is inactive (iOS app switcher).
class _PrivacyCover extends StatelessWidget {
  const _PrivacyCover();

  @override
  Widget build(BuildContext context) => const ColoredBox(
        color: AppColors.background,
        child: Center(child: Icon(Icons.lock_outline, size: 48, color: AppColors.primary)),
      );
}
