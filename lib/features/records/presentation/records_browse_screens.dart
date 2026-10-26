import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/states.dart';
import '../../../l10n/l10n.dart';
import '../../documents/domain/document_query.dart';
import '../../documents/presentation/add_record_flow.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../../people/presentation/person_widgets.dart';
import '../../search/presentation/search_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../timeline/presentation/filter_sheet.dart';
import '../../timeline/presentation/timeline_screen.dart';
import '../application/records_view_mode.dart';
import '../domain/hospital.dart';
import '../domain/record_browse.dart';
import '../domain/record_category.dart';
import 'browse_widgets.dart';
import 'hospitals_settings_screen.dart';
import 'record_labels.dart';
import 'visit_flows.dart';

/// The Records tab: "By category" (default) or "Timeline", remembered.
/// Without the browse data layer (some tests) only the timeline is shown.
class RecordsTab extends StatelessWidget {
  const RecordsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    if (scope.recordsBrowser == null) return const TimelineScreen();
    return ListenableBuilder(
      listenable: scope.recordsView,
      builder: (context, _) => scope.recordsView.value == RecordsView.timeline
          ? const TimelineScreen(header: RecordsModeSwitch())
          : const RecordsByCategoryScreen(),
    );
  }
}

/// "By category | Timeline": two large segments that wrap their words
/// (Tamil at 1.6x) instead of cutting them; the chosen one is marked with
/// a tick as well as colour.
class RecordsModeSwitch extends StatelessWidget {
  const RecordsModeSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final mode = AppScope.of(context).recordsView;
    Widget segment(RecordsView view, String label, IconData icon) {
      final selected = mode.value == view;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          child: Material(
            color: selected ? AppColors.lightBlue : AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.control),
            child: InkWell(
              key: ValueKey('recordsView-${view.name}'),
              borderRadius: BorderRadius.circular(AppRadius.control),
              onTap: () => mode.select(view),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(selected ? AppIcons.check : icon, size: 20, color: AppColors.primary),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                color: selected ? AppColors.navy : AppColors.textSecondary,
                                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      // A little more air under the switch than above it, before the cards.
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.md),
      child: Semantics(
        label: l.recViewSwitchLabel,
        container: true,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.xs),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.control + AppSpacing.xs),
            border: Border.all(color: AppColors.border),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                segment(RecordsView.byCategory, l.recViewByCategory, AppIcons.category),
                const SizedBox(width: AppSpacing.xs),
                segment(RecordsView.timeline, l.recViewTimeline, AppIcons.timeline),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "By category" home. For one person (or Unassigned): the five category
/// tiles. For Everyone: the Family list; tapping a person opens that
/// person's categories on a pushed screen WITHOUT changing the app-wide
/// active person (like Trends opened for a person from a record); the
/// "Viewing" pill is how every tab changes person.
class RecordsByCategoryScreen extends StatefulWidget {
  const RecordsByCategoryScreen({super.key});

  @override
  State<RecordsByCategoryScreen> createState() => _RecordsByCategoryScreenState();
}

class _RecordsByCategoryScreenState extends State<RecordsByCategoryScreen> with ActivePersonState {
  Stream<List<Person>>? _people;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _people ??= AppScope.of(context).people?.watchAll();
  }

