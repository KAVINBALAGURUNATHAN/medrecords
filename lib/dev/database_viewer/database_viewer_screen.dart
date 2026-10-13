// DEVELOPMENT-ONLY TOOL.
//
// Shows the real contents of the app's SQLite database. Only reachable from
// Settings in debug builds; the screen also refuses to render outside debug
// builds as a second safeguard. Nothing shown here is logged or uploaded.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/security/app_logger.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_search_bar.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/states.dart';
import '../../features/documents/presentation/document_viewer_screen.dart';
import 'database_inspector.dart';
import 'database_viewer_scope.dart';

class DatabaseViewerScreen extends StatefulWidget {
  const DatabaseViewerScreen({super.key});

  @override
  State<DatabaseViewerScreen> createState() => _DatabaseViewerScreenState();
}

class _DatabaseViewerScreenState extends State<DatabaseViewerScreen> {
  final _search = TextEditingController();

  DatabaseInspector? _inspector;
  List<DbTable>? _tables;
  DbTable? _selected;
  List<DbRow>? _rows;
  bool _loading = true;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inspector == null) {
      _inspector = DatabaseViewerScope.maybeOf(context);
      if (_inspector != null) _refresh();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final tables = await _inspector!.tables();
      final selected = tables
              .where((t) => t.name == _selected?.name)
              .firstOrNull ??
          tables.firstOrNull;
      final rows = selected == null ? <DbRow>[] : await _inspector!.rows(selected);
      if (!mounted) return;
      setState(() {
        _tables = tables;
        _selected = selected;
        _rows = rows;
        _loading = false;
      });
    } catch (e) {
      AppLogger.error('db_viewer_load', e);
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  void _select(DbTable table) {
    _selected = table;
    _search.clear();
    _refresh();
  }

  List<DbRow> get _visibleRows {
    final rows = _rows ?? const <DbRow>[];
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return rows;
    return rows
        .where((r) => r.values.values
            .any((v) => _display(v).toLowerCase().contains(q)))
        .toList();
  }

  Future<void> _openRow(DbRow row) async {
    final deleted = await showModalBottomSheet<bool>(sheetAnimationStyle: AppMotion.sheetStyle, 
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (context, controller) => _RowDetails(
          inspector: _inspector!,
          table: _selected!,
          row: row,
          scrollController: controller,
        ),
      ),
    );
    if (deleted == true) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    // Second safeguard: never render database contents outside debug builds.
    if (!kDebugMode || _inspector == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Database Viewer')),
        body: const ErrorState(message: 'Not available in this build.'),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.card,
      appBar: AppBar(
        backgroundColor: AppColors.card,
        title: const Text('Database Viewer'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(AppIcons.refresh),
            onPressed: _loading ? null : _refresh,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_failed) {
      return ErrorState(message: 'Unable to read the database.', onRetry: _refresh);
    }
    final tables = _tables;
    if (tables == null) return const LoadingState(message: 'Reading database…');

    final table = _selected;
    final rows = _visibleRows;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        const _DevBanner(),
        const SizedBox(height: 16),
        const SectionHeader('Tables'),
        if (tables.isEmpty)
          const Text('The database has no tables.')
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in tables)
                ChoiceChip(
                  label: Text('${t.name}  ·  ${t.rowCount} rows'),
                  selected: t.name == table?.name,
                  onSelected: (_) => _select(t),
                ),
            ],
          ),
        if (table != null) ...[
          const SizedBox(height: 16),
          _SchemaCard(table: table),
          const SizedBox(height: 16),
          AppSearchBar(
            controller: _search,
            hintText: 'Search ${table.name}…',
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  _search.text.trim().isEmpty
                      ? '${table.rowCount} rows'
                          '${table.rowCount > DatabaseInspector.rowLimit ? ' (showing newest ${DatabaseInspector.rowLimit})' : ''}'
                      : '${rows.length} matching rows',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (_loading)
                const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  table.rowCount == 0 ? 'This table is empty.' : 'No rows match.',
                ),
              ),
            )
          else
            _RowsTable(table: table, rows: rows, onOpen: _openRow),
        ],
      ],
    );
  }
}

class _DevBanner extends StatelessWidget {
  const _DevBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(AppIcons.developerMode, color: AppColors.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              'Development only. Live contents of ${DatabaseInspector.fileName}, '
              'read through the app\'s own database connection. Not included '
              'in release builds.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _SchemaCard extends StatelessWidget {
  const _SchemaCard({required this.table});

  final DbTable table;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        title: Text('Schema · ${table.columns.length} columns'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final c in table.columns)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text.rich(TextSpan(children: [
                TextSpan(
                  text: c.name,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
                TextSpan(
                  text: '  ${c.sqlType}'
                      '${c.primaryKey ? ' · PRIMARY KEY' : ''}'
                      '${c.notNull ? ' · NOT NULL' : ''}'
                      '${c.isDateTime ? ' · DateTime (Unix seconds)' : ''}',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ])),
            ),
        ],
      ),
    );
  }
}

