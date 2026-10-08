import 'package:flutter/material.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/option_chip.dart';
import '../domain/person.dart';
import '../domain/person_repository.dart';

/// Label for a filter chip / picker entry.
String personFilterLabel(PersonFilter filter, List<Person> people, {String allLabel = 'All'}) {
  if (filter.isAll) return allLabel;
  if (filter.isUnassigned) return 'Unassigned';
  return people.where((p) => p.id == filter.personId).firstOrNull?.name ?? 'Unknown';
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
    this.allLabel = 'All',
  });

  final List<Person> people;
  final PersonFilter selected;
  final ValueChanged<PersonFilter> onSelected;
  final VoidCallback? onAdd;
  final VoidCallback? onManage;
  final bool includeAll;

  /// Label of the "everyone" chip.
  final String allLabel;

  /// Shown first in the row (e.g. the Emergency card button).
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final options = [
      if (includeAll) PersonFilter.all,
      for (final p in people) PersonFilter.person(p.id),
      PersonFilter.unassigned,
    ];
    return Semantics(
      container: true,
      label: 'Family member',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            if (leading != null) Padding(padding: const EdgeInsets.only(right: 8), child: leading),
            for (final option in options)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: OptionChip(
                  label: personFilterLabel(option, people, allLabel: allLabel),
                  icon: option.isAll
                      ? Icons.groups_outlined
                      : option.isUnassigned
                      ? Icons.help_outline
                      : Icons.person_outline,
                  selected: option == selected,
                  onSelected: () => onSelected(option),
                ),
              ),
            if (onAdd != null)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ActionChip(
                  avatar: const Icon(Icons.add, size: 18, color: AppColors.primary),
                  label: const Text('Add person'),
                  tooltip: 'Add a family member',
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onPressed: onAdd,
                ),
              ),
            if (onManage != null && people.isNotEmpty)
              ActionChip(
                avatar: const Icon(Icons.edit_outlined, size: 18, color: AppColors.primary),
                label: const Text('Edit people'),
                tooltip: 'Rename or remove family members',
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onPressed: onManage,
              ),
          ],
        ),
      ),
    );
  }
}

/// Quick picks; any other relation can be typed.
const _relationSuggestions = [
  'Me', 'Mother', 'Father', 'Grandmother', 'Grandfather', 'Spouse', //
  'Son', 'Daughter', 'Brother', 'Sister',
];

/// Asks for a name and optional relation. Returns null when cancelled.
Future<({String name, String? relation})?> showPersonDialog(BuildContext context, {Person? existing}) {
  return showDialog<({String name, String? relation})>(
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
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add family member' : 'Edit family member'),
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
              decoration: InputDecoration(labelText: 'Name', errorText: _showError ? 'Enter a name' : null),
              onChanged: (_) {
                if (_showError) setState(() => _showError = false);
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _relation,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Relation (optional)', hintText: 'e.g. Me, Mother'),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final r in _relationSuggestions)
                  ActionChip(
                    label: Text(r),
                    tooltip: 'Relation: $r',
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
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
          onPressed: _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Adds a person through [repository]; returns them, or null if cancelled
/// or saving failed (the user sees a message).
Future<Person?> addPersonFlow(BuildContext context, PersonRepository repository) async {
  final messenger = ScaffoldMessenger.of(context);
  final input = await showPersonDialog(context);
  if (input == null) return null;
  try {
    return await repository.add(name: input.name, relation: input.relation);
  } catch (e) {
    AppLogger.error('person_add', e);
    messenger.showSnackBar(const SnackBar(content: Text('Unable to add this person. Please try again.')));
    return null;
  }
}

/// Lists people with Rename / Remove buttons.
Future<void> showManagePeopleSheet(BuildContext context, {required PersonRepository repository}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => StreamBuilder<List<Person>>(
      stream: repository.watchAll(),
      builder: (context, snapshot) {
        final people = snapshot.data ?? const <Person>[];
        final theme = Theme.of(context);
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Semantics(header: true, child: Text('Family members', style: theme.textTheme.titleLarge)),
              const SizedBox(height: 4),
              Text(
                'Removing a person keeps their records; they move to Unassigned.',
                style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              for (final p in people)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.person_outline, color: AppColors.primary),
                      const SizedBox(width: 12),
                      Expanded(child: Text(p.displayName, style: theme.textTheme.bodyLarge)),
                      IconButton(
                        tooltip: 'Rename ${p.name}',
                        color: AppColors.primary,
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () async {
                          final input = await showPersonDialog(context, existing: p);
                          if (input == null) return;
                          await repository.rename(p.id, name: input.name, relation: input.relation);
                        },
                      ),
                      IconButton(
                        tooltip: 'Remove ${p.name}',
                        color: AppColors.error,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          final ok = await showConfirmationDialog(
                            context,
                            title: 'Remove ${p.name}?',
                            message: 'Their records stay in the app and move to Unassigned. Their emergency card, if any, is deleted.',
                            confirmLabel: 'Remove',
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
Future<PersonFilter?> showPersonPicker(
  BuildContext context, {
  required PersonRepository repository,
  required PersonFilter current,
}) {
  return showModalBottomSheet<PersonFilter>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => StreamBuilder<List<Person>>(
      stream: repository.watchAll(),
      builder: (context, snapshot) {
        final people = snapshot.data ?? const <Person>[];
        final theme = Theme.of(context);
        Widget option(PersonFilter value, String label, IconData icon) {
          final selected = value == current;
          return ListTile(
            minTileHeight: 56,
            leading: Icon(icon, color: AppColors.primary),
            title: Text(label),
            selected: selected,
            trailing: selected ? const Icon(Icons.check, color: AppColors.primary, semanticLabel: 'Selected') : null,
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
                child: Semantics(header: true, child: Text('Whose record is this?', style: theme.textTheme.titleLarge)),
              ),
              for (final p in people) option(PersonFilter.person(p.id), p.displayName, Icons.person_outline),
              option(PersonFilter.unassigned, 'Unassigned', Icons.help_outline),
              ListTile(
                minTileHeight: 56,
                leading: const Icon(Icons.add, color: AppColors.primary),
                title: const Text('Add person'),
                onTap: () async {
                  final person = await addPersonFlow(context, repository);
                  if (person != null && sheetContext.mounted) {
                    Navigator.pop(sheetContext, PersonFilter.person(person.id));
                  }
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: SecondaryButton(label: 'Cancel', onPressed: () => Navigator.pop(sheetContext)),
              ),
            ],
          ),
        );
      },
    ),
  );
}