  void _push(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return StreamBuilder<List<Person>>(
      stream: _people,
      builder: (context, snap) {
        final people = _people == null ? null : snap.data;
        if (people != null && activePerson.personId != null && !people.any((p) => p.id == activePerson.personId)) {
          reconcilePeople(people);
        }
        final hasFamily = _people != null;
        final filter = hasFamily ? activePerson : PersonFilter.unassigned;
        final name = hasFamily && people != null && !filter.isAll ? activePersonName(filter, people, l) : null;
        final Widget content;
        if (hasFamily && people == null) {
          content = const CardListSkeleton();
        } else if (filter.isAll) {
          content = FamilyList(
            people: people ?? const [],
            onOpen: (f, personName) => _push(PersonRecordsScreen(filter: f, personName: personName)),
          );
        } else {
          content = PersonCategoriesView(key: ValueKey(filter), filter: filter, personName: name);
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(
              name == null ? l.recordsScreenTitle : l.recordsTitleFor(name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              IconButton(
                tooltip: l.searchLabel,
                icon: const Icon(AppIcons.search),
                onPressed: () => _push(const SearchScreen()),
              ),
              PopupMenuButton<VoidCallback>(
                tooltip: l.detMoreOptions,
                icon: const Icon(AppIcons.moreVert),
                onSelected: (f) => f(),
                itemBuilder: (context) => [
                  if (AppScope.of(context).hospitals != null)
                    PopupMenuItem(
                      value: () => _push(const HospitalsSettingsScreen()),
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(AppIcons.hospitalBuilding, color: AppColors.primary),
                        title: Text(l.recHospitalsTitle),
                      ),
                    ),
                  PopupMenuItem(
                    value: () => _push(const SettingsScreen()),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(AppIcons.settings, color: AppColors.primary),
                      title: Text(l.settingsTitle),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 4),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => startAddRecordFlow(context),
            icon: const Icon(AppIcons.add),
            label: Text(l.tlAddRecord),
            tooltip: l.tlAddRecordTooltip,
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (people != null) ActivePersonBar(people: people, selected: activePerson, onSelected: selectPerson),
              if (people != null && filter.isUnassigned) const UnassignedViewingNote(),
              const RecordsModeSwitch(),
              Expanded(child: content),
            ],
          ),
        );
      },
    );
  }
}

/// Everyone: each person with their total and per-category counts, and
/// "Unassigned" when such records exist.
class FamilyList extends StatelessWidget {
  const FamilyList({super.key, required this.people, required this.onOpen});

  final List<Person> people;
  final void Function(PersonFilter filter, String name) onOpen;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final browser = AppScope.of(context).recordsBrowser!;
    return RecordsLoader<List<PersonCategorySummary>>(
      load: browser.everyoneSummary,
      builder: (context, summaries) {
        final theme = Theme.of(context);
        return BrowseList(
          header: [
            Semantics(header: true, child: Text(l.recFamilyTitle, style: AppTheme.sectionTitle)),
            Text(l.recFamilyHint, style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary)),
          ],
          children: [
            for (final s in summaries)
              if (s.personId != null || s.total > 0)
                Builder(builder: (context) {
                  final name = personFilterLabel(s.filter, people, l10n: l);
                  return BrowseTile(
                    key: ValueKey('familyRow-${s.personId ?? 'unassigned'}'),
                    icon: s.personId == null ? AppIcons.personSearch : AppIcons.person,
                    title: name,
                    count: s.total,
                    onTap: () => onOpen(s.filter, name),
                    footer: s.total == 0
                        ? null
                        : Wrap(
                            spacing: AppSpacing.md,
                            runSpacing: AppSpacing.xs,
                            children: [
                              for (final c in RecordCategory.values)
                                if ((s.counts[c] ?? 0) > 0)
                                  Semantics(
                                    label: '${c.label(l)}: ${s.counts[c]}',
                                    excludeSemantics: true,
                                    child: InfoTag(icon: c.icon, label: '${s.counts[c]}', color: AppColors.navy),
                                  ),
                            ],
                          ),
                  );
                }),
          ],
        );
      },
    );
  }
}

/// A family member's (or Unassigned) categories, opened from Everyone.
class PersonRecordsScreen extends StatelessWidget {
  const PersonRecordsScreen({super.key, required this.filter, required this.personName});

  final PersonFilter filter;
  final String personName;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(personName, maxLines: 1, overflow: TextOverflow.ellipsis)),
        body: PersonCategoriesView(filter: filter, personName: personName),
      );
}

class _CategoriesData {
  const _CategoriesData(this.counts, this.suggestions, this.hospitalNames);
  final Map<RecordCategory, int> counts;
  final List<VisitSuggestion> suggestions;
  final Map<int, String> hospitalNames;
}

