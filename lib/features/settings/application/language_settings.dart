import 'package:flutter/widgets.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';
import '../../../l10n/l10n.dart';

/// The app's language: English (default) or Tamil. Kept with the other
/// preferences in the OS secure store. The phone's language is not
/// followed: the app starts in English until the user picks Tamil
/// (Settings, More, or the first onboarding page).
class LanguageSettings extends ChangeNotifier {
  LanguageSettings(this._store);

  static const key = 'app.language';

  final SecretStore _store;
  Locale _locale = AppLanguages.english;

  Locale get locale => _locale;

  bool get isTamil => _locale.languageCode == 'ta';

  Future<void> load() async {
    try {
      final code = await _store.read(key);
      _locale = _parse(code);
    } catch (e) {
      AppLogger.error('language_load', e);
      _locale = AppLanguages.english;
    }
    setCurrentLocale(_locale);
    notifyListeners();
  }

  /// Applies at once (the app rebuilds; reminders are rescheduled with the
  /// new texts by ReminderSync) and is saved for the next start.
  Future<void> setLocale(Locale locale) async {
    final next = _parse(locale.languageCode);
    if (next == _locale) return;
    _locale = next;
    setCurrentLocale(next);
    notifyListeners();
    try {
      await _store.write(key, next.languageCode);
    } catch (e) {
      AppLogger.error('language_save', e);
    }
  }

  static Locale _parse(String? code) =>
      AppLanguages.supported.firstWhere((l) => l.languageCode == code, orElse: () => AppLanguages.english);
}
