import 'dart:typed_data';

import 'page_quality.dart';

/// Bump when OCR handling, the planner, the prompt or the reconciliation
/// rules change in a way that makes earlier cloud checks stale: cached
/// results of an older version are never reused.
const verificationPipelineVersion = 1;

/// How much is sent for the cloud check (a developer setting; default
/// [balanced]).
enum VerificationMode {
  /// Only pages, regions and values the phone was unsure about.
  economy('economy'),

  /// [economy], plus a whole-page check of lab reports, prescriptions and
  /// discharge summaries.
  balanced('balanced'),

  /// Every page, every value.
  high('high');

  const VerificationMode(this.dbValue);

  final String dbValue;

  static VerificationMode fromDb(String? v) => values.where((m) => m.dbValue == v).firstOrNull ?? balanced;
}

/// Cloud check state of a whole record (documents.verification_status).
enum DocumentVerificationStatus {
  /// Saved before the cloud check existed (null in the database).
  notChecked('not_checked'),

  /// Nothing needed the cloud: text from a PDF (exact), or the phone's
  /// checks found nothing to ask about.
  locallyChecked('locally_checked'),

  /// Waiting to be sent (skipped, timed out, or the app was closed).
  pending('pending'),

  /// Checked by cloud AI (which is not a guarantee that every value is
  /// right).
  cloudChecked('cloud_checked'),

  /// Tried and failed (after retries); values stay as checked on the phone.
  failed('verification_failed'),

  /// This version of the app has no cloud service.
  unavailable('cloud_unavailable');

  const DocumentVerificationStatus(this.dbValue);

  final String dbValue;

  static DocumentVerificationStatus fromDb(String? v) =>
      values.where((s) => s.dbValue == v).firstOrNull ?? notChecked;
}

/// One OCR row as sent: [id] is "p{page}r{index}".
class OcrRowRef {
  const OcrRowRef({required this.id, required this.index, required this.text, this.box, this.confidence});

  final String id;

  /// Index in the page's rows.
  final int index;
  final String text;
  final PageBox? box;
  final double? confidence;

  static String idFor(int page, int index) => 'p${page}r$index';

  Map<String, Object?> toJson() => {
        'id': id,
        'text': text,
        'box': box?.toJson(),
        'confidence': confidence,
      };
}

/// A value of the record to check on a page image.
class FieldTarget {
  const FieldTarget({required this.fieldKey, required this.value, this.rowId, this.critical = false});

  final String fieldKey;

  /// The value as extracted (sent so the model checks exactly it).
  final String? value;

  /// The OCR row it was read from, when known.
  final String? rowId;

  /// Lab value/unit/range/name, medicine, dates, diagnosis, allergies,
  /// instructions: cloud readings are only suggestions for the user.
  final bool critical;

  Map<String, Object?> toJson() => {'field_key': fieldKey, 'value': value, 'row': rowId};
}

enum CheckScope { page, regions }

/// What to check on one page.
class PagePlan {
  const PagePlan({
    required this.page,
    required this.scope,
    this.regions = const [],
    this.fields = const [],
    this.reasons = const {},
  });

  final int page;
  final CheckScope scope;
  final List<PageBox> regions;
  final List<FieldTarget> fields;

  /// Value-free reason codes (page issues, 'important_document', 'mode_high',
  /// 'doubtful_value').
  final Set<String> reasons;

  /// Stable signature of what is asked (part of the cache key).
  String get signature => scope == CheckScope.page
      ? 'page'
      : 'regions:${regions.map((r) => r.toJson().join(',')).join(';')}|${fields.map((f) => '${f.fieldKey}=${f.value}').join(';')}';

  Map<String, Object?> targetsJson() => {
        'scope': scope.name,
        'regions': [for (final r in regions) r.toJson()],
        'fields': [for (final f in fields) f.toJson()],
      };
}

class VerificationPlan {
  const VerificationPlan({this.pages = const [], this.pagesNotChecked = 0, this.textFromPdf = false});

  final List<PagePlan> pages;

  /// Pages beyond the limit (not checked; the record says so).
  final int pagesNotChecked;

  /// The text came from the PDF itself: exact, nothing to check.
  final bool textFromPdf;

  bool get isEmpty => pages.isEmpty;
}

// ---------------------------------------------------------------- results

enum RowStatus { matches, differs, unreadable, notOnPage }

enum FieldCheckStatus { matches, differs, unreadable, notFound }

class RowCheck {
  const RowCheck({required this.id, required this.status, this.imageText, this.box});

  final String id;
  final RowStatus status;
  final String? imageText;
  final PageBox? box;
}

class MissingText {
  const MissingText({required this.text, required this.kind, this.afterRow, this.box});

  final String text;

  /// word, line, table_cell or table_row.
  final String kind;
  final String? afterRow;
  final PageBox? box;
}

class FieldCheck {
  const FieldCheck({required this.fieldKey, required this.status, this.imageValue, this.evidence, this.box});

  final String fieldKey;
  final FieldCheckStatus status;
  final String? imageValue;
  final String? evidence;
  final PageBox? box;
}

class Ambiguity {
  const Ambiguity({required this.kind, required this.note, this.row, this.fieldKey, this.box});

  /// decimal, unit, dosage, negation, association or other.
  final String kind;
  final String note;
  final String? row;
  final String? fieldKey;
  final PageBox? box;
}

/// What the cloud check reported for one page image.
class PageCheck {
  const PageCheck({
    required this.page,
    this.readability = 'partly',
    this.rows = const [],
    this.missing = const [],
    this.fields = const [],
    this.ambiguities = const [],
  });

