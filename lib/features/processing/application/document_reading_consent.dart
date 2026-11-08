import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';
import '../../../core/utils/app_clock.dart';

/// The person's answer to "Read type and date with AI?" (file-only records),
/// asked once. Kept on this phone with the other preferences (OS secure
/// store). Until they agree nothing is sent; they can change it in Settings.
class DocumentReadingConsent extends ChangeNotifier {
  DocumentReadingConsent(this._store);

  /// In memory only (tests).
  DocumentReadingConsent.memory({bool? agreed}) : _store = null {
    _answer = agreed == null ? null : (agreed ? _agreedValue : _declinedValue);
  }

  /// Bump when the consent text changes in substance: people are asked again.
  static const consentVersion = 1;
  static const _key = 'document_reading.consent';
  static const _atKey = 'document_reading.consent_at';
  static const _agreedValue = 'agreed_v$consentVersion';
  static const _declinedValue = 'declined_v$consentVersion';

  final SecretStore? _store;
  String? _answer;

  bool get agreed => _answer == _agreedValue;
  bool get declined => _answer == _declinedValue;

  /// Not asked yet (or asked about an older consent text).
  bool get undecided => !agreed && !declined;

  /// Unreadable preferences: undecided (the question is shown again).
  Future<void> load() async {
    final store = _store;
    if (store == null) return;
    try {
      _answer = await store.read(_key);
    } catch (e) {
      AppLogger.error('document_reading_consent_load', e);
      _answer = null;
    }
    notifyListeners();
  }

  Future<void> agree() => _set(_agreedValue);

  Future<void> decline() => _set(_declinedValue);

  Future<void> _set(String value) async {
    _answer = value;
    notifyListeners();
    try {
      await _store?.write(_key, value);
      await _store?.write(_atKey, '${appNow().millisecondsSinceEpoch}');
    } catch (e) {
      AppLogger.error('document_reading_consent_save', e);
    }
  }
}
