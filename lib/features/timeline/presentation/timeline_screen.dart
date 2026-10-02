import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/option_chip.dart';
import '../../../core/widgets/states.dart';
import '../../documents/domain/document_query.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/add_record_flow.dart';
import '../../documents/presentation/document_details_screen.dart';
import '../../documents/presentation/widgets/document_card.dart';
import '../../search/presentation/search_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import 'filter_sheet.dart';

class TimelineScreen extends StatefulWidget {
  const TimelineScreen({super.key});

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  Stream<List<MedicalDocument>>? _documents;
  DocumentQuery _filters = const DocumentQuery();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _documents ??= AppScope.of(context).documents.watchAll();
  }

  void _retry() =>
      setState(() => _documents = AppScope.of(context).documents.watchAll());

  Future<void> _addRecord() async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await startAddRecordFlow(context);
    if (saved) {
      messenger.showSnackBar(const SnackBar(content: Text('Record saved')));
    }
  }

  Future<void> _openFilters() async {
    final result = await showFilterSheet(context, _filters);
    if (result != null) setState(() => _filters = result);
  }

  void _push(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MedicalDocument>>(
      stream: _documents,
      builder: (context, snapshot) {
        final all = snapshot.data;
        final hasRecords = all != null && all.isNotEmpty;

        final Widget body;
        if (snapshot.hasError) {
          AppLogger.error('timeline_load', snapshot.error!);
          body = ErrorState(
            message: 'Unable to load your records.',
            onRetry: _retry,
          );
        } else if (all == null) {
          body = const LoadingState();
        } else if (all.isEmpty) {
          body = EmptyState(
            icon: Icons.description_outlined,
            title: 'No medical records yet',
            message: 'Import your first medical document to get started.',
            action: PrimaryButton(
              label: 'Import Document',
              icon: Icons.add,
              onPressed: _addRecord,
            ),
          );
        } else {
          final visible = all.where((d) => _filters.matches(d)).toList();
          body = Column(
            children: [
              if (_filters.hasFilters)
                _ActiveFilters(
                  filters: _filters,
                  resultCount: visible.length,
                  onChanged: (q) => setState(() => _filters = q),
                ),
              Expanded(
                child: visible.isEmpty
                    ? EmptyState(
                        icon: Icons.filter_list_off,
                        title: 'No matching records',
                        message: 'No records match the selected filters.',
                        action: SecondaryButton(
                          label: 'Clear filters',
                          onPressed: () => setState(
                              () => _filters = const DocumentQuery()),
                        ),
                      )
                    : _TimelineList(
                        documents: visible,
                        onOpen: (d) =>
                            _push(DocumentDetailsScreen(document: d)),
                      ),
              ),
            ],
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Medical Records'),
            actions: [
              IconButton(
                tooltip: 'Search',
                icon: const Icon(Icons.search),
                onPressed: () => _push(const SearchScreen()),
              ),
              IconButton(
                tooltip: _filters.hasFilters
                    ? 'Filter records (filters on)'
                    : 'Filter records',
                icon: Badge(
                  isLabelVisible: _filters.hasFilters,
                  smallSize: 8,
                  child: const Icon(Icons.filter_list),
                ),
                onPressed: hasRecords ? _openFilters : null,
              ),
              IconButton(
                tooltip: 'Settings',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => _push(const SettingsScreen()),
              ),
              const SizedBox(width: 4),
            ],
          ),
          floatingActionButton: hasRecords
              ? FloatingActionButton.extended(
                  onPressed: _addRecord,
                  icon: const Icon(Icons.add),
                  label: const Text('Import'),
                  tooltip: 'Import document',
                )
              : null,
          body: body,
        );
      },
    );
  }
}

class _ActiveFilters extends StatelessWidget {
  const _ActiveFilters({
    required this.filters,
    required this.resultCount,
    required this.onChanged,
  });

  final DocumentQuery filters;
  final int resultCount;
  final ValueChanged<DocumentQuery> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (filters.type != null)
                ActiveFilterChip(
                  label: filters.type!.label,
                  onRemove: () => onChanged(filters.withoutType()),
                ),
              if (filters.dateFilter != DateFilter.all)
                ActiveFilterChip(
                  label: dateFilterLabel(filters),
                  onRemove: () => onChanged(filters.withoutDate()),
                ),
              TextButton(
                onPressed: () => onChanged(const DocumentQuery()),
                child: const Text('Clear all'),
              ),
            ],
          ),
          Semantics(
            liveRegion: true,
            child: Text(
              resultCount == 1 ? '1 record' : '$resultCount records',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// Marker for the group of documents that have no document date.
class _UndatedHeader {
  const _UndatedHeader();
}

/// Documents arrive sorted newest first with undated documents last; a
/// month header is shown whenever the month changes, and undated documents
/// are grouped under "Date not specified". The import date is never used
/// as the medical date.
class _TimelineList extends StatelessWidget {
  const _TimelineList({required this.documents, required this.onOpen});

  final List<MedicalDocument> documents;
  final ValueChanged<MedicalDocument> onOpen;

  @override
  Widget build(BuildContext context) {
    final dated = documents.where((d) => d.documentDate != null);
    final undated = documents.where((d) => d.documentDate == null).toList();

    final items = <Object>[];
    DateTime? month;
    for (final doc in dated) {
      final d = doc.documentDate!;
      if (month == null || month.year != d.year || month.month != d.month) {
        month = DateTime(d.year, d.month);
        items.add(month);
      }
      items.add(doc);
    }
    if (undated.isNotEmpty) {
      items.add(const _UndatedHeader());
      items.addAll(undated);
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
      itemCount: items.length,
      itemBuilder: (context, i) => switch (items[i]) {
        final DateTime month =>
          _MonthHeader(label: formatMonthYear(month), first: i == 0),
        _UndatedHeader() =>
          _MonthHeader(label: 'Date not specified', first: i == 0),
        final MedicalDocument doc => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: DocumentCard(document: doc, onTap: () => onOpen(doc)),
          ),
        _ => const SizedBox.shrink(),
      },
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
      padding: EdgeInsets.fromLTRB(4, first ? 8 : 16, 4, 8),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
