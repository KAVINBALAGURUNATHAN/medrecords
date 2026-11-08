import '../../../core/config/app_features.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/app_search_bar.dart';
import '../../../core/widgets/states.dart';
import '../../documents/domain/document_query.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/document_details_screen.dart';
import '../../documents/presentation/widgets/document_card.dart';
import '../../people/application/active_person.dart';
import '../../people/domain/person.dart';
import '../../timeline/presentation/filter_sheet.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../../people/presentation/person_widgets.dart';
import '../../records/domain/record_category.dart';
import '../../../l10n/l10n.dart';
import '../../../core/theme/app_icons.dart';

/// Searches through [DocumentSearch], so a smarter engine can be swapped in
/// later without changing this screen.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _debounce = Duration(milliseconds: 250);

  final _controller = TextEditingController();
  Timer? _timer;
  bool _pending = false;
  String _text = '';
  Stream<List<MedicalDocument>>? _results;
  Stream<List<Person>>? _people;
  /// Whose records are searched: starts on the app's active person (never
  /// everyone's records while one person is active); the chips change it
  /// for this screen only.
  PersonFilter? _chosen;
  PersonFilter get _person => _chosen ?? PersonFilter.all;

  /// Category, hospital, type and date filters (the text is in [_text]).
  /// Starts from the Records filters; changed here for this screen only.
  DocumentQuery? _ownFilters;
  DocumentQuery get _filters => _ownFilters ?? const DocumentQuery();
  set _filters(DocumentQuery value) => _ownFilters = value;
  List<Person>? _peopleNow;
  set _person(PersonFilter value) => _chosen = value;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _people ??= scope.people?.watchAll();
    _chosen ??= scope.people == null ? PersonFilter.all : scope.activePerson.value;
    if (_ownFilters == null) {
      _ownFilters = scope.recordsFilter.value;
      // Filters already chosen in Records show their results straight away.
      if (_filters.hasFilters) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _run(_controller.text.trim()));
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _timer?.cancel();
    if (value.trim().isEmpty && !_filters.hasFilters) {
      setState(() {
        _pending = false;
        _text = '';
        _results = null;
      });
      return;
    }
    setState(() => _pending = true);
    _timer = Timer(_debounce, () => _run(value.trim()));
  }

  Future<void> _openFilters() async {
    // Hospital choices: only those with records of whoever is searched.
    final docs = await AppScope.of(context).documents.watchSummaries(person: _person).first;
    if (!mounted) return;
    final people = _peopleNow;
    final result = await showFilterSheet(
      context,
      _filters,
      hospitalIds: {for (final d in docs) ?d.hospitalId},
      viewing: people == null ? null : activePersonName(_person, people, context.l10n),
    );
    if (result == null || !mounted) return;
    setState(() => _filters = result.withText(''));
    if (_filters.hasFilters || _controller.text.trim().isNotEmpty) {
      _run(_controller.text.trim());
    } else {
      setState(() {
        _text = '';
        _results = null;
      });
    }
  }

  void _run(String text) {
    if (!mounted) return;
    setState(() {
      _pending = false;
      _text = text;
      // Only the chosen person's records are loaded (filtered in SQL).
      _results = AppScope.of(context).search.search(DocumentQuery(text: text, person: _person));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.searchLabel),
        actions: [
          IconButton(
            key: const ValueKey('searchFilters'),
            tooltip: _filters.hasFilters ? context.l10n.tlFilterOn : context.l10n.tlFilterRecords,
            icon: Badge(isLabelVisible: _filters.hasFilters, smallSize: 8, child: const Icon(AppIcons.filterList)),
            onPressed: _openFilters,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: AppSearchBar(
              controller: _controller,
              onChanged: _onChanged,
              autofocus: true,
            ),
          ),
          if (_people != null)
            StreamBuilder<List<Person>>(
              stream: _people,
              builder: (context, snapshot) {
                final people = snapshot.data;
                _peopleNow = people;
                // Never everyone's records: settle a not-yet-chosen person.
                if (people != null && _person.isAll) _chosen = ActivePerson.resolve(_person, people);
                if (people == null || people.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: UnassignedRecordsBuilder(
                    builder: (context, hasUnassigned) => PersonSwitcher(
                      people: people,
                      selected: _person,
                      showUnassigned: offerUnassigned(people: people, hasUnassigned: hasUnassigned, selected: _person),
                      onSelected: (p) {
                        setState(() => _person = p);
                        if (_results != null) _run(_controller.text.trim());
                      },
                    ),
                  ),
                );
              },
            ),
          SizedBox(
            height: 3,
            child: _pending ? const LinearProgressIndicator() : null,
          ),
          Expanded(child: _buildResults()),
        ],
      ),
    );
  }

  Widget _buildResults() {
    if (_results == null) {
      return EmptyState(
        icon: AppIcons.manageSearch,
        title: context.l10n.srchEmptyTitle,
        message: AppFeatures.fileOnlyRecords ? context.l10n.foSearchHint : context.l10n.srchEmptyHint,
      );
    }
    return StreamBuilder<List<MedicalDocument>>(
      stream: _results,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          AppLogger.error('search', snapshot.error!);
          return ErrorState(
            message: context.l10n.srchError,
            onRetry: () => _run(_text),
          );
        }
        final results = snapshot.data?.where((d) => _person.matches(d) && _filters.matches(d)).toList();
        if (results == null) return LoadingState(message: context.l10n.srchSearching);
        if (results.isEmpty) {
          return EmptyState(
            icon: AppIcons.searchOff,
            title: context.l10n.tlNoMatching,
            message: _text.isEmpty ? context.l10n.tlNoMatchFilters : context.l10n.srchNoMatch(_text),
          );
        }
        // Same order and "Date not known" section as the Timeline.
        final items = timelineEntries(results);
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          itemCount: items.length + 1,
          separatorBuilder: (_, i) => SizedBox(height: i == 0 ? 4 : 12),
          itemBuilder: (context, i) {
            if (i == 0) {
              return Semantics(
                liveRegion: true,
                child: Text(
                  context.l10n.srchFound(results.length),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              );
            }
            return switch (items[i - 1]) {
              final DateTime month => _SectionHeader(formatMonthYear(month)),
              UndatedSection() => _SectionHeader(context.l10n.recDateUnknown),
              final MedicalDocument doc => DocumentCard(
                  document: doc,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => DocumentDetailsScreen(document: doc),
                    ),
                  ),
                ),
              _ => const SizedBox.shrink(),
            };
          },
        );
      },
    );
  }
}

/// A month (or "Date not known") heading in the results.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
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