/// The five category tiles of one person (or the unassigned records), and
/// a "look like one visit" suggestion the user can confirm.
class PersonCategoriesView extends StatefulWidget {
  const PersonCategoriesView({super.key, required this.filter, this.personName});

  final PersonFilter filter;
  final String? personName;

  @override
  State<PersonCategoriesView> createState() => _PersonCategoriesViewState();
}

class _PersonCategoriesViewState extends State<PersonCategoriesView> {
  /// Suggestions closed with "Not now" (this session only).
  final _dismissed = <String>{};

  static String _key(VisitSuggestion s) => '${s.hospitalId}-${s.date.toIso8601String()}';

  Future<_CategoriesData> _load() async {
    final scope = AppScope.of(context);
    final counts = await scope.recordsBrowser!.categoryCounts(widget.filter);
    final personId = widget.filter.personId;
    final visits = scope.hospitalVisits;
    final suggestions =
        personId == null || visits == null ? const <VisitSuggestion>[] : await visits.suggestVisits(personId);
    final names = <int, String>{};
    for (final s in suggestions) {
      if (names.containsKey(s.hospitalId)) continue;
      final h = await scope.hospitals?.findById(s.hospitalId);
      if (h != null) names[s.hospitalId] = h.name;
    }
    return _CategoriesData(counts, suggestions, names);
  }

