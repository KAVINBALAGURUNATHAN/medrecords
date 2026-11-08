import '../../../core/config/app_features.dart';
import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/medical_disclaimer.dart';
import '../../../core/widgets/option_chip.dart';
import '../../../core/widgets/states.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/add_record_flow.dart';
import '../../people/application/active_person.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../domain/test_groups.dart';
import '../domain/test_summary.dart';
import 'health_insights_widgets.dart';
import 'medicines_taken_view.dart';
import 'test_result_widgets.dart';
import '../../../l10n/l10n.dart';

/// Health -> Health Insights: one person's measurements as data, not as
/// documents. A compact overview (reports, tests, latest report date,
/// tests outside their own report's range), results outside their report's
/// range, changes over time (tests with numeric results on two or more
/// dates), then the latest result of every test grouped by body area
/// (collapsible). Each test opens its full history and chart; each result
/// opens its source report in Records. Whole reports are browsed in
/// Records and dates in Timeline, not here. Values are shown as written,
/// never interpreted.
class TrendsScreen extends StatefulWidget {
  const TrendsScreen({super.key, this.initialPerson});

  /// Whose results to show first (null: the app-wide active person).
  /// "Everyone" picks the first person (or Unassigned): results of
  /// different people are never mixed.
  final PersonFilter? initialPerson;

  @override
  State<TrendsScreen> createState() => _TrendsScreenState();
}

class _TrendsScreenState extends State<TrendsScreen> with ActivePersonState {
  PersonFilter get _selected => activePerson;

  @override
  void initState() {
    super.initState();
    overridePerson(widget.initialPerson);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Stream<List<MedicalDocument>>? _documents;

  /// Whose documents [_documents] loads (filtered in SQL, with their lab
  /// results): never another person's values.
  PersonFilter? _documentsFor;
  Stream<List<Person>>? _people;

  Stream<List<MedicalDocument>> _documentsOf(PersonFilter person) {
    if (_documents == null || _documentsFor != person) {
      _documentsFor = person;
      _documents = watchTestDocuments(AppScope.of(context).documents, person);
    }
    return _documents!;
  }

  final _search = TextEditingController();
  TestResultsFilter _filter = const TestResultsFilter();

  /// Groups the user opened or closed (kept while the screen is open).
  /// Groups not in here use [_defaultExpanded].
  final Map<TestGroup, bool> _expanded = {};

  /// Opened / closed while searching; cleared when the search changes,
  /// so groups with matches open again.
  final Map<TestGroup, bool> _searchExpanded = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _people ??= scope.people?.watchAll();
  }

  // View of the last (documents, person, filter): rebuilds without new
  // data reuse it.
  List<MedicalDocument>? _viewDocs;
  PersonFilter? _viewPerson;
  TestResultsFilter? _viewFilter;
  AppLocalizations? _viewL10n;
  TestResultsView _view = const TestResultsView(tests: [], undated: [], hasAnyResult: false);

  TestResultsView _viewFor(List<MedicalDocument> all, PersonFilter person) {
    final l = context.l10n;
    if (!identical(all, _viewDocs) || person != _viewPerson || !identical(_filter, _viewFilter) || l != _viewL10n) {
      _viewDocs = all;
      _viewPerson = person;
      _viewFilter = _filter;
      _viewL10n = l;
      _view = buildTestResults(
        all.where(person.matches).toList(),
        filter: _filter,
        now: appNow(),
        groupName: (g) => testGroupName(l, g),
      );
    }
    return _view;
  }

  /// All groups open for a short list (12 tests or fewer); otherwise only
  /// groups with a test outside its range. While searching, every group
  /// shown has a match and is open.
  bool _isExpanded(TestResultsView view, TestGroupSection section) {
    if (_filter.query.trim().isNotEmpty) return _searchExpanded[section.group] ?? true;
    return _expanded[section.group] ?? (view.tests.length <= 12 || section.hasOutOfRange);
  }

  void _toggle(TestResultsView view, TestGroupSection section) {
    final open = !_isExpanded(view, section);
    setState(() => (_filter.query.trim().isNotEmpty ? _searchExpanded : _expanded)[section.group] = open);
  }

