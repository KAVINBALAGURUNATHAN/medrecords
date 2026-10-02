// DEVELOPMENT-ONLY TOOL.
//
// Reads the app's real Drift/SQLite database for inspection during
// development. It is only constructed in debug builds (see main.dart), so in
// release builds none of this is reachable and the compiler tree-shakes it.
//
// Rules:
// - Uses the EXISTING AppDatabase instance: no second connection or database.
// - Never logs, prints or uploads row contents (medical data).
// - Documents are deleted through DocumentRepository, so the stored file is
//   removed together with the row, exactly as in the app.

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../core/database/app_database.dart';
import '../../features/documents/domain/document_repository.dart';
import '../../features/documents/domain/medical_document.dart';

class DbColumn {
  const DbColumn({
    required this.name,
    required this.sqlType,
    required this.notNull,
    required this.primaryKey,
    required this.isDateTime,
  });

  final String name;

  /// Declared SQLite type, e.g. INTEGER or TEXT.
  final String sqlType;
  final bool notNull;
  final bool primaryKey;

  /// Drift DateTimeColumn. Stored as Unix seconds (store_date_time_values_as_text: false).
  final bool isDateTime;
}

class DbTable {
  const DbTable({required this.name, required this.rowCount, required this.columns});

  final String name;
  final int rowCount;
  final List<DbColumn> columns;
}

class DbRow {
  const DbRow({required this.rowId, required this.values});

  /// SQLite rowid, used to delete exactly this row.
  final int rowId;

  /// Column name -> raw stored value, in schema order.
  final Map<String, Object?> values;
}

class DatabaseInspector {
  DatabaseInspector(this._db, this._documents)
      : assert(kDebugMode, 'DatabaseInspector is development-only');

  final AppDatabase _db;
  final DocumentRepository _documents;

  static const rowLimit = 500;

  /// SQLite file name created by drift_flutter: driftDatabase(name: 'medrecords').
  static const fileName = 'medrecords.sqlite';

  /// Every user table that actually exists in the SQLite file.
  Future<List<DbTable>> tables() async {
    final names = await _db.customSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' "
      "AND name NOT LIKE 'sqlite\\_%' ESCAPE '\\' "
      "AND name <> 'android_metadata' ORDER BY name",
    ).get();

    final result = <DbTable>[];
    for (final row in names) {
      final name = row.read<String>('name');
      final dateTimeColumns = _driftDateTimeColumns(name);
      final info = await _db.customSelect('PRAGMA table_info(${_quote(name)})').get();
      final count = await _db
          .customSelect('SELECT COUNT(*) AS c FROM ${_quote(name)}')
          .getSingle();
      result.add(DbTable(
        name: name,
        rowCount: count.read<int>('c'),
        columns: [
          for (final c in info)
            DbColumn(
              name: c.read<String>('name'),
              sqlType: c.read<String>('type'),
              notNull: c.read<int>('notnull') == 1,
              primaryKey: c.read<int>('pk') > 0,
              isDateTime: dateTimeColumns.contains(c.read<String>('name')),
            ),
        ],
      ));
    }
    return result;
  }

  /// Raw rows as stored, newest rowid first, capped at [rowLimit].
  Future<List<DbRow>> rows(DbTable table) async {
    final rows = await _db.customSelect(
      'SELECT rowid AS "__rowid__", * FROM ${_quote(table.name)} '
      'ORDER BY rowid DESC LIMIT $rowLimit',
    ).get();
    return [
      for (final r in rows)
        DbRow(
          rowId: r.data['__rowid__'] as int,
          values: {for (final c in table.columns) c.name: r.data[c.name]},
        ),
    ];
  }

  bool isDocumentsTable(DbTable table) =>
      table.name == _db.documents.actualTableName;

  /// The domain document for a documents-table row, so the existing viewer
  /// can open the original file through the file store (no raw paths).
  Future<MedicalDocument?> documentFor(DbTable table, DbRow row) async {
    if (!isDocumentsTable(table)) return null;
    final id = row.values[_db.documents.id.name];
    return id is int ? _documents.findById(id) : null;
  }

  /// Debug builds only. Documents go through the repository so the stored
  /// file is deleted too; other tables get a plain row delete.
  Future<void> deleteRow(DbTable table, DbRow row) async {
    if (!kDebugMode) throw StateError('Delete is development-only');
    final doc = await documentFor(table, row);
    if (doc != null) {
      await _documents.delete(doc);
      return;
    }
    await _db.customStatement(
      'DELETE FROM ${_quote(table.name)} WHERE rowid = ?',
      [row.rowId],
    );
  }

  Set<String> _driftDateTimeColumns(String tableName) {
    for (final t in _db.allTables) {
      if (t.actualTableName != tableName) continue;
      return {
        for (final c in t.$columns)
          if (c.type == DriftSqlType.dateTime) c.name,
      };
    }
    return const {};
  }

  /// Table names come from sqlite_master, but quote them anyway.
  static String _quote(String identifier) =>
      '"${identifier.replaceAll('"', '""')}"';
}
