import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import '../../../l10n/l10n.dart';
import '../../documents/domain/document_repository.dart';
import '../application/active_person.dart';
import '../domain/person.dart';
import '../domain/person_repository.dart';
import 'person_widgets.dart';

/// For screens that show one person's (or the unassigned) items: whose items to
/// show comes from the app-wide [ActivePerson], so every tab follows the
/// same choice. A screen opened for a particular person (e.g. Trends from a
/// record) starts with [overridePerson] until the user picks someone else.
mixin ActivePersonState<T extends StatefulWidget> on State<T> {
  ActivePerson? _activeNotifier;
  PersonFilter? _override;

  /// The person this screen shows.
  PersonFilter get activePerson => _override ?? _activeNotifier?.value ?? PersonFilter.all;

  /// Shows [filter] here only (not saved, other tabs unchanged).
  void overridePerson(PersonFilter? filter) => _override = filter;

  /// Shows [filter] on every tab and makes it the default for new items.
  void selectPerson(PersonFilter filter) {
    _override = null;
    final notifier = _activeNotifier;
    if (notifier == null || notifier.value == filter) {
      if (mounted) setState(() {});
    }
    notifier?.select(filter);
  }

  /// Whether the shown person must be settled again with [people] (see
  /// [ActivePerson.resolve]): removed, or not chosen yet.
  bool needsReconcile(List<Person> people) => ActivePerson.resolve(activePerson, people) != activePerson;

  /// Falls back to the default person ([ActivePerson.resolve]) when the
  /// shown person was removed or none is chosen yet. Call only with the
  /// loaded list (not an empty placeholder).
  void reconcilePeople(List<Person> people) {
    final override = _override;
    if (override != null && ActivePerson.resolve(override, people) != override) _override = null;
    _activeNotifier?.reconcile(people);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final notifier = AppScope.of(context).activePerson;
    if (!identical(notifier, _activeNotifier)) {
      _activeNotifier?.removeListener(_onActiveChanged);
      _activeNotifier = notifier..addListener(_onActiveChanged);
    }
  }

  void _onActiveChanged() {
    if (mounted) setState(() => _override = null);
  }

  @override
  void dispose() {
    _activeNotifier?.removeListener(_onActiveChanged);
    super.dispose();
  }
}

/// "Viewing: Kanimozhi" / "Viewing: Unassigned" for a filter.
String activePersonName(PersonFilter filter, List<Person> people, AppLocalizations l) =>
    personFilterLabel(filter, people, l10n: l);

/// Whether the Unassigned choice is offered: while records without a
/// person exist, when there are no family members, or while it is chosen.
bool offerUnassigned({required List<Person> people, required bool hasUnassigned, required PersonFilter selected}) =>
    people.isEmpty || hasUnassigned || selected.isUnassigned;

/// Builds with whether any record is saved Unassigned (updates by itself).
class UnassignedRecordsBuilder extends StatefulWidget {
  const UnassignedRecordsBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, bool hasUnassigned) builder;

  @override
  State<UnassignedRecordsBuilder> createState() => _UnassignedRecordsBuilderState();
}

class _UnassignedRecordsBuilderState extends State<UnassignedRecordsBuilder> {
  DocumentRepository? _documents;
  Stream<bool>? _stream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final documents = AppScope.of(context).documents;
    if (!identical(documents, _documents)) {
      _documents = documents;
      _stream = documents
          .watchSummaries(person: PersonFilter.unassigned)
          .map((d) => d.isNotEmpty)
          .distinct();
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
        stream: _stream,
        builder: (context, snap) => widget.builder(context, snap.data ?? false),
      );
}

/// Under the "Viewing" pill while Unassigned is shown: says plainly what
/// the list is ("Viewing: Unassigned — records not yet assigned to a family
/// member"), so it is never mistaken for a person or for a category.
class UnassignedViewingNote extends StatelessWidget {
  const UnassignedViewingNote({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('unassignedViewingNote'),
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(child: Icon(AppIcons.info, size: 20, color: AppColors.primary)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              context.l10n.recUnassignedHeader,
              style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.navy),
            ),
          ),
        ],
      ),
    );
  }
}

/// A round badge with the first letter of the name.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({super.key, required this.name, this.size = 36});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = trimmed.isEmpty ? '?' : String.fromCharCode(trimmed.runes.first).toUpperCase();
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
        child: Text(
          initial,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: size * 0.45, height: 1.1),
          textScaler: TextScaler.noScaling,
        ),
      ),
    );
  }
}

class _FilterAvatar extends StatelessWidget {
  const _FilterAvatar(this.filter, this.people, {this.size = 36});

  final PersonFilter filter;
  final List<Person> people;
  final double size;

  @override
  Widget build(BuildContext context) {
    final person = people.where((p) => p.id == filter.personId).firstOrNull;
    if (person != null) return PersonAvatar(name: person.name, size: size);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(color: AppColors.lightBlue, shape: BoxShape.circle),
        child: Icon(AppIcons.help, color: AppColors.primary, size: size * 0.6),
      ),
    );
  }
}

/// The person switcher at the top of each main tab: a pill "Viewing:
/// Kanimozhi ▾" that opens [showActivePersonSheet], on its own row under
/// the title and aligned to the end (top-right), like a header action. It
/// is not in the app bar's actions: Records already has two icons there and
/// Tamil at 1.6x on a 360dp phone would not fit. A long name is cut with
/// "…" on one line; the full name is in the tooltip and semantics label.
/// [trailing] (e.g. the Emergency card button) sits before the pill, or
/// wraps below it on narrow screens or large text.
class ActivePersonBar extends StatelessWidget {
  const ActivePersonBar({
    super.key,
    required this.people,
    required this.selected,
    required this.onSelected,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(AppSpacing.screen, 4, AppSpacing.screen, 4),
    this.compact = false,
    this.nameOnly = false,
  });