  final int page;

  /// clear, partly or unreadable.
  final String readability;
  final List<RowCheck> rows;
  final List<MissingText> missing;
  final List<FieldCheck> fields;
  final List<Ambiguity> ambiguities;

  bool get unreadable => readability == 'unreadable';

  RowCheck? row(String? id) => id == null ? null : rows.where((r) => r.id == id).firstOrNull;
  FieldCheck? field(String key) => fields.where((f) => f.fieldKey == key).firstOrNull;

  static T? _enum<T extends Enum>(List<T> values, Object? raw) {
    if (raw is! String) return null;
    final name = raw.toLowerCase().replaceAllMapped(RegExp(r'_([a-z])'), (m) => m[1]!.toUpperCase());
    return values.where((v) => v.name == name).firstOrNull;
  }

  static String? _s(Object? v) => v is String ? v : null;

  /// Parses one page of a /v1/verify reply; anything malformed is dropped
  /// (the service cleans replies too). Null when [raw] is not a page.
  static PageCheck? fromJson(Object? raw) {
    if (raw is! Map || raw['page'] is! int) return null;
    List<Map> list(String k) => [for (final x in (raw[k] is List ? raw[k] as List : const [])) if (x is Map) x];
    return PageCheck(
      page: raw['page'] as int,
      readability: const {'clear', 'partly', 'unreadable'}.contains(raw['readability']) ? raw['readability'] as String : 'partly',
      rows: [
        for (final r in list('rows'))
          if (_s(r['id']) case final id?)
            if (_enum(RowStatus.values, r['status']) case final st?)
              RowCheck(id: id, status: st, imageText: _s(r['image_text']), box: PageBox.fromJson(r['box'])),
      ],
      missing: [
        for (final m in list('missing_text'))
          if (_s(m['text']) case final t? when t.trim().isNotEmpty)
            MissingText(text: t, kind: _s(m['kind']) ?? 'line', afterRow: _s(m['after_row']), box: PageBox.fromJson(m['box'])),
      ],
      fields: [
        for (final f in list('field_checks'))
          if (_s(f['field_key']) case final k?)
            if (_enum(FieldCheckStatus.values, f['status']) case final st?)
              FieldCheck(
                fieldKey: k,
                status: st,
                imageValue: _s(f['image_value']),
                evidence: _s(f['evidence']),
                box: PageBox.fromJson(f['box']),
              ),
      ],
      ambiguities: [
        for (final a in list('ambiguities'))
          if (_s(a['kind']) case final kind?)
            Ambiguity(
              kind: kind,
              note: _s(a['note']) ?? '',
              row: _s(a['row']),
              fieldKey: _s(a['field_key']),
              box: PageBox.fromJson(a['box']),
            ),
      ],
    );
  }

  Map<String, Object?> toJson() => {
        'page': page,
        'readability': readability,
        'rows': [
          for (final r in rows)
            {'id': r.id, 'status': _snake(r.status.name), 'image_text': r.imageText, 'box': r.box?.toJson()},
        ],
        'missing_text': [
          for (final m in missing) {'text': m.text, 'kind': m.kind, 'after_row': m.afterRow, 'box': m.box?.toJson()},
        ],
        'field_checks': [
          for (final f in fields)
            {
              'field_key': f.fieldKey,
              'status': _snake(f.status.name),
              'image_value': f.imageValue,
              'evidence': f.evidence,
              'box': f.box?.toJson(),
            },
        ],
        'ambiguities': [
          for (final a in ambiguities)
            {'kind': a.kind, 'note': a.note, 'row': a.row, 'field_key': a.fieldKey, 'box': a.box?.toJson()},
        ],
      };

  static String _snake(String camel) =>
      camel.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}').toUpperCase();
}

/// The service's answer for one request.
class VerifyReply {
  const VerifyReply({required this.provider, required this.model, required this.pages});

  final String provider;
  final String model;
  final List<PageCheck> pages;
}

/// One page as sent: the prepared image, its rows and what to check.
class PageVerificationInput {
  const PageVerificationInput({required this.plan, required this.jpeg, required this.rows});

  final PagePlan plan;
  final Uint8List jpeg;
  final List<OcrRowRef> rows;
}

/// Cancels a running cloud check (Skip, leaving the screen).
class VerificationCancel {
  bool _cancelled = false;
  final _listeners = <void Function()>[];

  bool get isCancelled => _cancelled;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final l in [..._listeners]) {
      l();
    }
  }

  void onCancel(void Function() listener) {
    if (_cancelled) {
      listener();
    } else {
      _listeners.add(listener);
    }
  }
}

/// Why a cloud check did not finish (value-free; safe to log and store).
enum VerificationFailure {
  unavailable('unavailable'),
  rateLimited('rate_limited'),
  timeout('timeout'),
  rejected('rejected'),
  badReply('bad_reply'),
  network('network'),
  cancelled('cancelled'),
  preparation('preparation');

  const VerificationFailure(this.code);

  final String code;

  /// Worth trying again later.
  bool get retryable => this != rejected && this != cancelled;
}

class VerificationException implements Exception {
  const VerificationException(this.failure, {this.retryAfter});

  final VerificationFailure failure;
  final Duration? retryAfter;

  @override
  String toString() => 'VerificationException(${failure.code})';
}

/// Sends pages to the cloud check. Implementations never log page images,
/// text, values or replies, and throw [VerificationException].
abstract interface class PageVerifier {
  Future<VerifyReply> verify(List<PageVerificationInput> pages, {VerificationCancel? cancel});
}
