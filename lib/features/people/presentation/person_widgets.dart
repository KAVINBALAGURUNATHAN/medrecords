import 'package:flutter/material.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/option_chip.dart';
import '../domain/patient_identity.dart';
import '../domain/person.dart';
import '../domain/person_repository.dart';
import '../../../l10n/l10n.dart';
import '../../../core/widgets/motion.dart';

/// Label for a filter chip / picker entry. [allLabel] defaults to "All".
String personFilterLabel(PersonFilter filter, List<Person> people, {String? allLabel, AppLocalizations? l10n}) {
  final l = l10n ?? currentL10n;
  if (filter.isAll) return allLabel ?? l.peopleAll;
  if (filter.isUnassigned) return l.peopleUnassigned;
  return people.where((p) => p.id == filter.personId).firstOrNull?.name ?? l.peopleUnknown;
}

/// A horizontally scrolling row of chips: All, each person, Unassigned,
/// and "Add person". Chips keep their natural height, so large text never
/// clips them.
class PersonSwitcher extends StatelessWidget {
  const PersonSwitcher({
    super.key,
    required this.people,
    required this.selected,
    required this.onSelected,
    this.onAdd,
    this.onManage,
    this.includeAll = true,
    this.leading,
    this.allLabel,
  });

  final List<Person> people;
  final PersonFilter selected;
  final ValueChanged<PersonFilter> onSelected;
  final VoidCallback? onAdd;
  final VoidCallback? onManage;
  final bool includeAll;

  /// Label of the "everyone" chip ("All" when null).
  final String? allLabel;

  /// Shown first in the row (e.g. the Emergency card button).
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final options = [
      if (includeAll) PersonFilter.all,
      for (final p in people) PersonFilter.person(p.id),
      PersonFilter.unassigned,
    ];
    return Semantics(
      container: true,
      label: l.peopleFamilyMember,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
        child: Row(
          children: [
            if (leading != null) Padding(padding: const EdgeInsets.only(right: 8), child: leading),
            for (final option in options)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: OptionChip(
                  label: personFilterLabel(option, people, allLabel: allLabel, l10n: l),
                  icon: option.isAll
                      ? AppIcons.groups
                      : option.isUnassigned
                      ? AppIcons.help
                      : AppIcons.person,
                  selected: option == selected,
                  onSelected: () => onSelected(option),
                ),
              ),
            if (onAdd != null)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ActionChip(
                  avatar: const Icon(AppIcons.add, size: 18, color: AppColors.primary),
                  label: Text(l.peopleAddPerson),
                  tooltip: l.peopleAddTooltip,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onPressed: onAdd,
                ),
              ),
            if (onManage != null && people.isNotEmpty)
              ActionChip(
                avatar: const Icon(AppIcons.edit, size: 18, color: AppColors.primary),
                label: Text(l.peopleEditPeople),
                tooltip: l.peopleEditTooltip,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onPressed: onManage,
              ),
          ],
        ),
      ),
    );
  }
}

/// Quick picks in the app's language; the label the user taps is what is
/// stored (any other relation can be typed).
List<String> _relationSuggestions(AppLocalizations l) => [
      l.relationMe, l.relationMother, l.relationFather, l.relationGrandmother, l.relationGrandfather, //
      l.relationSpouse, l.relationSon, l.relationDaughter, l.relationBrother, l.relationSister,
    ];

/// Asks for a name and optional relation. Returns null when cancelled.
Future<({String name, String? relation})?> showPersonDialog(BuildContext context, {Person? existing}) {
  return showAppDialog<({String name, String? relation})>(
    context: context,
    builder: (_) => _PersonDialog(existing: existing),
  );
}

class _PersonDialog extends StatefulWidget {
  const _PersonDialog({this.existing});

  final Person? existing;

  @override
  State<_PersonDialog> createState() => _PersonDialogState();
}

class _PersonDialogState extends State<_PersonDialog> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _relation = TextEditingController(text: widget.existing?.relation);
  bool _showError = false;

  @override
  void dispose() {
    _name.dispose();
    _relation.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _showError = true);
      return;
    }
    final relation = _relation.text.trim();
    Navigator.pop(context, (name: name, relation: relation.isEmpty ? null : relation));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(widget.existing == null ? l.peopleAddTitle : l.peopleEditTitle),
      content: SingleChildScrollView(
        // Room above the first field so its floating label is not cut off.
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              maxLength: 100,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l.peopleName, errorText: _showError ? l.peopleEnterName : null),
              onChanged: (_) {
                if (_showError) setState(() => _showError = false);
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _relation,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l.peopleRelationOptional, hintText: l.peopleRelationHint),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final r in _relationSuggestions(l))
                  ActionChip(
                    label: Text(r),
                    tooltip: l.peopleRelationTooltip(r),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onPressed: () => setState(() => _relation.text = r),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
          onPressed: _submit,
          child: Text(l.save),
        ),
      ],
    );
  }
}