  /// Shows just the name ("Lalitha") instead of "Viewing: Lalitha", for a
  /// crowded title row; screen readers still hear "Viewing: …".
  final bool nameOnly;

  /// A smaller pill (smaller avatar and text, 48dp tap target) for a title row.
  final bool compact;

  final List<Person> people;
  final PersonFilter selected;
  final ValueChanged<PersonFilter> onSelected;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  Future<void> _open(BuildContext context) async {
    final repository = AppScope.of(context).people;
    final choice = await showActivePersonSheet(context, people: people, selected: selected, repository: repository);
    if (choice != null) onSelected(choice);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final name = activePersonName(selected, people, l);
    final pill = Semantics(
      button: true,
      label: l.peopleViewingSemantics(name),
      excludeSemantics: true,
      child: Tooltip(
        message: l.peopleViewing(name),
        excludeFromSemantics: true,
        child: Material(
          color: AppColors.lightBlue,
          shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const ValueKey('activePersonPill'),
            onTap: () => _open(context),
            child: ConstrainedBox(
              // 48dp either way: the tap target stays accessible.
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: compact ? const EdgeInsets.fromLTRB(4, 4, 8, 4) : const EdgeInsets.fromLTRB(6, 6, 12, 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _FilterAvatar(selected, people, size: compact ? 28 : 32),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        nameOnly ? name : l.peopleViewing(name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: (compact ? theme.textTheme.bodyMedium : theme.textTheme.bodyLarge)
                            ?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(AppIcons.expandMore, color: AppColors.primary),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final ltr = Directionality.of(context) == TextDirection.ltr;
    return Padding(
      padding: padding,
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        // Laid out from the end edge: the pill is first in the top run's
        // end corner, [trailing] before it or wrapped under it.
        child: Wrap(
          textDirection: ltr ? TextDirection.rtl : TextDirection.ltr,
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [pill, ?trailing],
        ),
      ),
    );
  }
}

/// Each family member (initial, name, relation), Unassigned (see
/// [offerUnassigned]), "Add family member" and "Edit people". Resolves to
/// the choice, or null when dismissed. A person added here is chosen at once.
Future<PersonFilter?> showActivePersonSheet(
  BuildContext context, {
  required List<Person> people,
  required PersonFilter selected,
  PersonRepository? repository,
}) {
  return showModalBottomSheet<PersonFilter>(
    sheetAnimationStyle: AppMotion.sheetStyle,
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => UnassignedRecordsBuilder(
      builder: (context, hasUnassigned) => StreamBuilder<List<Person>>(
      stream: repository?.watchAll(),
      initialData: people,
      builder: (context, snapshot) {
        final list = snapshot.data ?? people;
        final theme = Theme.of(context);
        final l = context.l10n;
        Widget option(PersonFilter value, String title, String? subtitle) {
          final isSelected = value == selected;
          return ListTile(
            minTileHeight: 64,
            leading: _FilterAvatar(value, list),
            title: Text(title, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
            subtitle: subtitle == null ? null : Text(subtitle),
            selected: isSelected,
            trailing: isSelected ? Icon(AppIcons.check, color: AppColors.primary, semanticLabel: l.peopleSelected) : null,
            onTap: () => Navigator.pop(sheetContext, value),
          );
        }

        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Semantics(header: true, child: Text(l.peopleSwitchTitle, style: theme.textTheme.titleLarge)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  l.peopleSwitchHint,
                  style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                ),
              ),
              for (final p in list)
                option(
                  PersonFilter.person(p.id),
                  p.name,
                  switch (p.relation?.trim()) {
                    final r? when r.isNotEmpty && r.toLowerCase() != p.name.toLowerCase() =>
                      p.isMe ? l.relationMe : r,
                    _ => null,
                  },
                ),
              if (offerUnassigned(people: list, hasUnassigned: hasUnassigned, selected: selected))
                option(PersonFilter.unassigned, l.peopleUnassigned, l.peopleUnassignedHint),
              if (repository != null) ...[
                const Divider(height: 8),
                ListTile(
                  minTileHeight: 56,
                  leading: const Icon(AppIcons.personAdd, color: AppColors.primary),
                  title: Text(l.peopleAddTitle),
                  onTap: () async {
                    final person = await addPersonFlow(context, repository);
                    if (person != null && sheetContext.mounted) {
                      Navigator.pop(sheetContext, PersonFilter.person(person.id));
                    }
                  },
                ),
                if (list.isNotEmpty)
                  ListTile(
                    minTileHeight: 56,
                    leading: const Icon(AppIcons.edit, color: AppColors.primary),
                    title: Text(l.peopleEditPeople),
                    onTap: () => showManagePeopleSheet(context, repository: repository),
                  ),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: SecondaryButton(label: l.cancel, onPressed: () => Navigator.pop(sheetContext)),
              ),
            ],
          ),
        );
      },
    ),
    ),
  );
}

/// The confirmation after saving a record: "Saved to Kanimozhi's records",
/// or that it is not assigned to anyone yet.
String savedToMessage(int? personId, List<Person> people, AppLocalizations l) {
  final person = personId == null ? null : people.where((p) => p.id == personId).firstOrNull;
  return person == null ? l.peopleSavedUnassigned : l.peopleSavedTo(person.name);
}

/// [savedToMessage], reading the family members when there are any.
Future<String> savedToMessageFor(AppScope scope, int? personId, AppLocalizations l) async {
  final repo = scope.people;
  if (repo == null) return currentL10n.tlRecordSaved;
  final people = await repo.watchAll().first;
  return savedToMessage(personId, people, l);
}