/// All columns, scrolling horizontally. Tap a row for full details.
class _RowsTable extends StatelessWidget {
  const _RowsTable({required this.table, required this.rows, required this.onOpen});

  final DbTable table;
  final List<DbRow> rows;
  final ValueChanged<DbRow> onOpen;

  @override
  Widget build(BuildContext context) {
    const mono = TextStyle(fontFamily: 'monospace', fontSize: 13);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          showCheckboxColumn: false,
          headingRowColor: const WidgetStatePropertyAll(AppColors.lightBlue),
          headingTextStyle: const TextStyle(
            fontFamily: 'monospace',
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
          border: const TableBorder(
            horizontalInside: BorderSide(color: AppColors.border),
          ),
          columns: [for (final c in table.columns) DataColumn(label: Text(c.name))],
          rows: [
            for (final row in rows)
              DataRow(
                onSelectChanged: (_) => onOpen(row),
                cells: [
                  for (final c in table.columns)
                    DataCell(ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 220),
                      child: Text(
                        _display(row.values[c.name]),
                        style: mono,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    )),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _RowDetails extends StatefulWidget {
  const _RowDetails({
    required this.inspector,
    required this.table,
    required this.row,
    required this.scrollController,
  });

  final DatabaseInspector inspector;
  final DbTable table;
  final DbRow row;
  final ScrollController scrollController;

  @override
  State<_RowDetails> createState() => _RowDetailsState();
}

class _RowDetailsState extends State<_RowDetails> {
  bool _busy = false;

  Future<void> _viewOriginal() async {
    setState(() => _busy = true);
    try {
      final doc = await widget.inspector.documentFor(widget.table, widget.row);
      if (!mounted) return;
      setState(() => _busy = false);
      if (doc == null) {
        await showErrorDialog(context,
            title: 'Unable to open this document.',
            message: 'The record no longer exists.',
            canRetry: false);
        return;
      }
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => DocumentViewerScreen(document: doc),
      ));
    } catch (e) {
      AppLogger.error('db_viewer_open', e);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final isDocument = widget.inspector.isDocumentsTable(widget.table);
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Delete this row?',
      message: isDocument
          ? 'Deletes this record through the app\'s repository: the row is '
              'removed from "${widget.table.name}" and the stored document '
              'file is deleted from app storage. This cannot be undone.'
          : 'Deletes rowid ${widget.row.rowId} from "${widget.table.name}". '
              'This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.inspector.deleteRow(widget.table, widget.row);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      AppLogger.error('db_viewer_delete', e);
      if (!mounted) return;
      setState(() => _busy = false);
      await showErrorDialog(context,
          title: 'Unable to delete this row.', canRetry: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final json = const JsonEncoder.withIndent('  ').convert({
      for (final e in widget.row.values.entries) e.key: _jsonValue(e.value),
    });
    final isDocument = widget.inspector.isDocumentsTable(widget.table);

    return ListView(
      controller: widget.scrollController,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        Text(
          '${widget.table.name} · rowid ${widget.row.rowId}',
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        const SectionHeader('All fields'),
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, c) in widget.table.columns.indexed) ...[
                  if (i > 0) const Divider(),
                  _FieldRow(column: c, value: widget.row.values[c.name]),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        const SectionHeader('JSON'),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: AppColors.border),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SelectableText(
              json,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            ),
          ),
        ),
        const SizedBox(height: 24),
        if (isDocument) ...[
          PrimaryButton(
            label: 'View Original Document',
            icon: AppIcons.openInNew,
            onPressed: _busy ? null : _viewOriginal,
          ),
          const SizedBox(height: 8),
        ],
        if (kDebugMode)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.errorStrong,
              side: const BorderSide(color: AppColors.error),
            ),
            onPressed: _busy ? null : _delete,
            icon: const Icon(AppIcons.delete),
            label: const Text('Delete row'),
          ),
      ],
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.column, required this.value});

  final DbColumn column;
  final Object? value;

  @override
  Widget build(BuildContext context) {
    final decoded = column.isDateTime ? _decodeDateTime(value) : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${column.name}  (${column.sqlType})',
            style: const TextStyle(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          SelectableText(
            _display(value),
            style: TextStyle(
              fontFamily: 'monospace',
              color: value == null ? AppColors.textSecondary : AppColors.text,
              fontStyle: value == null ? FontStyle.italic : null,
            ),
          ),
          if (decoded != null)
            Text('= $decoded', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

String _display(Object? v) => switch (v) {
      null => 'NULL',
      Uint8List b => '<blob ${b.length} bytes>',
      _ => v.toString(),
    };

Object? _jsonValue(Object? v) =>
    v is Uint8List ? '<blob ${v.length} bytes>' : v;

/// Drift stores DateTime as Unix seconds in this project.
String? _decodeDateTime(Object? v) {
  if (v is! int) return null;
  final d = DateTime.fromMillisecondsSinceEpoch(v * 1000);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} '
      '${two(d.hour)}:${two(d.minute)}:${two(d.second)} (local)';
}