  void _open(RecordCategory? c) => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => CategoryHospitalsScreen(filter: widget.filter, category: c, personName: widget.personName),
      ));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return RecordsLoader<_CategoriesData>(
      load: _load,
      skeletonCount: 5,
      builder: (context, data) {
        final total = data.counts.values.fold(0, (a, b) => a + b);
        if (total == 0) {
          return EmptyState(icon: AppIcons.folderShared, title: l.recEmptyTitle, message: l.recEmptyHint);
        }
        final suggestion = data.suggestions.where((s) => !_dismissed.contains(_key(s))).firstOrNull;
        return BrowseList(
          header: [
            if (suggestion != null)
              _SuggestionCard(
                suggestion: suggestion,
                hospitalName: data.hospitalNames[suggestion.hospitalId] ?? l.recHospitalUnknown,
                onLink: () => confirmVisitSuggestion(context, suggestion),
                onDismiss: () => setState(() => _dismissed.add(_key(suggestion))),
              ),
          ],
          children: [
            for (final c in RecordCategory.values)
              BrowseTile(
                key: ValueKey('categoryTile-${c.name}'),
                icon: c.icon,
                title: c.label(l),
                lines: [c.hint(l)],
                count: data.counts[c] ?? 0,
                onTap: () => _open(c),
              ),
            // Every category at once, by hospital (not a third mode).
            BrowseTile(
              key: const ValueKey('allByHospitalTile'),
              icon: AppIcons.hospitalBuilding,
              title: l.recByHospitalTitle,
              lines: [l.recByHospitalHint],
              count: total,
              onTap: () => _open(null),
            ),
          ],
        );
      },
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.suggestion,
    required this.hospitalName,
    required this.onLink,
    required this.onDismiss,
  });

  final VisitSuggestion suggestion;
  final String hospitalName;
  final VoidCallback onLink;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Card(
      key: const ValueKey('visitSuggestion'),
      margin: EdgeInsets.zero,
      color: AppColors.lightBlue,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(AppIcons.localHospital, color: AppColors.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l.recSuggestVisit(suggestion.recordCount, hospitalName, formatShortDate(suggestion.date)),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.navy),
                  ),
                ),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpacing.sm,
              children: [
                TextButton(onPressed: onDismiss, child: Text(l.notNow)),
                TextButton(key: const ValueKey('linkSuggestion'), onPressed: onLink, child: Text(l.recLink)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "Kanimozhi · Lab reports · Apollo Hospital" (parts that are known).
String crumbs(List<String?> parts) => [
      for (final p in parts)
        if (p != null && p.isNotEmpty) p,
    ].join(' · ');

/// A drill-down screen's records: all of them, and those matching the
/// Records filters (the same list when no filter is on).
class _Drill {
  const _Drill(this.all, this.shown);
  final List<RecordEntry> all;
  final List<RecordEntry> shown;
}

/// [filter]'s records in [category] (null = every category) at
/// [hospital] (null = any), unfiltered and with the Records [query]
/// applied in SQL. The screen's own category / hospital replace the
/// query's (those filter sections are locked there).
Future<_Drill> _loadDrill(
  RecordsBrowser browser,
  PersonFilter filter,
  DocumentQuery query, {
  RecordCategory? category,
  HospitalRef? hospital,
}) async {
  final all = await browser.entries(filter, category: category, hospital: hospital);
  final on = query.withoutLocked(category: category != null, hospital: hospital != null).hasFilters;
  final shown = !on
      ? all
      : await filteredEntries(
          browser,
          filter,
          query,
          category: category,
          hospital: hospital,
          lockCategory: category != null,
          lockHospital: hospital != null,
        );
  return _Drill(all, shown);
}

/// The filter button of a drill-down screen (a dot while filters are on),
/// opening the Timeline's filter sheet without the sections the screen
/// fixes. The choice is the shared Records filter.
class DrillFilterButton extends StatelessWidget {
  const DrillFilterButton({
    super.key,
    required this.filter,
    required this.category,
    required this.lockHospital,
    this.personName,
  });

  final PersonFilter filter;
  final RecordCategory? category;
  final bool lockHospital;
  final String? personName;

  Future<void> _open(BuildContext context) async {
    final scope = AppScope.of(context);
    final records = scope.recordsFilter;
    // Hospital choices: only those with this person's records here.
    final entries = await scope.recordsBrowser!.entries(filter, category: category);
    if (!context.mounted) return;
    final result = await showFilterSheet(
      context,
      records.value,
      hospitalIds: {for (final e in entries) ?e.hospitalId},
      lockCategory: category != null,
      lockHospital: lockHospital,
      viewing: personName,
    );
    if (result != null) records.value = result;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final on = AppScope.of(context)
        .recordsFilter
        .value
        .withoutLocked(category: category != null, hospital: lockHospital)
        .hasFilters;
    return IconButton(
      key: const ValueKey('drillFilters'),
      tooltip: on ? l.tlFilterOn : l.tlFilterRecords,
      icon: Badge(isLabelVisible: on, smallSize: 8, child: const Icon(AppIcons.filterList)),
      onPressed: () => _open(context),
    );
  }
}

/// The chosen filters above a drill-down list (null when none is on).
Widget? _drillChips(BuildContext context, int count, {required bool lockCategory, required bool lockHospital}) {
  final records = AppScope.of(context).recordsFilter;
  if (!records.value.withoutLocked(category: lockCategory, hospital: lockHospital).hasFilters) return null;
  return ActiveFilters(
    filters: records.value,
    resultCount: count,
    onChanged: (q) => records.value = q,
    lockCategory: lockCategory,
    lockHospital: lockHospital,
    showType: true,
    padding: EdgeInsets.zero,
  );
}

/// Records exist here but none match the filters: the chips, then "No
/// matching records" with Clear filters.
Widget _noMatching(BuildContext context, Widget? chips) {
  final l = context.l10n;
  final records = AppScope.of(context).recordsFilter;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (chips != null)
        Padding(padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.sm, AppSpacing.screen, 0), child: chips),
      Expanded(
        child: EmptyState(
          icon: AppIcons.filterListOff,
          title: l.tlNoMatching,
          message: l.tlNoMatchFilters,
          action: SecondaryButton(label: l.tlClearFilters, onPressed: () => records.value = records.value.cleared()),
        ),
      ),
    ],
  );
}

/// Rebuilds [builder] whenever the shared Records filter changes.
Widget _withFilters(BuildContext context, Widget Function(BuildContext context, DocumentQuery query) builder) {
  final records = AppScope.of(context).recordsFilter;
  return ListenableBuilder(listenable: records, builder: (context, _) => builder(context, records.value));
}

