import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';

/// Whether "Read handwriting with cloud AI" shows the consent sheet before
/// sending. Stored on this phone only (with the other app preferences in
/// the OS secure store). Default: always ask.
///
/// Even with [askEveryTime] false, nothing is sent unless the person taps
/// the "Read handwriting with cloud AI" button for that document.
class CloudConsentPreference {
  CloudConsentPreference(this._store);

  /// In memory only (tests, or no secure store): starts at "always ask".
  CloudConsentPreference.memory() : _store = null;

  static const key = 'cloud_ai.handwriting_consent';
  static const _dontAsk = 'dont_ask';
  static const _alwaysAsk = 'always_ask';

  final SecretStore? _store;
  bool _askEveryTime = true;
  bool _loaded = false;

  bool get askEveryTime => _askEveryTime;

  /// Reads the stored choice once. If it cannot be read, the sheet is shown
  /// (the safe default).
  Future<bool> load() async {
    if (_loaded || _store == null) return _askEveryTime;
    try {
      _askEveryTime = await _store.read(key) != _dontAsk;
    } catch (e) {
      AppLogger.error('cloud_consent_load', e);
      _askEveryTime = true;
    }
    _loaded = true;
    return _askEveryTime;
  }

  Future<void> setAskEveryTime(bool value) async {
    _askEveryTime = value;
    _loaded = true;
    try {
      await _store?.write(key, value ? _alwaysAsk : _dontAsk);
    } catch (e) {
      AppLogger.error('cloud_consent_save', e);
    }
  }
}