/// Adds a person through [repository]; returns them, or null if cancelled
/// or saving failed (the user sees a message).
Future<Person?> addPersonFlow(BuildContext context, PersonRepository repository) async {
  final messenger = ScaffoldMessenger.of(context);
  final failed = context.l10n.peopleAddFailed;
  final input = await showPersonDialog(context);
  if (input == null) return null;
  try {
    return await repository.add(name: input.name, relation: input.relation);
  } catch (e) {
    AppLogger.error('person_add', e);
    messenger.showSnackBar(SnackBar(content: Text(failed)));
    return null;
  }
}

/// Lists people with Rename / Remove buttons.
Future<void> showManagePeopleSheet(BuildContext context, {required PersonRepository repository}) {
  return showModalBottomSheet<void>(sheetAnimationStyle: AppMotion.sheetStyle, 
    context: context,
    isScrollControlled: true,
    builder: (context) => StreamBuilder<List<Person>>(
      stream: repository.watchAll(),
      builder: (context, snapshot) {
        final people = snapshot.data ?? const <Person>[];
        final theme = Theme.of(context);
        final l = context.l10n;
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Semantics(header: true, child: Text(l.peopleFamilyMembers, style: theme.textTheme.titleLarge)),
              const SizedBox(height: 4),
              Text(
                l.peopleRemovingNote,
                style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              for (final p in people)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(AppIcons.person, color: AppColors.primary),
                      const SizedBox(width: 12),
                      Expanded(child: Text(p.displayName, style: theme.textTheme.bodyLarge)),
                      IconButton(
                        tooltip: l.peopleRename(p.name),
                        color: AppColors.primary,
                        icon: const Icon(AppIcons.edit),
                        onPressed: () async {
                          final input = await showPersonDialog(context, existing: p);
                          if (input == null) return;
                          await repository.rename(p.id, name: input.name, relation: input.relation);
                        },
                      ),
                      IconButton(
                        tooltip: l.peopleRemove(p.name),
                        color: AppColors.error,
                        icon: const Icon(AppIcons.delete),
                        onPressed: () async {
                          final ok = await showConfirmationDialog(
                            context,
                            title: l.peopleRemoveTitle(p.name),
                            message: l.peopleRemoveMessage,
                            confirmLabel: l.remove,
                            destructive: true,
                          );
                          if (ok) await repository.delete(p.id);
                        },
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

/// Lets the user choose who a record belongs to. Resolves to the chosen
/// filter (a person or unassigned), or null when dismissed.
/// With [documentName] (the patient name on the record), members whose
/// name matches it are listed first with "Name matches" — a suggestion
/// only; nothing is chosen for the user.
Future<PersonFilter?> showPersonPicker(
  BuildContext context, {
  required PersonRepository repository,
  required PersonFilter current,
  String? documentName,
}) {
  return showModalBottomSheet<PersonFilter>(sheetAnimationStyle: AppMotion.sheetStyle, 
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => StreamBuilder<List<Person>>(
      stream: repository.watchAll(),
      builder: (context, snapshot) {
        final all = snapshot.data ?? const <Person>[];
        final matching = identityCandidates(documentName, all);
        final people = [...matching, for (final p in all) if (!matching.contains(p)) p];
        final theme = Theme.of(context);
        final l = context.l10n;
        Widget option(PersonFilter value, String label, IconData icon, {bool nameMatches = false}) {
          final selected = value == current;
          return ListTile(
            minTileHeight: 56,
            leading: Icon(icon, color: AppColors.primary),
            title: Text(label),
            subtitle: nameMatches
                ? Text(l.idNameMatches, style: const TextStyle(fontSize: 16, color: AppColors.success))
                : null,
            selected: selected,
            trailing: selected ? Icon(AppIcons.check, color: AppColors.primary, semanticLabel: l.peopleSelected) : null,
            onTap: () => Navigator.pop(sheetContext, value),
          );
        }

        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Semantics(header: true, child: Text(l.peopleWhoseRecord, style: theme.textTheme.titleLarge)),
              ),
              for (final p in people)
                option(PersonFilter.person(p.id), p.displayName, AppIcons.person, nameMatches: matching.contains(p)),
              option(PersonFilter.unassigned, l.peopleUnassigned, AppIcons.help),
              ListTile(
                minTileHeight: 56,
                leading: const Icon(AppIcons.add, color: AppColors.primary),
                title: Text(l.peopleAddPerson),
                onTap: () async {
                  final person = await addPersonFlow(context, repository);
                  if (person != null && sheetContext.mounted) {
                    Navigator.pop(sheetContext, PersonFilter.person(person.id));
                  }
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: SecondaryButton(label: l.cancel, onPressed: () => Navigator.pop(sheetContext)),
              ),
            ],
          ),
        );
      },
    ),
  );
}