/// Opens one date at one hospital: a single record opens directly,
/// several open [DateRecordsScreen].
Future<void> _openDate(
  BuildContext context, {
  required PersonFilter filter,
  required RecordCategory? category,
  required HospitalRef hospital,
  required DateTime? date,
  required List<RecordEntry> records,
  required String hospitalCrumb,
  String? personName,
}) {
  final l = context.l10n;
  return openRecordsOrSingle(
    context,
    records,
    () => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DateRecordsScreen(
        filter: filter,
        category: category,
        hospital: hospital,
        date: date,
        title: crumbs([hospitalCrumb, if (date != null) formatShortDate(date) else l.recDateUnknown]),
        personName: personName,
      ),
    )),
  );
}

/// Hospitals with records in a category ([category] null = every
/// category: "All records by hospital"), "Hospital not known" last.
/// Differently named hospitals are never merged. A hospital with one
/// date skips the dates list (and one record there opens that record).
class CategoryHospitalsScreen extends StatelessWidget {
  const CategoryHospitalsScreen({super.key, required this.filter, required this.category, this.personName});

  final PersonFilter filter;

  /// Null = every category.
  final RecordCategory? category;
  final String? personName;

  String _title(AppLocalizations l) => category?.label(l) ?? l.recByHospitalTitle;

