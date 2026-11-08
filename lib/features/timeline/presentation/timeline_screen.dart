import '../../../core/config/app_features.dart';
import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/option_chip.dart';
import '../../../core/widgets/states.dart';
import '../../documents/domain/document_query.dart';
import '../../documents/domain/document_type.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/add_record_flow.dart';
import '../../documents/presentation/document_details_screen.dart';
import '../../documents/presentation/widgets/document_card.dart';
import '../../emergency/domain/emergency_details.dart';
import '../../emergency/presentation/emergency_card_screen.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../../people/presentation/person_widgets.dart';
import '../../search/presentation/search_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../summary/presentation/doctor_summary_screen.dart';
import '../../trends/presentation/trends_screen.dart';
import '../../records/domain/record_category.dart';
import 'filter_sheet.dart';
import '../../../l10n/l10n.dart';

class TimelineScreen extends StatefulWidget {
  const TimelineScreen({super.key, this.header});

  /// Shown under the person bar (the Records tab's view switch).
  final Widget? header;

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> with ActivePersonState {
  Stream<List<MedicalDocument>>? _documents;

  /// Whose documents [_documents] loads (filtered in SQL).
  PersonFilter? _documentsFor;

  /// Whether anyone has records ("your medical history" vs "no records for X").
  Stream<bool>? _hasAny;
  Stream<List<Person>>? _people;
  Stream<Map<int, EmergencyDetails>>? _emergency;
  /// The Records filters, shared with the drill-down screens (kept when
  /// switching between "By category" and "Timeline", and when the
  /// person changes; session only).
  DocumentQuery get _filters => AppScope.of(context).recordsFilter.value;
  set _filters(DocumentQuery value) => AppScope.of(context).recordsFilter.value = value;
  /// Whose records are shown: the app-wide active person.
  PersonFilter get _person => activePerson;
  set _person(PersonFilter value) => selectPerson(value);

  // Filtered lists and the list widget, reused while their inputs are
  // unchanged, so a people or emergency-card update does not filter and
  // regroup every record again.
  _Filtered? _filtered;
  _TimelineList? _list;

  _Filtered _filter(List<MedicalDocument> all) {
    final cached = _filtered;
    // Date filters depend on today's date.
    final now = appNow();
    final today = DateTime(now.year, now.month, now.day);
    if (cached != null &&
        identical(cached.all, all) &&
        cached.person == _person &&
        identical(cached.filters, _filters) &&
        cached.day == today) {
      return cached;
    }
    final forPerson = all.where(_person.matches).toList();
    return _filtered = _Filtered(
      all: all,
      person: _person,
      filters: _filters,
      day: today,
      forPerson: forPerson,
      visible: forPerson.where((d) => _filters.matches(d)).toList(),
      types: {for (final d in forPerson) d.type},
    );
  }

  _TimelineList _timelineList(List<MedicalDocument> visible, List<Person> people) {
    final cached = _list;
    if (cached != null && identical(cached.documents, visible) && identical(cached.people, people)) {
      return cached;
    }
    return _list = _TimelineList(
      documents: visible,
      people: people,
      onOpen: (d) => _push(DocumentDetailsScreen(document: d)),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _people ??= scope.people?.watchAll();
    // Emergency cards belong to people: shown only with family members.
    if (scope.people != null) {
      _emergency ??= scope.emergency?.watchAll();
    }
  }

  /// Only the shown person's records are loaded (everyone's in Everyone
  /// mode); a new query starts when the person changes.
  Stream<List<MedicalDocument>> _documentsOf(PersonFilter person) {
    if (_documents == null || _documentsFor != person) {
      _documentsFor = person;
      _documents = AppScope.of(context).documents.watchSummaries(person: person);
    }
    return _documents!;
  }

  void _retry() => setState(() {
        _documents = null;
        _hasAny = null;
      });

  /// The new record is for the active person (asked first when everyone
  /// is shown); the flow confirms whose records it was saved to.
  Future<void> _addRecord() => startAddRecordFlow(context);

  Future<void> _openFilters(List<Person>? people) async {
    final forPerson = _filtered?.forPerson ?? const <MedicalDocument>[];
    final result = await showFilterSheet(
      context,
      _filters,
      hospitalIds: {for (final d in forPerson) ?d.hospitalId},
      viewing: people == null ? null : activePersonName(_person, people, context.l10n),
    );
    if (result != null) setState(() => _filters = result);
  }

  /// Asks whose summary to make (the selected person chip is preselected),
  /// then opens the preview. Without family members it covers all records.
  Future<void> _shareWithDoctor(List<Person>? people) async {
    if (people == null) {
      _push(const DoctorSummaryScreen(subject: PersonFilter.all));
      return;
    }
    final subject = await showSummaryPersonPicker(context, people: people, initial: _person);
    if (subject != null && mounted) _push(DoctorSummaryScreen(subject: subject));
  }

  /// The selected person's card; with All / Unassigned selected, the card
  /// screen starts with "Me" (or the first person).
  void _openEmergency() => _push(EmergencyCardScreen(initialPersonId: _person.personId));

  void _push(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    // Filters changed elsewhere (a drill-down screen) show here too.
    return ListenableBuilder(
      listenable: AppScope.of(context).recordsFilter,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    return StreamBuilder<List<Person>>(
      stream: _people,
      builder: (context, peopleSnap) {
        final people = _people == null ? null : (peopleSnap.data ?? const <Person>[]);
        // A removed person falls back to everyone.
        if (people != null && peopleSnap.hasData && needsReconcile(people)) {
          reconcilePeople(people);
        }
        return StreamBuilder<Map<int, EmergencyDetails>>(
          stream: _emergency,
          builder: (context, cardsSnap) => StreamBuilder<bool>(
            stream: _hasAny ??= AppScope.of(context).documents.watchHasAny(),
            builder: (context, anySnap) => StreamBuilder<List<MedicalDocument>>(
              stream: _documentsOf(_person),
              builder: (context, snapshot) =>
                  _buildScaffold(context, snapshot, anySnap, people, cardsSnap.data ?? const {}),
            ),
          ),
        );
      },
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    AsyncSnapshot<List<MedicalDocument>> snapshot,
    AsyncSnapshot<bool> anySnap,
    List<Person>? people,
    Map<int, EmergencyDetails> cards,
  ) {
    // The shown person's records only (everyone's in Everyone mode).
    final all = snapshot.data;
    final anyone = anySnap.data;
    final canEmergency = _emergency != null;
    // The chip shows when the selected person has a card (or, with
    // everyone selected, when anyone has one).
    final showEmergencyChip =
        canEmergency && (_person.personId == null ? cards.isNotEmpty : cards.containsKey(_person.personId));
    // Anyone has records (the shown person may have none yet).
    final hasRecords = all != null && anyone == true;

    final Widget body;
    if (snapshot.hasError || anySnap.hasError) {
      AppLogger.error('timeline_load', (snapshot.error ?? anySnap.error)!);
      body = ErrorState(message: context.l10n.tlLoadError, onRetry: _retry);
    } else if (all == null || anyone == null) {
      body = const CardListSkeleton();
    } else if (!anyone) {
      // No records yet: a short note and one button (no Add record FAB).
      final empty = EmptyState(
        compact: true,
        icon: AppIcons.eventNote,
        title: context.l10n.tlEmptyTitle,
        message: context.l10n.tlEmptyMessage,
        action: PrimaryButton(label: context.l10n.tlAddReport, icon: AppIcons.add, onPressed: _addRecord),
      );
      body = widget.header == null
          ? empty
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [widget.header!, Expanded(child: empty)],
            );
    } else {
      final (:forPerson, :visible, :types) = _filter(all).lists;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (people != null)
            ActivePersonBar(
              people: people,
              selected: _person,
              onSelected: (p) => _person = p,
              trailing: showEmergencyChip ? _EmergencyChip(onPressed: _openEmergency) : null,
            ),
          if (people != null && _person.isUnassigned) const UnassignedViewingNote(),
          ?widget.header,
          if (types.length > 1 || _filters.type != null)
            _TypeChips(
              types: DocumentType.values.where((t) => types.contains(t) || t == _filters.type).toList(),
              selected: _filters.type,
              onSelected: (t) => setState(
                () => _filters = t == null ? _filters.withoutType() : _filters.copyWith(type: t),
              ),
            ),
          if (_filters.hasFilters)
            ActiveFilters(
              filters: _filters,
              resultCount: visible.length,
              onChanged: (q) => setState(() => _filters = q),
            ),
          Expanded(
            child: visible.isNotEmpty
                ? _timelineList(visible, people ?? const [])
                : forPerson.isEmpty
                ? EmptyState(
                    // Same compact note as with no records at all; the
                    // floating Add record button is shown here.
                    compact: true,
                    icon: AppIcons.eventNote,
                    title: _person.isUnassigned
                        ? context.l10n.tlNoUnassigned
                        : context.l10n.tlNoRecordsFor(personFilterLabel(_person, people ?? const [])),
                    message: _person.isUnassigned ? context.l10n.tlAssignHint : context.l10n.tlEmptyMessage,
                  )
                : EmptyState(
                    icon: AppIcons.filterListOff,
                    title: context.l10n.tlNoMatching,
                    message: context.l10n.tlNoMatchFilters,
                    action: SecondaryButton(
                      label: context.l10n.tlClearFilters,
                      onPressed: () => setState(() => _filters = _filters.cleared()),
                    ),
                  ),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        // "Records — Kanimozhi" while one person is shown.
        title: Text(
          _person.isAll || people == null
              ? context.l10n.recordsScreenTitle
              : context.l10n.recordsTitleFor(activePersonName(_person, people, context.l10n)),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(tooltip: context.l10n.searchLabel, icon: const Icon(AppIcons.search), onPressed: () => _push(const SearchScreen())),
          IconButton(
            tooltip: _filters.hasFilters ? context.l10n.tlFilterOn : context.l10n.tlFilterRecords,
            icon: Badge(isLabelVisible: _filters.hasFilters, smallSize: 8, child: const Icon(AppIcons.filterList)),
            onPressed: hasRecords ? () => _openFilters(people) : null,
          ),
          PopupMenuButton<VoidCallback>(
            tooltip: context.l10n.detMoreOptions,
            icon: const Icon(AppIcons.moreVert),
            onSelected: (action) => action(),
            itemBuilder: (context) => [
              if (canEmergency)
                PopupMenuItem(
                  value: _openEmergency,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(AppIcons.emergency, color: AppColors.errorStrong),
                    title: Text(context.l10n.moreEmergencyCard),
                  ),
                ),
              if (hasRecords && !AppFeatures.fileOnlyRecords) ...[
                PopupMenuItem(
                  value: () => _push(TrendsScreen(initialPerson: _person)),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(AppIcons.monitorHeart, color: AppColors.primary),
                    title: Text(context.l10n.moreTrends),
                  ),
                ),
                PopupMenuItem(
                  value: () => _shareWithDoctor(people),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(AppIcons.share, color: AppColors.primary),
                    title: Text(context.l10n.moreShareWithDoctor),
                  ),
                ),
              ],
              if (canEmergency || (hasRecords && !AppFeatures.fileOnlyRecords)) const PopupMenuDivider(),
              PopupMenuItem(
                value: () => _push(const SettingsScreen()),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(AppIcons.settings, color: AppColors.primary),
                  title: Text(context.l10n.settingsTitle),
                ),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: hasRecords
          ? FloatingActionButton.extended(
              onPressed: _addRecord,
              icon: const Icon(AppIcons.add),
              label: Text(context.l10n.tlAddRecord),
              tooltip: context.l10n.tlAddRecordTooltip,
            )
          : null,
      body: body,
    );
  }
}

class _TypeChips extends StatelessWidget {
  const _TypeChips({required this.types, required this.selected, required this.onSelected});

  final List<DocumentType> types;
  final DocumentType? selected;
  final ValueChanged<DocumentType?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: context.l10n.tlDocumentType,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 4, AppSpacing.screen, 4),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: OptionChip(label: context.l10n.tlAllTypes, selected: selected == null, onSelected: () => onSelected(null)),
            ),
            for (final t in types)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: OptionChip(
                  label: t.displayLabel,
                  icon: t.icon,
                  selected: selected == t,
                  onSelected: () => onSelected(selected == t ? null : t),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The timeline's lists for one record list, person and filter choice.
class _Filtered {
  const _Filtered({
    required this.all,
    required this.person,
    required this.filters,
    required this.day,
    required this.forPerson,
    required this.visible,
    required this.types,
  });

  final List<MedicalDocument> all;
  final PersonFilter person;
  final DocumentQuery filters;
  final DateTime day;
  final List<MedicalDocument> forPerson;
  final List<MedicalDocument> visible;
  final Set<DocumentType> types;

  ({List<MedicalDocument> forPerson, List<MedicalDocument> visible, Set<DocumentType> types}) get lists =>
      (forPerson: forPerson, visible: visible, types: types);
}

/// The timeline entries ([timelineEntries]) with month headers.
class _TimelineList extends StatelessWidget {
  const _TimelineList({
    required this.documents,
    required this.people,
    required this.onOpen,
  });

  final List<MedicalDocument> documents;
  final List<Person> people;
  final ValueChanged<MedicalDocument> onOpen;

  @override
  Widget build(BuildContext context) {
    final names = {for (final p in people) p.id: p.name};
    final items = timelineEntries(documents);
    // Entries fade up once, staggered, when the list first appears.
    return StaggerScope(
      child: ListView.builder(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.fabClearance + MediaQuery.paddingOf(context).bottom),
      itemCount: items.length,
      itemBuilder: (context, i) => StaggerItem(
        index: i,
        child: switch (items[i]) {
        final DateTime month => _MonthHeader(label: formatMonthYear(month), first: i == 0),
        UndatedSection() => _MonthHeader(label: context.l10n.recDateUnknown, first: i == 0),
        final MedicalDocument doc => _RailEntry(
          // The month's line joins its first and last dots; a month with one
          // record has a dot and no line.
          first: i == 0 || items[i - 1] is! MedicalDocument,
          last: i + 1 == items.length || items[i + 1] is! MedicalDocument,
          child: DocumentCard(
            document: doc,
            personName: names[doc.personId],
            showUnconfirmed: people.isNotEmpty,
            onTap: () => onOpen(doc),
          ),
        ),
        _ => const SizedBox.shrink(),
      },
      ),
    ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({required this.label, required this.first});

  final String label;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(4, first ? 8 : AppSpacing.xl, 4, AppSpacing.sm),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// One timeline entry: the month's rail with a dot centred on it, the card
/// to its right. The line fills the entry's full height (so it follows the
/// card however tall it grows), starting at the dot of the month's [first]
/// entry and stopping at the dot of its [last], never running past them.
class _RailEntry extends StatelessWidget {
  const _RailEntry({required this.child, required this.first, required this.last});

  /// Width of the rail column; the line and dot are centred in it.
  static const double _rail = 28;
  static const double _line = 2;
  static const double _dot = 10;

  /// Centre of the dot from the top of the card: level with its title line.
  static const double _dotCentre = AppSpacing.lg + 11;

  final Widget child;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Decoration only.
        if (!(first && last))
          Positioned(
            left: (_rail - _line) / 2,
            top: first ? _dotCentre : 0,
            bottom: last ? null : 0,
            height: last ? _dotCentre : null,
            child: const ColoredBox(color: AppColors.rail, child: SizedBox(width: _line)),
          ),
        Positioned(
          left: (_rail - _dot) / 2,
          top: _dotCentre - _dot / 2,
          child: DecoratedBox(
            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
            child: const SizedBox.square(dimension: _dot),
          ),
        ),
        Padding(
          // The gap between cards stays inside the entry, so the line runs
          // on through it to the next card of the month.
          padding: EdgeInsets.only(left: _rail + AppSpacing.sm, bottom: last ? 0 : AppSpacing.md),
          child: child,
        ),
      ],
    );
  }
}

/// Small red button on the person row, shown when an emergency card exists.
class _EmergencyChip extends StatelessWidget {
  const _EmergencyChip({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: const Icon(AppIcons.emergency, size: 18, color: Colors.white),
      label: Text(context.l10n.tlEmergency),
      labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
      backgroundColor: AppColors.errorStrong,
      side: const BorderSide(color: AppColors.errorStrong),
      tooltip: context.l10n.tlOpenEmergency,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onPressed: onPressed,
    );
  }
}
