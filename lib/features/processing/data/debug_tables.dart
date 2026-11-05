import 'package:drift/drift.dart';

import '../../documents/data/documents_table.dart';

/// DEVELOPER ONLY (v23): one extraction run of a saved record, recorded
/// while the hidden developer options were on (HybridDebugLogger). Holds
/// medical content (OCR text, readings, the cloud reply) with hospital
/// identifiers redacted, in the encrypted database only. Never included in
/// backups; rows go with their record and are deleted after 30 days.
@DataClassName('DebugRunRow')
@TableIndex(name: 'debug_runs_document_id_idx', columns: {#documentId})
@TableIndex(name: 'debug_runs_created_at_idx', columns: {#createdAt})
class DebugRuns extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Random id of the run ("hybrid-3fa1…").
  TextColumn get runId => text().unique()();
  IntColumn get documentId => integer().references(Documents, #id, onDelete: KeyAction.cascade)();

  /// 'phone' or 'hybrid'.
  TextColumn get mode => text()();

  /// DocumentType.name of the final reading.
  TextColumn get documentType => text().nullable()();

  /// 'photo', 'photos', 'pdfText', 'scannedPdf'.
  TextColumn get inputKind => text().nullable()();

  /// 'ok', 'partial' or 'failed'.
  TextColumn get status => text()();
  TextColumn get model => text().nullable()();
  IntColumn get totalMs => integer().withDefault(const Constant(0))();
  IntColumn get fieldCount => integer().withDefault(const Constant(0))();
  IntColumn get uncertainCount => integer().withDefault(const Constant(0))();
  IntColumn get conflictCount => integer().withDefault(const Constant(0))();

  /// Every stage (DebugStageRecord JSON list), in order.
  TextColumn get stagesJson => text()();

  /// The final extraction in the PC benchmark's prediction shape.
  TextColumn get finalJson => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

/// DEVELOPER ONLY (v23): where each value of a run came from
/// (FieldProvenance). [ruleConfidence] is the OCR engine's own number when
/// it reported one ([ruleConfidenceKind] 'native'); Gemini replies carry no
/// confidence, so [geminiConfidence] stays null. Nothing is estimated.
@DataClassName('DebugFieldProvenanceRow')
@TableIndex(name: 'debug_field_provenance_run_idx', columns: {#runId})
@TableIndex(name: 'debug_field_provenance_document_id_idx', columns: {#documentId})
class DebugFieldProvenance extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get runId => integer().references(DebugRuns, #id, onDelete: KeyAction.cascade)();
  IntColumn get documentId => integer().references(Documents, #id, onDelete: KeyAction.cascade)();
  TextColumn get fieldKey => text()();
  TextColumn get ruleValue => text().nullable()();
  TextColumn get ruleStatus => text().nullable()();
  RealColumn get ruleConfidence => real().nullable()();
  TextColumn get ruleConfidenceKind => text().nullable()();
  TextColumn get verifierResult => text().nullable()();
  TextColumn get geminiValue => text().nullable()();
  TextColumn get geminiStatus => text().nullable()();
  RealColumn get geminiConfidence => real().nullable()();
  TextColumn get finalValue => text().nullable()();
  TextColumn get finalStatus => text().nullable()();

  /// ProvenanceSource.name.
  TextColumn get selectedSource => text()();

  /// ProvenanceChange.name (preserved / modified / removed / added / missing).
  TextColumn get changeKind => text()();
  TextColumn get decision => text().nullable()();
  TextColumn get reason => text().nullable()();

  /// AuditIssue names, comma-separated.
  TextColumn get issues => text().withDefault(const Constant(''))();

  /// The whole FieldProvenance JSON (history and alternatives included).
  TextColumn get detailJson => text()();
}
