import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/icon_well.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/option_chip.dart';
import '../../../core/widgets/states.dart';
import '../../appointments/domain/appointment.dart';
import '../../appointments/presentation/appointment_flows.dart';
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
import '../../people/presentation/assign_records_screen.dart';
import '../../people/presentation/person_widgets.dart';
import '../../search/presentation/search_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../summary/presentation/doctor_summary_screen.dart';
import '../../trends/presentation/trends_screen.dart';
import '../../records/domain/hospital.dart';
import '../../records/domain/record_category.dart';
import '../../records/presentation/record_labels.dart';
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
  Stream<List<Person>>? _people;
  Stream<Map<int, EmergencyDetails>>? _emergency;
  Stream<List<Appointment>>? _appointments;
  DocumentQuery _filters = const DocumentQuery();
  /// Whose records are shown: the app-wide active person.
  PersonFilter get _person => activePerson;
  set _person(PersonFilter value) => selectPerson(value);

  /// "N records are not assigned" was closed (until the app restarts).
  bool _unassignedBannerClosed = false;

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

  _TimelineList _timelineList(List<MedicalDocument> visible, List<Person> people, List<Appointment> appointments) {
    final cached = _list;
    if (cached != null &&
        identical(cached.documents, visible) &&
        identical(cached.people, people) &&
        identical(cached.allAppointments, appointments) &&
        cached.person == _person &&
        cached.showAppointments == !_filters.hasFilters) {
      return cached;
    }
    return _list = _TimelineList(
      documents: visible,
      people: people,
      allAppointments: appointments,
      person: _person,
      // Appointments are shown on their date when no record filter is on.
      showAppointments: !_filters.hasFilters,
      onOpen: (d) => _push(DocumentDetailsScreen(document: d)),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _documents ??= scope.documents.watchSummaries();
    _people ??= scope.people?.watchAll();
    _appointments ??= scope.appointments?.watchAll();
    // Emergency cards belong to people: shown only with family members.
    if (scope.people != null) {
      _emergency ??= scope.emergency?.watchAll();
    }
  }

  void _retry() => setState(() => _documents = AppScope.of(context).documents.watchSummaries());

  /// The new record is for the active person (asked first when everyone
  /// is shown); the flow confirms whose records it was saved to.
  Future<void> _addRecord() => startAddRecordFlow(context);

  Future<void> _openFilters() async {
    final forPerson = _filtered?.forPerson ?? const <MedicalDocument>[];
    final result = await showFilterSheet(context, _filters, hospitalIds: {for (final d in forPerson) ?d.hospitalId});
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
    return StreamBuilder<List<Person>>(
      stream: _people,
      builder: (context, peopleSnap) {
        final people = _people == null ? null : (peopleSnap.data ?? const <Person>[]);
        // A removed person falls back to everyone.
        if (people != null &&
            _person.personId != null &&
            peopleSnap.hasData &&
            !people.any((p) => p.id == _person.personId)) {
          reconcilePeople(people);
        }
        return StreamBuilder<Map<int, EmergencyDetails>>(
          stream: _emergency,
          builder: (context, cardsSnap) => StreamBuilder<List<Appointment>>(
            stream: _appointments,
            builder: (context, apptSnap) => StreamBuilder<List<MedicalDocument>>(
              stream: _documents,
              builder: (context, snapshot) => _buildScaffold(
                context,
                snapshot,
                people,
                cardsSnap.data ?? const {},
                apptSnap.data ?? const <Appointment>[],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    AsyncSnapshot<List<MedicalDocument>> snapshot,
    List<Person>? people,
    Map<int, EmergencyDetails> cards,
    List<Appointment> appointments,
  ) {
    final all = snapshot.data;
    final canEmergency = _emergency != null;
    // The chip shows when the selected person has a card (or, with
    // everyone selected, when anyone has one).
    final showEmergencyChip =
        canEmergency && (_person.personId == null ? cards.isNotEmpty : cards.containsKey(_person.personId));
    final hasRecords = all != null && all.isNotEmpty;

    final Widget body;
    if (snapshot.hasError) {
      AppLogger.error('timeline_load', snapshot.error!);
      body = ErrorState(message: context.l10n.tlLoadError, onRetry: _retry);
    } else if (all == null) {
      body = const CardListSkeleton();
    } else if (all.isEmpty) {
      final guide = _FirstRunGuide(onAdd: _addRecord, canReceiveShares: AppScope.of(context).shares != null);
      body = widget.header == null
          ? guide
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [widget.header!, Expanded(child: guide)],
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
          if (people != null && _person.isAll && !_unassignedBannerClosed)
            if (all.where((d) => d.personId == null).length case final n when n > 0)
              UnassignedRecordsBanner(
                count: n,
                onAssign: () => _push(const AssignRecordsScreen()),
                onClose: () => setState(() => _unassignedBannerClosed = true),
              ),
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
            _ActiveFilters(
              filters: _filters,
              resultCount: visible.length,
              onChanged: (q) => setState(() => _filters = q),
            ),
          Expanded(
            child: visible.isNotEmpty ||
                    (!_filters.hasFilters && appointments.any((a) => _person.matchesPersonId(a.personId)))
                ? _timelineList(visible, people ?? const [], appointments)
                : forPerson.isEmpty
                ? EmptyState(
                    icon: AppIcons.personSearch,
                    title: _person.isUnassigned
                        ? context.l10n.tlNoUnassigned
                        : context.l10n.tlNoRecordsFor(personFilterLabel(_person, people ?? const [])),
                    message:
                        context.l10n.tlAssignHint,
                    // The floating Add record button is shown whenever there are records.
                  )
                : EmptyState(
                    icon: AppIcons.filterListOff,
                    title: context.l10n.tlNoMatching,
                    message: context.l10n.tlNoMatchFilters,
                    action: SecondaryButton(
                      label: context.l10n.tlClearFilters,
                      onPressed: () => setState(() => _filters = const DocumentQuery()),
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
            onPressed: hasRecords ? _openFilters : null,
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
              if (hasRecords) ...[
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
              if (canEmergency || hasRecords) const PopupMenuDivider(),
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

/// First run: what the app does in three short steps, and one button.
class _FirstRunGuide extends StatelessWidget {
  const _FirstRunGuide({required this.onAdd, required this.canReceiveShares});

  final VoidCallback onAdd;

  /// Shows how to import straight from WhatsApp or email.
  final bool canReceiveShares;

  static List<(IconData, String)> _steps(AppLocalizations l) => [
    (AppIcons.uploadFile, l.tlStepAdd),
    (AppIcons.factCheck, l.tlStepCheck),
    (AppIcons.timeline, l.tlStepFind),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(color: AppColors.lightBlue, shape: BoxShape.circle),
                    child: const Icon(AppIcons.description, size: 44, color: AppColors.primary),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Semantics(
                header: true,
                child: Text(
                  context.l10n.tlFirstReport,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.tlStayOnPhone,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              Card(
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    children: [
                      for (final (i, (icon, text)) in _steps(context.l10n).indexed)
                        MergeSemantics(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: AppColors.lightBlue,
                                  child: Text(
                                    '${i + 1}',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                ExcludeSemantics(child: Icon(icon, color: AppColors.primary)),
                                const SizedBox(width: 12),
                                Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              PrimaryButton(label: context.l10n.tlAddRecord, icon: AppIcons.add, onPressed: onAdd),
              if (canReceiveShares) ...[
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const ExcludeSemantics(child: Icon(AppIcons.shareNetwork, size: 18, color: AppColors.textSecondary)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        context.l10n.tlShareHint,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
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

class _ActiveFilters extends StatelessWidget {
  const _ActiveFilters({required this.filters, required this.resultCount, required this.onChanged});

  final DocumentQuery filters;
  final int resultCount;
  final ValueChanged<DocumentQuery> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, 4),
      child: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // The type is shown by the selected chip above.
          if (filters.dateFilter != DateFilter.all)
            ActiveFilterChip(label: dateFilterLabel(filters), onRemove: () => onChanged(filters.withoutDate())),
          if (filters.category case final c?)
            ActiveFilterChip(label: c.label(context.l10n), onRemove: () => onChanged(filters.withoutCategory())),
          if (filters.hospitalId case final id?)
            FutureBuilder<Hospital?>(
              future: AppScope.of(context).hospitals?.findById(id),
              builder: (context, snap) => ActiveFilterChip(
                label: snap.data?.name ?? context.l10n.recFilterHospital,
                onRemove: () => onChanged(filters.withoutHospital()),
              ),
            ),
          Semantics(
            liveRegion: true,
            child: Text(
              context.l10n.tlRecordCount(resultCount),
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          TextButton(onPressed: () => onChanged(const DocumentQuery()), child: Text(context.l10n.tlClearAll)),
        ],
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

/// Marker for the group of documents whose event date is not known.
class _UndatedHeader {
  const _UndatedHeader();
}

/// The timeline's order: documents by when the medical event happened
/// ([relevantDateOfDocument]: report / collection / bill / appointment /
/// printed date), newest first, ties newest id first; appointments merged
/// in on their scheduled day (before that day's records). Documents with
/// no stored date go to a separate "Date not known" section at the end,
/// by title. The upload date is never used to place an entry.
@visibleForTesting
List<Object> timelineEntries(List<MedicalDocument> documents, List<Appointment> appointments) {
  // Each record once, whatever lists it came from.
  final seen = <int>{};
  final withDates = [
    for (final d in documents)
      if (seen.add(d.id)) (relevantDateOfDocument(d), d),
  ]..sort((a, b) => compareByEventDate(a.$1, a.$2.id, b.$1, b.$2.id));
  final dated = [
    for (final (r, d) in withDates)
      if (r.date case final date?) (date, d),
  ];
  final undated = [
    for (final (r, d) in withDates)
      if (r.isUnknown) d,
  ];
  undated.sort((a, b) {
    final t = a.title.toLowerCase().compareTo(b.title.toLowerCase());
    return t != 0 ? t : b.id.compareTo(a.id);
  });
  final appts = [...appointments]
    ..sort((a, b) {
      final c = b.startsAt.compareTo(a.startsAt);
      return c != 0 ? c : b.id.compareTo(a.id);
    });
  var ai = 0;
  final merged = <(DateTime, Object)>[];
  for (final entry in dated) {
    while (ai < appts.length && !dateOnly(appts[ai].date).isBefore(entry.$1)) {
      merged.add((appts[ai].date, appts[ai]));
      ai++;
    }
    merged.add(entry);
  }
  for (; ai < appts.length; ai++) {
    merged.add((appts[ai].date, appts[ai]));
  }

  final items = <Object>[];
  DateTime? month;
  for (final (d, item) in merged) {
    if (month == null || month.year != d.year || month.month != d.month) {
      month = DateTime(d.year, d.month);
      items.add(month);
    }
    items.add(item);
  }
  if (undated.isNotEmpty) {
    items.add(const _UndatedHeader());
    items.addAll(undated);
  }
  return items;
}

/// The timeline entries ([timelineEntries]) with month headers.
class _TimelineList extends StatelessWidget {
  const _TimelineList({
    required this.documents,
    required this.people,
    required this.onOpen,
    this.allAppointments = const [],
    this.person = PersonFilter.all,
    this.showAppointments = true,
  });

  final List<MedicalDocument> documents;
  final List<Person> people;
  final ValueChanged<MedicalDocument> onOpen;

  /// Every appointment; those of [person] are shown on their date as
  /// separate entries.
  final List<Appointment> allAppointments;
  final PersonFilter person;
  final bool showAppointments;

  @override
  Widget build(BuildContext context) {
    final names = {for (final p in people) p.id: p.name};
    final items = timelineEntries(
      documents,
      showAppointments ? allAppointments.where((a) => person.matchesPersonId(a.personId)).toList() : const [],
    );
    // Entries fade up once, staggered, when the list first appears.
    return StaggerScope(
      child: ListView.builder(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.fabClearance),
      itemCount: items.length,
      itemBuilder: (context, i) => StaggerItem(
        index: i,
        child: switch (items[i]) {
        final DateTime month => _MonthHeader(label: formatMonthYear(month), first: i == 0),
        _UndatedHeader() => _MonthHeader(label: context.l10n.recDateUnknown, first: i == 0),
        final MedicalDocument doc => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: DocumentCard(document: doc, personName: names[doc.personId], onTap: () => onOpen(doc)),
        ),
        final Appointment a => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: _AppointmentEntry(appointment: a, personName: names[a.personId]),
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
      padding: EdgeInsets.fromLTRB(4, first ? 8 : 20, 4, 8),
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

/// An appointment on the timeline: a calendar icon, "Appointment", the
/// time and doctor, and the record it came from. Opens the appointment.
class _AppointmentEntry extends StatelessWidget {
  const _AppointmentEntry({required this.appointment, this.personName});

  final Appointment appointment;
  final String? personName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = appointment;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final who = [
      for (final s in [a.doctor, a.hospital])
        if (s != null && s.trim().isNotEmpty) s.trim(),
    ].join(' · ');
    return PressScale(
      child: Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openAppointment(context, a.id),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconWell(icon: AppIcons.event),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.l10n.apptSingle, style: theme.textTheme.labelLarge?.copyWith(color: AppColors.primary)),
                    Text(
                      '${formatLongDate(a.date)}, ${a.time == null ? context.l10n.tlTimeNotSet : formatClockTime12(a.time!)}',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: AppColors.navy),
                    ),
                    if (who.isNotEmpty) Text(who, style: theme.textTheme.bodyLarge),
                    if (personName != null) Text(personName!, style: muted),
                    for (final line in appointmentSourceLines(a, l10n: context.l10n)) Text(line, style: muted),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