  void _open(BuildContext context, HospitalBucket b, List<RecordEntry> entries) {
    final l = context.l10n;
    final ref = b.isUnknown ? const HospitalRef.unknown() : HospitalRef.hospital(b.hospitalId!);
    final groups = dateGroupsIn(entries, ref);
    if (groups.length == 1) {
      final date = groups.single.date;
      _openDate(
        context,
        filter: filter,
        category: category,
        hospital: ref,
        date: date,
        records: recordsAt(entries, ref, date),
        hospitalCrumb: crumbs([personName, _title(l), bucketName(b, l)]),
        personName: personName,
      );
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => HospitalDatesScreen(
        filter: filter,
        category: category,
        hospital: ref,
        hospitalName: bucketName(b, l),
        personName: personName,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final browser = AppScope.of(context).recordsBrowser!;
    return _withFilters(context, (context, query) => Scaffold(
      appBar: CrumbTitle.of(context, crumbs([personName, _title(l)]), actions: 1).appBar(actions: [
        DrillFilterButton(filter: filter, category: category, lockHospital: false, personName: personName),
      ]),
      body: RecordsLoader<_Drill>(
        reloadOn: query,
        load: () => _loadDrill(browser, filter, query, category: category),
        builder: (context, data) {
          final chips = _drillChips(context, data.shown.length, lockCategory: category != null, lockHospital: false);
          if (data.all.isEmpty) {
            return category == null
                ? EmptyState(icon: AppIcons.hospitalBuilding, title: l.recEmptyTitle, message: l.recEmptyHint)
                : EmptyState(icon: category!.icon, title: l.recEmptyCategory, message: l.recEmptyCategoryHint);
          }
          if (data.shown.isEmpty) return _noMatching(context, chips);
          final buckets = hospitalBucketsOf(data.shown);
          return BrowseList(
            header: [?chips],
            children: [
              for (final b in buckets)
                Builder(builder: (context) {
                  final groups = dateGroupsIn(
                    data.shown,
                    b.isUnknown ? const HospitalRef.unknown() : HospitalRef.hospital(b.hospitalId!),
                  );
                  // One date: that date plainly; several: the latest.
                  final String? when = groups.length == 1
                      ? (groups.single.date == null ? l.recDateUnknown : formatShortDate(groups.single.date!))
                      : (b.latestDate == null ? null : l.recLatest(formatShortDate(b.latestDate!)));
                  return BrowseTile(
                    key: ValueKey('hospitalTile-${b.hospitalId ?? 'unknown'}'),
                    icon: b.isUnknown ? AppIcons.help : AppIcons.hospitalBuilding,
                    iconColor: b.isUnknown ? AppColors.amber : AppColors.primary,
                    iconBackground: b.isUnknown ? AppColors.amberSoft : AppColors.lightBlue,
                    title: bucketName(b, l),
                    lines: [
                      if (b.isUnknown) l.recHospitalUnknownHint,
                      if (!b.isUnknown && b.location != null) b.location!,
                      l.recCount(b.recordCount),
                      ?when,
                    ],
                    onTap: () => _open(context, b, data.shown),
                  );
                }),
            ],
          );
        },
      ),
    ));
  }
}

/// One hospital in a category ([category] null = every category): dates
/// newest first ("Date not known" last), each with the kind of date and,
/// for two or more records, "Create visit from these records". A date
/// with one record opens it.
class HospitalDatesScreen extends StatelessWidget {
  const HospitalDatesScreen({
    super.key,
    required this.filter,
    required this.category,
    required this.hospital,
    required this.hospitalName,
    this.personName,
  });

  final PersonFilter filter;

  /// Null = every category.
  final RecordCategory? category;
  final HospitalRef hospital;
  final String hospitalName;
  final String? personName;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final browser = AppScope.of(context).recordsBrowser!;
    final title = crumbs([personName, category?.label(l) ?? l.recByHospitalTitle, hospitalName]);
    final crumb = CrumbTitle.of(context, title, actions: 1);
    return _withFilters(context, (context, query) => Scaffold(
      appBar: crumb.appBar(actions: [
        DrillFilterButton(filter: filter, category: category, lockHospital: true, personName: personName),
      ]),
      body: RecordsLoader<_Drill>(
        reloadOn: query,
        load: () => _loadDrill(browser, filter, query, category: category, hospital: hospital),
        builder: (context, data) {
          final entries = data.shown;
          final chips = _drillChips(context, entries.length, lockCategory: category != null, lockHospital: true);
          if (data.all.isEmpty) {
            return EmptyState(icon: AppIcons.hospitalBuilding, title: l.recEmptyHere, message: l.recEmptyHereHint);
          }
          if (entries.isEmpty) return _noMatching(context, chips);
          final groups = dateGroupsIn(entries, hospital);
          return BrowseList(
            // The bar names the hospital; in full here only if it is cut.
            header: [if (crumb.truncated) _CrumbLine(title), ?chips],
            children: [
              for (final g in groups)
                Builder(builder: (context) {
                  final records = recordsAt(entries, hospital, g.date);
                  final kinds = ({for (final r in records) r.relevantDate.kind}.toList()
                        ..sort((a, b) => a.index.compareTo(b.index)))
                      .map((k) => dateKindLabel(k, l))
                      .join(' / ');
                  return BrowseTile(
                    key: ValueKey('dateGroup-${g.date?.toIso8601String() ?? 'unknown'}'),
                    icon: g.isUnknown ? AppIcons.eventBusy : AppIcons.calendarToday,
                    iconColor: g.isUnknown ? AppColors.amber : AppColors.primary,
                    iconBackground: g.isUnknown ? AppColors.amberSoft : AppColors.lightBlue,
                    title: g.isUnknown ? l.recDateUnknown : formatLongDate(g.date!),
                    lines: [g.isUnknown ? l.recDateUnknownHint : kinds, l.recCount(g.recordCount)],
                    onTap: () => _openDate(
                      context,
                      filter: filter,
                      category: category,
                      hospital: hospital,
                      date: g.date,
                      records: records,
                      hospitalCrumb: title,
                      personName: personName,
                    ),
                    footer: _CreateVisitButton.maybe(
                      context,
                      filter: filter,
                      hospital: hospital,
                      date: g.date,
                      records: records,
                    ),
                  );
                }),
            ],
          );
        },
      ),
    ));
  }
}

/// The full breadcrumb, in small text, when the app bar had to cut it.
class _CrumbLine extends StatelessWidget {
  const _CrumbLine(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        key: const ValueKey('fullCrumb'),
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
      );
}

/// "Create visit from these records": only for two or more records of a
/// person on a known date, some not yet in a visit. (One record is added
/// to a visit from its own details.)
class _CreateVisitButton extends StatelessWidget {
  const _CreateVisitButton._({
    required this.personId,
    required this.hospital,
    required this.date,
    required this.records,
  });