  void _openTest(BuildContext context, TestSummary t, PersonFilter person) =>
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => TestResultDetailScreen(testKey: t.key, person: person),
      ));

  /// [person]'s name, when it is one family member.
  String? _nameOf(List<Person>? people, PersonFilter person) {
    final id = person.personId;
    if (people == null || id == null) return null;
    return people.where((p) => p.id == id).firstOrNull?.name;
  }

  /// The person actually shown.
  PersonFilter _effective(List<Person>? people) {
    if (people == null) return PersonFilter.all; // no family members feature
    // Results of different people are never mixed: the same default as
    // every tab (first family member, or Unassigned with none).
    return ActivePerson.resolve(_selected, people);
  }

  void _setFilter(TestResultsFilter f) => setState(() {
        if (f.query != _filter.query) _searchExpanded.clear();
        _filter = f;
      });

  void _clearFilters() {
    _search.clear();
    _setFilter(const TestResultsFilter());
  }

  Future<void> _pickCustomRange() async {
    final now = appNow();
    final from = _filter.from, to = _filter.to;
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: now.add(const Duration(days: 365)),
      initialDateRange: (from != null && to != null) ? DateTimeRange(start: from, end: to) : null,
      helpText: context.l10n.tlSelectDateRange,
    );
    if (range == null || !mounted) return;
    _setFilter(TestResultsFilter(query: _filter.query, dates: TestDateFilter.custom, from: range.start, to: range.end));
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    if (AppFeatures.fileOnlyRecords) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.trendsTitle)),
        body: scope.doseLog == null || scope.medicines == null
            ? Center(child: Text(context.l10n.trendsMedicinesTakenTab))
            : const MedicinesTakenView(),
      );
    }
    if (scope.doseLog == null || scope.medicines == null) {
      return Scaffold(appBar: AppBar(title: Text(context.l10n.trendsTitle)), body: _labBody(context));
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.l10n.trendsTitle),
          bottom: TabBar(
            tabs: [
              Tab(icon: const Icon(AppIcons.insights), text: context.l10n.trendsTestResultsTab, iconMargin: const EdgeInsets.only(bottom: 2)),
              Tab(
                icon: const Icon(AppIcons.medication),
                text: context.l10n.trendsMedicinesTakenTab,
                iconMargin: const EdgeInsets.only(bottom: 2),
              ),
            ],
          ),
        ),
        body: TabBarView(children: [_labBody(context), const MedicinesTakenView()]),
      ),
    );
  }

  Widget _labBody(BuildContext context) {
    return StreamBuilder<List<Person>>(
      stream: _people,
      builder: (context, peopleSnap) {
        final people = _people == null ? null : peopleSnap.data;
        if (_people != null && people == null) return const LoadingState();
        final person = _effective(people);
        return StreamBuilder<List<MedicalDocument>>(
          stream: _documentsOf(person),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              AppLogger.error('trends_load', snapshot.error!);
              // Retry starts a new query.
              return ErrorState(
                message: context.l10n.trendsLoadError,
                onRetry: () => setState(() => _documents = null),
              );
            }
            final all = snapshot.data;
            if (all == null) return const LoadingState();
            final view = _viewFor(all, person);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (people != null)
                  ActivePersonBar(
                    people: people,
                    selected: person,
                    onSelected: selectPerson,
                    padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 4, AppSpacing.screen, 8),
                  ),
                Expanded(
                  child: !view.hasAnyResult
                      ? EmptyState(
                          icon: AppIcons.science,
                          title: context.l10n.trendsEmptyTitle,
                          message: context.l10n.trendsEmptyMessage,
                          action: PrimaryButton(
                            label: context.l10n.trendsAddRecord,
                            icon: AppIcons.add,
                            onPressed: () => startAddRecordFlow(context),
                          ),
                        )
                      : _resultsList(context, view, person, _nameOf(people, person)),
                ),
                const SafeArea(
                  top: false,
                  child: MedicalDisclaimer(padding: EdgeInsets.fromLTRB(16, 4, 16, 8)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _resultsList(BuildContext context, TestResultsView view, PersonFilter person, String? personName) {
    final l = context.l10n;
    // Display names shared by two tests (other unit or specimen) get a
    // line saying which one it is.
    final nameCounts = <String, int>{};
    for (final t in view.tests) {
      nameCounts.update(t.name.toLowerCase(), (n) => n + 1, ifAbsent: () => 1);
    }
    bool showWhich(TestSummary t) => (nameCounts[t.name.toLowerCase()] ?? 0) > 1;
    final nothing = view.tests.isEmpty;
    final overview = view.overview;
    final items = <WidgetBuilder>[
      (_) => _filters(context),
      if (overview.reports > 0) (_) => InsightsOverview(overview: overview),
      // One report: nothing to compare yet, said once.
      if (!nothing && overview.reports == 1)
        (_) => Padding(
              key: const ValueKey('oneReportNote'),
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: InsightsNote(personName == null ? l.trendsOneReportNoteNoName : l.trendsOneReportNote(personName)),
            ),
      if (nothing)
        (_) => Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: EmptyState(
                icon: AppIcons.searchOff,
                title: l.trendsNoMatchTitle,
                message: l.trendsNoMatchMessage,
                action: SecondaryButton(label: l.trendsClearFilters, icon: AppIcons.close, onPressed: _clearFilters),
              ),
            ),
      if (view.outOfRange.isNotEmpty) ...[
        (_) => InsightsSectionTitle(l.trendsOutsideTitle, hint: l.trendsOutsideHint),
        (_) => InsightsCard(
              key: const ValueKey('outsideRangeSection'),
              children: [
                for (final t in view.outOfRange)
                  OutsideRangeRow(key: ValueKey('outside-${t.key}'), summary: t, onOpen: () => _openTest(context, t, person)),
              ],
            ),
      ],
      if (view.changes.isNotEmpty) ...[
        (_) => InsightsSectionTitle(l.trendsChangesTitle, hint: l.trendsChangesHint),
        (_) => InsightsCard(
              key: const ValueKey('changesSection'),
              children: [
                for (final t in view.changes)
                  ChangeOverTimeTile(key: ValueKey('change-${t.key}'), summary: t, onOpen: () => _openTest(context, t, person)),
              ],
            ),
      ],
      if (!nothing) (_) => InsightsSectionTitle(l.trendsLatestResultsTitle),
      for (final section in view.groups)
        (_) => TestGroupView(
              section: section,
              expanded: _isExpanded(view, section),
              onToggle: () => _toggle(view, section),
              cardBuilder: (context, t) => LatestResultRow(
                key: ValueKey('test-${t.key}'),
                summary: t,
                showWhich: showWhich(t),
                onOpen: () => _openTest(context, t, person),
              ),
            ),
      if (!nothing) (_) => const TrendsFootnote(),
    ];
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.xxl),
      itemCount: items.length,
      itemBuilder: (context, i) => items[i](context),
    );
  }

  Widget _filters(BuildContext context) {
    final l = context.l10n;
    final f = _filter;
    String customLabel() {
      if (f.dates != TestDateFilter.custom || f.from == null || f.to == null) return l.dateFilterCustom;
      return '${formatShortDate(f.from!, locale: l.localeName)} – ${formatShortDate(f.to!, locale: l.localeName)}';
    }

    void dates(TestDateFilter d) => _setFilter(TestResultsFilter(query: f.query, dates: d));
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('testSearch'),
            controller: _search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              prefixIcon: const Icon(AppIcons.search),
              hintText: l.trendsSearchHint,
              suffixIcon: f.query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l.clearSearch,
                      icon: const Icon(AppIcons.close),
                      onPressed: () {
                        _search.clear();
                        _setFilter(TestResultsFilter(dates: f.dates, from: f.from, to: f.to));
                      },
                    ),
            ),
            onChanged: (q) => _setFilter(TestResultsFilter(query: q, dates: f.dates, from: f.from, to: f.to)),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              OptionChip(
                label: l.dateFilterAll,
                selected: f.dates == TestDateFilter.all,
                onSelected: () => dates(TestDateFilter.all),
              ),
              OptionChip(
                label: l.trendsLast6Months,
                selected: f.dates == TestDateFilter.last6Months,
                onSelected: () => dates(TestDateFilter.last6Months),
              ),
              OptionChip(
                label: l.trendsLast12Months,
                selected: f.dates == TestDateFilter.last12Months,
                onSelected: () => dates(TestDateFilter.last12Months),
              ),
              OptionChip(
                label: customLabel(),
                icon: AppIcons.dateRange,
                selected: f.dates == TestDateFilter.custom,
                onSelected: _pickCustomRange,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Full history of one test of one person: latest result, chart (numeric
/// results in its one unit on two or more dates), then every result newest
/// first (undated last), each opening its source report; the same test in
/// other units is linked, never mixed in.
class TestResultDetailScreen extends StatefulWidget {
  const TestResultDetailScreen({super.key, required this.testKey, required this.person});

  /// [testKeyOf] of the test.
  final String testKey;
  final PersonFilter person;

  @override
  State<TestResultDetailScreen> createState() => _TestResultDetailScreenState();
}

class _TestResultDetailScreenState extends State<TestResultDetailScreen> {
  Stream<List<MedicalDocument>>? _documents;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Only this person's documents and lab results are loaded.
    // Reports with a shared test are loaded in full for their panel heading
    // ([watchTestDocuments]), so the group matches Health.
    _documents ??= watchTestDocuments(AppScope.of(context).documents, widget.person);
  }

  void _openOther(TestSummary t) => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => TestResultDetailScreen(testKey: t.key, person: widget.person),
      ));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return StreamBuilder<List<MedicalDocument>>(
      stream: _documents,
      builder: (context, snapshot) {
        final all = snapshot.data;
        Widget body;
        if (snapshot.hasError) {
          AppLogger.error('trends_detail_load', snapshot.error!);
          body = ErrorState(
            message: l.trendsLoadError,
            onRetry: () => setState(() => _documents = watchTestDocuments(AppScope.of(context).documents, widget.person)),
          );
        } else if (all == null) {
          body = const LoadingState();
        } else {
          final view = buildTestResults(all.where(widget.person.matches).toList(), now: appNow());
          final summary = view.tests.where((t) => t.key == widget.testKey).firstOrNull;
          body = summary == null
              // The results were deleted or moved to another person.
              ? EmptyState(icon: AppIcons.science, title: l.trendsEmptyTitle, message: l.trendsEmptyMessage)
              : TestHistoryList(
                  summary: summary,
                  group: view.groupOf[widget.testKey],
                  otherUnits: view.otherUnitsOf(summary),
                  onOpenOther: _openOther,
                );
        }
        // The test's name (it can be long) is shown in full, wrapped, as the
        // first line of the page instead of in the app bar.
        return Scaffold(
          appBar: AppBar(title: Text(l.trendsTestResultsTab)),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: body),
              const SafeArea(
                top: false,
                child: MedicalDisclaimer(padding: EdgeInsets.fromLTRB(16, 4, 16, 8)),
              ),
            ],
          ),
        );
      },
    );
  }
}
