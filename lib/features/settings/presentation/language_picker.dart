import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../application/language_settings.dart';
import '../../../core/widgets/motion.dart';

/// "Language / மொழி — English": opens [showLanguagePicker]. The title is in
/// both languages so it can be found whichever language is on screen.
class LanguageTile extends StatelessWidget {
  const LanguageTile({super.key, required this.settings, this.card = true});

  final LanguageSettings settings;

  /// Wrapped in a Card (Settings); false for lists that bring their own.
  final bool card;

  @override
  Widget build(BuildContext context) {
    final tile = ListenableBuilder(
      listenable: settings,
      builder: (context, _) => ListTile(
        minTileHeight: 64,
        leading: const Icon(AppIcons.translate, color: AppColors.primary),
        title: Text(context.l10n.languageRowTitle, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(AppLanguages.nativeName(settings.locale)),
        trailing: const Icon(AppIcons.chevronRight),
        onTap: () => showLanguagePicker(context, settings),
      ),
    );
    return card ? Card(child: tile) : tile;
  }
}

/// English / தமிழ் (Tamil), each written in its own script. Applies at once.
Future<void> showLanguagePicker(BuildContext context, LanguageSettings settings) async {
  final picked = await showAppDialog<Locale>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(context.l10n.languageRowTitle),
      children: [
        for (final locale in AppLanguages.supported)
          _LanguageOption(locale: locale, selected: settings.locale.languageCode == locale.languageCode),
      ],
    ),
  );
  if (picked != null) await settings.setLocale(picked);
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({required this.locale, required this.selected});

  final Locale locale;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    // "தமிழ் (Tamil)" so the option is recognisable in English too.
    final label = locale.languageCode == 'ta' ? '${AppLanguages.nativeName(locale)} (Tamil)' : AppLanguages.nativeName(locale);
    return Semantics(
      selected: selected,
      button: true,
      child: ListTile(
        minTileHeight: 56,
        contentPadding: const EdgeInsets.symmetric(horizontal: 24),
        leading: Icon(
          selected ? AppIcons.radioButtonChecked : AppIcons.radioButtonUnchecked,
          color: selected ? AppColors.primary : AppColors.textSecondary,
        ),
        title: Text(label, style: Theme.of(context).textTheme.titleMedium),
        onTap: () => Navigator.of(context).pop(locale),
      ),
    );
  }
}

/// "English | தமிழ்" switch for the top of the first onboarding page.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key, required this.settings});

  final LanguageSettings settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => SegmentedButton<String>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          visualDensity: VisualDensity.compact,
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
        segments: [
          for (final locale in AppLanguages.supported)
            ButtonSegment(value: locale.languageCode, label: Text(AppLanguages.nativeName(locale))),
        ],
        selected: {settings.locale.languageCode},
        onSelectionChanged: (s) => settings.setLocale(Locale(s.first)),
      ),
    );
  }
}