  static Widget? maybe(
    BuildContext context, {
    required PersonFilter filter,
    required HospitalRef hospital,
    required DateTime? date,
    required List<RecordEntry> records,
  }) {
    final personId = filter.personId;
    final can = personId != null &&
        date != null &&
        records.length >= 2 &&
        records.any((r) => r.hospitalVisitId == null) &&
        AppScope.of(context).hospitalVisits != null;
    if (!can) return null;
    return _CreateVisitButton._(personId: personId, hospital: hospital, date: date, records: records);
  }

  final int personId;
  final HospitalRef hospital;
  final DateTime date;
  final List<RecordEntry> records;

  @override
  Widget build(BuildContext context) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          key: ValueKey('createVisit-${date.toIso8601String()}'),
          onPressed: () => createVisitFromEntries(
            context,
            personId: personId,
            hospitalId: hospital.id,
            date: date,
            entries: records,
          ),
          icon: const Icon(AppIcons.add),
          label: Text(context.l10n.recCreateVisit),
        ),
      );
}

class _DateRecords {
  const _DateRecords(this.all, this.entries, this.visitNames);

  /// Every record on the date here (before the filters).
  final List<RecordEntry> all;
  final List<RecordEntry> entries;
  final Map<int, String> visitNames;
}

/// The records on one date at one hospital ([category] null = every
/// category; the cards then name their category). The bar names both, so
/// the cards leave out their hospital and date lines. Several records on
/// the same date are all listed with their details to choose from.
class DateRecordsScreen extends StatelessWidget {
  const DateRecordsScreen({
    super.key,
    required this.filter,
    required this.category,
    required this.hospital,
    required this.date,
    required this.title,
    this.personName,
  });

  final PersonFilter filter;

  /// Null = every category.
  final RecordCategory? category;
  final HospitalRef hospital;
  final DateTime? date;
  final String title;
  final String? personName;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scope = AppScope.of(context);
    final crumb = CrumbTitle.of(context, title, actions: 1);
    return _withFilters(context, (context, query) => Scaffold(
      appBar: crumb.appBar(actions: [
        DrillFilterButton(filter: filter, category: category, lockHospital: true, personName: personName),
      ]),
      body: RecordsLoader<_DateRecords>(
        reloadOn: query,
        load: () async {
          final drill = await _loadDrill(scope.recordsBrowser!, filter, query, category: category, hospital: hospital);
          final all = recordsAt(drill.all, hospital, date);
          final entries = recordsAt(drill.shown, hospital, date);
          final names = await loadVisitNames(scope, [for (final e in entries) ?e.hospitalVisitId], l);
          return _DateRecords(all, entries, names);
        },
        builder: (context, data) {
          final chips = _drillChips(context, data.entries.length, lockCategory: category != null, lockHospital: true);
          if (data.all.isEmpty) {
            return EmptyState(icon: AppIcons.description, title: l.recEmptyHere, message: l.recEmptyHereHint);
          }
          if (data.entries.isEmpty) return _noMatching(context, chips);
          final create = _CreateVisitButton.maybe(
            context,
            filter: filter,
            hospital: hospital,
            date: date,
            records: data.entries,
          );
          return BrowseList(
            header: [
              if (crumb.truncated) _CrumbLine(title),
              ?chips,
              ?create,
            ],
            children: [
              for (final e in data.entries)
                RecordEntryCard(
                  entry: e,
                  inHospitalDateContext: true,
                  showCategory: category == null,
                  visitName: e.hospitalVisitId == null ? null : data.visitNames[e.hospitalVisitId],
                  onOpenVisit: e.hospitalVisitId == null ? null : () => openVisit(context, e.hospitalVisitId!),
                ),
            ],
          );
        },
      ),
    ));
  }
}
