import 'dart:convert';
import 'dart:math';

import '../../../../core/utils/app_clock.dart';
import '../../../documents/domain/hospital_identifiers.dart';
import 'field_provenance.dart';

/// The stages of one extraction run, in pipeline order. Each is recorded
/// on its own and never overwritten.
enum DebugStage {
  documentInput,
  ocr,
  ruleExtraction,
  localVerification,
  geminiInvocation,
  geminiResponse,
  reconciliation,
  finalExtraction,
}

/// Which pipeline a run is: on the phone only, or rules + cloud AI.
enum DebugRunMode {
  phone,
  hybrid;

  static DebugRunMode fromDb(String? v) => v == 'hybrid' ? hybrid : phone;
}

/// One stage of a run. [inputSummary] / [outputSummary] are small maps of
/// counts and flags; [payload] is the stage's full data as JSON text (OCR
/// text, rules record, raw reply, ...) with hospital identifiers redacted.
class DebugStageRecord {
  DebugStageRecord({
    required this.stage,
    required this.startedAt,
    required this.durationMs,
    required this.ok,
    this.error,
    Map<String, Object?> inputSummary = const {},
    Map<String, Object?> outputSummary = const {},
    this.payload,
    this.confidence,
    this.confidenceKind,
  })  : inputSummary = Map.unmodifiable(inputSummary),
        outputSummary = Map.unmodifiable(outputSummary);

  final DebugStage stage;
  final DateTime startedAt;
  final int durationMs;
  final bool ok;

  /// Value-free error description (exception type or the app's safe
  /// message); null when [ok].
  final String? error;
  final Map<String, Object?> inputSummary;
  final Map<String, Object?> outputSummary;
  final String? payload;

  /// A confidence the stage itself produced, when there is one.
  final double? confidence;

  /// 'native' (reported by the engine/model) or 'app' (calculated by the
  /// app, e.g. the share of word-like OCR tokens). Never invented.
  final String? confidenceKind;

  Object? get payloadJson {
    final p = payload;
    if (p == null) return null;
    try {
      return jsonDecode(p);
    } on FormatException {
      return p;
    }
  }

  Map<String, Object?> toJson() => {
        'stage': stage.name,
        'started_at': startedAt.millisecondsSinceEpoch,
        'duration_ms': durationMs,
        'ok': ok,
        if (error != null) 'error': error,
        'input': inputSummary,
        'output': outputSummary,
        if (payload != null) 'payload': payload,
        if (confidence != null) 'confidence': confidence,
        if (confidenceKind != null) 'confidence_kind': confidenceKind,
      };

  static DebugStageRecord fromJson(Map<String, Object?> j) => DebugStageRecord(
        stage: DebugStage.values.byName(j['stage']! as String),
        startedAt: DateTime.fromMillisecondsSinceEpoch((j['started_at'] as num?)?.toInt() ?? 0),
        durationMs: (j['duration_ms'] as num?)?.toInt() ?? 0,
        ok: j['ok'] as bool? ?? false,
        error: j['error'] as String?,
        inputSummary: (j['input'] as Map?)?.cast<String, Object?>() ?? const {},
        outputSummary: (j['output'] as Map?)?.cast<String, Object?>() ?? const {},
        payload: j['payload'] as String?,
        confidence: (j['confidence'] as num?)?.toDouble(),
        confidenceKind: j['confidence_kind'] as String?,
      );
}

/// One extraction run of one document (developer mode only).
class DebugRun {
  DebugRun({
    required this.runId,
    this.documentId,
    required this.createdAt,
    required this.mode,
    this.documentType,
    this.inputKind,
    this.model,
    List<DebugStageRecord> stages = const [],
    List<FieldProvenance> fields = const [],
    this.finalJson,
    this.totalMs = 0,
    this.status = 'ok',
  })  : stages = List.unmodifiable(stages),
        fields = List.unmodifiable(fields);

  final String runId;

  /// The saved record; null until the record is saved.
  final int? documentId;
  final DateTime createdAt;
  final DebugRunMode mode;

  /// DocumentType.name of the final record.
  final String? documentType;

  /// 'photo', 'pdfText', 'scannedPdf', 'photos' (several photos).
  final String? inputKind;

  /// The cloud model the service reported (hybrid only).
  final String? model;
  final List<DebugStageRecord> stages;
  final List<FieldProvenance> fields;

  /// The final extraction in the PC benchmark's prediction shape
  /// ([ExtractionJson.serialise]) — what the evaluator scores.
  final String? finalJson;
  final int totalMs;

  /// 'ok', 'failed' (a stage failed and no result was produced) or
  /// 'partial'.
  final String status;

  Map<String, Object?>? get finalPrediction {
    final f = finalJson;
    if (f == null) return null;
    try {
      return (jsonDecode(f) as Map).cast<String, Object?>();
    } on FormatException {
      return null;
    }
  }

  DebugStageRecord? stage(DebugStage s) => stages.where((x) => x.stage == s).lastOrNull;

