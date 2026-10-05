import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';

/// Whether the first-launch introduction has been seen. Kept with the other
/// app preferences (app lock, reminders) in the OS secure store; the value
/// itself is not sensitive.
class OnboardingSettings {
  OnboardingSettings(this._store);

  static const doneKey = 'onboarding.done';

  final SecretStore _store;
  bool _done = false;

  bool get done => _done;

  /// If the preference cannot be read, onboarding is treated as done: it is
  /// only an introduction and must never stand between people and their
  /// records, nor appear on every launch.
  Future<void> load() async {
    try {
      _done = await _store.read(doneKey) == 'true';
    } catch (e) {
      AppLogger.error('onboarding_load', e);
      _done = true;
    }
  }

  Future<void> markDone() async {
    _done = true;
    try {
      await _store.write(doneKey, 'true');
    } catch (e) {
      AppLogger.error('onboarding_save', e);
    }
  }
}
