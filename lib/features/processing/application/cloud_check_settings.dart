import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';
import '../../../core/utils/app_clock.dart';
import '../domain/page_verification.dart';

/// The person's agreement to the cloud check and the check's mode. Kept on
/// this phone with the other preferences (OS secure store).
///
/// There is no off switch: the cloud check is part of reading a document.
/// The agreement is asked once at setup (and once after the update for
/// people who already use the app), recording which consent text they
/// agreed to and when ([appNow]). The mode is a developer setting
/// (default [VerificationMode.balanced]).
class CloudCheckSettings extends ChangeNotifier {
  CloudCheckSettings(this._store);

  /// In memory only (tests).
  CloudCheckSettings.memory({bool agreed = false, VerificationMode mode = VerificationMode.balanced})
      : _store = null,
        _agreedVersion = agreed ? consentVersion : null {
    _mode = mode;
  }

  /// Bump when the consent text changes in substance: people are asked
  /// again.
  static const consentVersion = 1;

  static const _consentKey = 'cloud_check.consent_version';
  static const _consentAtKey = 'cloud_check.consent_at';
  static const _modeKey = 'cloud_check.mode';

  final SecretStore? _store;
  int? _agreedVersion;
  DateTime? _agreedAt;
  VerificationMode _mode = VerificationMode.balanced;

  /// Agreed to the current consent text.
  bool get agreed => (_agreedVersion ?? 0) >= consentVersion;
  DateTime? get agreedAt => _agreedAt;
  VerificationMode get mode => _mode;

  /// Unreadable preferences: not agreed (the sheet is shown), Balanced.
  Future<void> load() async {
    final store = _store;
    if (store == null) return;
    try {
      _agreedVersion = int.tryParse(await store.read(_consentKey) ?? '');
      final at = int.tryParse(await store.read(_consentAtKey) ?? '');
      _agreedAt = at == null ? null : DateTime.fromMillisecondsSinceEpoch(at);
      _mode = VerificationMode.fromDb(await store.read(_modeKey));
    } catch (e) {
      AppLogger.error('cloud_check_settings_load', e);
      _agreedVersion = null;
      _mode = VerificationMode.balanced;
    }
    notifyListeners();
  }

  /// "Agree and continue".
  Future<void> agree() async {
    _agreedVersion = consentVersion;
    _agreedAt = appNow();
    notifyListeners();
    try {
      await _store?.write(_consentKey, '$consentVersion');
      await _store?.write(_consentAtKey, '${_agreedAt!.millisecondsSinceEpoch}');
    } catch (e) {
      AppLogger.error('cloud_check_consent_save', e);
    }
  }

  Future<void> setMode(VerificationMode mode) async {
    _mode = mode;
    notifyListeners();
    try {
      await _store?.write(_modeKey, mode.dbValue);
    } catch (e) {
      AppLogger.error('cloud_check_mode_save', e);
    }
  }
}
