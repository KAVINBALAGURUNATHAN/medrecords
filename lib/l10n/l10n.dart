import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// The app's languages: English (default) and Tamil. Strings live in
/// l10n_parts/<area>_en.arb / <area>_ta.arb (merged by tool/build_arb.dart).
abstract final class AppLanguages {
  static const english = Locale('en');
  static const tamil = Locale('ta');
  static const supported = [english, tamil];

  /// Each language's name in its own script, for the language picker.
  static String nativeName(Locale locale) => switch (locale.languageCode) {
        'ta' => 'தமிழ்',
        _ => 'English',
      };
}

/// Delegates for every MaterialApp: the app's own strings plus the
/// Material/Cupertino widget texts (date pickers, "Back" tooltips).
const appLocalizationsDelegates = <LocalizationsDelegate<Object>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

AppLocalizations? _current;

/// Strings for the language the user picked (English until the language
/// setting is loaded). For code without a BuildContext: notification texts,
/// domain sentences ("1 tablet in the morning…"), relative dates. Widgets
/// use [L10nContext.l10n].
AppLocalizations get currentL10n => _current ??= lookupAppLocalizations(AppLanguages.english);

/// The intl locale for dates ("28 September 2026" / Tamil month names).
String get currentLocaleName => currentL10n.localeName;

/// English strings, independent of the language setting (tests, logs).
AppLocalizations get englishL10n => lookupAppLocalizations(AppLanguages.english);

/// Switches [currentL10n] and the intl date locale. Called by
/// LanguageSettings when the language is loaded or changed.
void setCurrentLocale(Locale locale) {
  final supported = AppLanguages.supported.any((l) => l.languageCode == locale.languageCode);
  _current = lookupAppLocalizations(supported ? Locale(locale.languageCode) : AppLanguages.english);
}

/// Tamil (and English) month/day names for intl's DateFormat. Synchronous
/// in practice (the data is bundled); safe to call more than once.
Future<void> initAppDateFormatting() => Future.wait([
      initializeDateFormatting('en'),
      initializeDateFormatting('ta'),
    ]);

extension L10nContext on BuildContext {
  /// The strings for the current language. Falls back to English where no
  /// AppLocalizations delegate is installed (widget tests that pump a bare
  /// MaterialApp), so such tests keep seeing the English texts.
  AppLocalizations get l10n => AppLocalizations.of(this) ?? englishL10n;
}
