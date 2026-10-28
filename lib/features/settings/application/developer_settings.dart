import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';

/// Hidden developer options (off by default): turned on or off by tapping
/// the version row in Settings → About [tapsToToggle] times. When on, the
/// review and record screens offer "Show read text" (the raw text the app
/// read from a document) so extraction rules can be checked against real
/// layouts. Kept with the other preferences in the OS secure store.
class DeveloperSettings extends ChangeNotifier {
  DeveloperSettings(this._store);

  static const key = 'developer.enabled';
  static const tapsToToggle = 7;

  final SecretStore _store;
  bool _enabled = false;

  bool get enabled => _enabled;

  /// Unreadable preference: developer options stay off.
  Future<void> load() async {
    try {
      _enabled = await _store.read(key) == 'true';
    } catch (e) {
      AppLogger.error('developer_load', e);
      _enabled = false;
    }
    notifyListeners();
  }

  /// Flips the setting, saves it and returns the new value.
  Future<bool> toggle() async {
    _enabled = !_enabled;
    notifyListeners();
    try {
      await _store.write(key, _enabled ? 'true' : 'false');
    } catch (e) {
      AppLogger.error('developer_save', e);
    }
    return _enabled;
  }
}