  AuditSummary get summary => AuditSummary(fields);

  DebugRun withDocument(int documentId) => DebugRun(
        runId: runId,
        documentId: documentId,
        createdAt: createdAt,
        mode: mode,
        documentType: documentType,
        inputKind: inputKind,
        model: model,
        stages: stages,
        fields: fields,
        finalJson: finalJson,
        totalMs: totalMs,
        status: status,
      );
}

/// Collects the stages of one run. Each [record] call appends a new stage
/// entry; nothing recorded is ever replaced. Payloads are redacted
/// ([redactHospitalIdentifiers]) when recorded.
class DebugRunBuilder {
  DebugRunBuilder._(this.runId, this.mode, this.createdAt, List<DebugStageRecord> inherited)
      : _stages = [...inherited];

  final String runId;
  final DebugRunMode mode;
  final DateTime createdAt;
  final List<DebugStageRecord> _stages;
  final _total = Stopwatch()..start();

  /// The stages recorded so far (a copy).
  List<DebugStageRecord> get stages => List.unmodifiable(_stages);

  /// Records one finished stage.
  void record(
    DebugStage stage, {
    required int durationMs,
    bool ok = true,
    String? error,
    Map<String, Object?> input = const {},
    Map<String, Object?> output = const {},
    Object? payload,
    double? confidence,
    String? confidenceKind,
    DateTime? startedAt,
  }) {
    _stages.add(DebugStageRecord(
      stage: stage,
      startedAt: startedAt ?? appNow(),
      durationMs: durationMs,
      ok: ok,
      error: error,
      inputSummary: input,
      outputSummary: output,
      payload: payload == null ? null : redactPayload(payload),
      confidence: confidence,
      confidenceKind: confidenceKind,
    ));
  }

  /// Times [body] and records it as [stage]; a failure is recorded (with
  /// its type only) and rethrown.
  Future<T> time<T>(
    DebugStage stage,
    Future<T> Function() body, {
    Map<String, Object?> input = const {},
    Map<String, Object?> Function(T result)? output,
    Object? Function(T result)? payload,
  }) async {
    final started = appNow();
    final sw = Stopwatch()..start();
    try {
      final r = await body();
      record(stage,
          durationMs: sw.elapsedMilliseconds,
          input: input,
          output: output?.call(r) ?? const {},
          payload: payload?.call(r),
          startedAt: started);
      return r;
    } catch (e) {
      record(stage, durationMs: sw.elapsedMilliseconds, ok: false, error: safeError(e), input: input, startedAt: started);
      rethrow;
    }
  }

  DebugRun build({
    String? documentType,
    String? inputKind,
    String? model,
    List<FieldProvenance> fields = const [],
    String? finalJson,
    String? status,
  }) =>
      DebugRun(
        runId: runId,
        createdAt: createdAt,
        mode: mode,
        documentType: documentType,
        inputKind: inputKind,
        model: model,
        stages: _stages,
        fields: fields,
        finalJson: finalJson == null ? null : redactHospitalIdentifiers(finalJson),
        totalMs: _total.elapsedMilliseconds,
        status: status ?? (_stages.any((s) => !s.ok) ? 'partial' : 'ok'),
      );

  /// [payload] as JSON text (strings as they are) with identifiers removed.
  static String redactPayload(Object payload) {
    final s = payload is String ? payload : const JsonEncoder.withIndent(' ').convert(payload);
    return redactHospitalIdentifiers(s);
  }

  /// An error without document content: the exception's type, plus its
  /// message only for the app's own safe exceptions.
  static String safeError(Object e) {
    final type = e.runtimeType.toString();
    try {
      final message = (e as dynamic).message;
      if (message is String && type.contains('Llm')) return '$type: $message';
    } catch (_) {
      // no message
    }
    return type;
  }
}

/// DEVELOPER ONLY. Records extraction runs stage by stage while the
/// hidden developer options are on ([enabled]); otherwise does nothing and
/// costs nothing. Runs live in memory with the processing outcome and are
/// written to the encrypted database (debug tables) only when the record
/// is saved. Nothing goes to the production log: AppLogger stays
/// content-free.
class HybridDebugLogger {
  HybridDebugLogger({required bool Function() enabled, Random? random})
      // ignore: prefer_initializing_formals
      : _enabled = enabled,
        _random = random ?? Random.secure();

  /// Never records.
  HybridDebugLogger.off() : this(enabled: () => false);

  final bool Function() _enabled;
  final Random _random;

  bool get enabled {
    try {
      return _enabled();
    } catch (_) {
      return false;
    }
  }

  /// A new run, or null when developer mode is off. [inherit]: stages of
  /// an earlier run of the same document this run builds on (copied, so
  /// neither run changes the other).
  DebugRunBuilder? start(DebugRunMode mode, {List<DebugStageRecord> inherit = const []}) {
    if (!enabled) return null;
    final id = [for (var i = 0; i < 8; i++) _random.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
    return DebugRunBuilder._('${mode.name}-$id', mode, appNow(), inherit);
  }
}
