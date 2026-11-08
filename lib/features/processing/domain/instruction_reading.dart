/// The background full reading of a record (backend POST /v1/instructions):
/// medicines, follow-up, other instructions and return precautions.
///
/// Derived, UNVERIFIED data, kept internally (DocumentFindings, v24) and
/// linked to the record's encrypted original. Nothing here is ever written
/// into medicines, reminders, appointments or a record's follow-up columns,
/// and nothing is shown as confirmed advice. The mapping is strict: an
/// unknown state becomes [FindingState.unclear], an unknown context
/// [MedicineContext.unknown], a missing value stays null.
library;

/// What a finding is about.
enum FindingKind {
  medicine('medicine'),
  followUp('follow_up'),
  diet('diet'),
  activity('activity'),
  woundCare('wound_care'),
  otherInstruction('other_instruction'),
  returnPrecaution('return_precaution');

  const FindingKind(this.dbValue);
  final String dbValue;

  static FindingKind? fromDb(String? v) => values.where((k) => k.dbValue == v).firstOrNull;
}

/// Found / Not mentioned / Unclear. (Processing is the reading's state,
/// [ReadingRunState.processing], not a finding's.)
enum FindingState {
  found('found'),
  notMentioned('not_mentioned'),
  unclear('unclear');

  const FindingState(this.dbValue);
  final String dbValue;

  static FindingState fromDb(String? v) => values.where((s) => s.dbValue == v).firstOrNull ?? unclear;

  /// A reply state: FOUND, NOT_MENTIONED (only where allowed), else unclear.
  static FindingState fromReply(Object? v, {bool allowNotMentioned = false}) => switch (v) {
        'FOUND' => found,
        'NOT_MENTIONED' when allowNotMentioned => notMentioned,
        _ => unclear,
      };
}

/// Whether a medicine is prescribed now or only mentioned.
enum MedicineContext {
  newlyPrescribed('new'),
  continued('continued'),
  discontinued('discontinued'),
  historical('historical'),
  unknown('unknown');

  const MedicineContext(this.dbValue);
  final String dbValue;

  static MedicineContext fromDb(Object? v) => values.where((c) => c.dbValue == v).firstOrNull ?? unknown;
}

/// The full reading of one record.
enum ReadingRunState {
  processing('processing'),
  done('done'),
  failed('failed');

  const ReadingRunState(this.dbValue);
  final String dbValue;

  static ReadingRunState? fromDb(String? v) => values.where((s) => s.dbValue == v).firstOrNull;
}

/// Why a finding needs a person to look at it.
enum ReviewReason {
  ambiguous('ambiguous'),
  conflict('conflict');

  const ReviewReason(this.dbValue);
  final String dbValue;

  static ReviewReason? fromDb(Object? v) => values.where((r) => r.dbValue == v).firstOrNull;
}

/// The family's decision on a finding (v25). A re-read keeps confirmed and
/// dismissed findings; only pending ones are replaced.
enum FindingReviewStatus {
  pending('pending'),
  confirmed('confirmed'),
  dismissed('dismissed');

  const FindingReviewStatus(this.dbValue);
  final String dbValue;

  static FindingReviewStatus fromDb(Object? v) => values.where((s) => s.dbValue == v).firstOrNull ?? pending;
}

/// How a follow-up's timing is written (v25).
enum FollowUpDateKind {
  /// A calendar date is written ([DocumentFinding.followUpDate]).
  explicit('explicit'),

  /// Only relative timing ("after 7 days", [DocumentFinding.timing]).
  relative('relative'),

  /// A follow-up is written without any date or timing.
  none('none'),

  /// The date or timing cannot be read.
  unclear('unclear');

  const FollowUpDateKind(this.dbValue);
  final String dbValue;

  static FollowUpDateKind? fromDb(Object? v) => values.where((k) => k.dbValue == v).firstOrNull;
}

/// One item the full reading found. [page] is the record's page (1-based,
/// across batches); [evidenceText] the exact printed text behind it.
class DocumentFinding {
  const DocumentFinding({
    this.id,
    this.documentId,
    required this.kind,
    required this.state,
    this.name,
    this.strength,
    this.frequency,
    this.duration,
    this.route,
    this.startDate,
    this.endDate,
    this.context,
    this.followUpRequired,
    this.department,
    this.doctor,
    this.timing,
    this.text,
    this.page,
    this.evidenceText,
    this.needsReview = false,
    this.reviewReason,
    this.reviewStatus = FindingReviewStatus.pending,
    this.dose,
    this.followUpDate,
    this.followUpDateKind,
    this.hospital,
    this.handwritten = false,
  });

  /// Set once stored (null for a fresh reading).
  final int? id;
  final int? documentId;

  final FindingKind kind;
  final FindingState state;
  final String? name;
  final String? strength;
  final String? frequency;
  final String? duration;
  final String? route;
  final DateTime? startDate;
  final DateTime? endDate;
  final MedicineContext? context;
  final FindingState? followUpRequired;
  final String? department;
  final String? doctor;
  final String? timing;
  final String? text;
  final int? page;
  final String? evidenceText;
  final bool needsReview;
  final ReviewReason? reviewReason;
  final FindingReviewStatus reviewStatus;
  final String? dose;

  /// Only when a calendar date is written ([FollowUpDateKind.explicit]).
  final DateTime? followUpDate;
  final FollowUpDateKind? followUpDateKind;
  final String? hospital;

  /// The medicine name is handwritten: unverified until confirmed.
  final bool handwritten;

  /// Must every field be confirmed one by one before it can be activated?
  bool get unverified => handwritten || state == FindingState.unclear || needsReview;

  DocumentFinding flagged(ReviewReason reason) => DocumentFinding(
        id: id,
        documentId: documentId,
        reviewStatus: reviewStatus,
        dose: dose,
        followUpDate: followUpDate,
        followUpDateKind: followUpDateKind,
        hospital: hospital,
        handwritten: handwritten,
        kind: kind,
        state: state,
        name: name,
        strength: strength,
        frequency: frequency,
        duration: duration,
        route: route,
        startDate: startDate,
        endDate: endDate,
        context: context,
        followUpRequired: followUpRequired,
        department: department,
        doctor: doctor,
        timing: timing,
        text: text,
        page: page,
        evidenceText: evidenceText,
        needsReview: true,
        reviewReason: reason,
      );
}

String? _s(Object? v) => v is String && v.trim().isNotEmpty ? v.trim() : null;

int? _page(Object? v, int offset) => v is int && v >= 1 ? v + offset : null;

DateTime? _date(Object? v) {
  final s = _s(v);
  if (s == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s)) return null;
  final d = DateTime.tryParse(s);
  // Rejects 2026-02-31 and the like (DateTime would roll it over).
  return d != null && s == '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}'
      ? d
      : null;
}

List<Map<String, Object?>> _items(Map<String, Object?> reply, String key) => [
      if (reply[key] case final List list)
        for (final i in list)
          if (i is Map) i.map((k, v) => MapEntry('$k', v)),
    ];

bool _needsReview(Map<String, Object?> i) => i['needs_review'] == true;

ReviewReason? _reason(Map<String, Object?> i) =>
    _needsReview(i) ? (ReviewReason.fromDb(i['review_reason']) ?? ReviewReason.ambiguous) : null;

const _instructionKinds = {
  'diet': FindingKind.diet,
  'activity': FindingKind.activity,
  'wound_care': FindingKind.woundCare,
  'other_instruction': FindingKind.otherInstruction,
};

/// The findings of ONE batch reply, its pages shifted by [pageOffset] (the
/// number of the record's pages before this batch). An item without its
/// name or text, or without evidence, is dropped. The batch's follow-up is
/// always returned (state not_mentioned when nothing about it was written).
List<DocumentFinding> findingsFromReply(Map<String, Object?> reply, {int pageOffset = 0}) {
  final out = <DocumentFinding>[];
  for (final m in _items(reply, 'medicines')) {
    final name = _s(m['name']), evidence = _s(m['evidence']);
    if (name == null || evidence == null) continue;
    final handwritten = m['handwritten'] == true;
    out.add(DocumentFinding(
      kind: FindingKind.medicine,
      // A handwritten name is never "found": unverified until confirmed.
      state: handwritten ? FindingState.unclear : FindingState.fromReply(m['state']),
      handwritten: handwritten,
      name: name,
      strength: _s(m['strength']),
      dose: _s(m['dose']),
      frequency: _s(m['frequency']),
      duration: _s(m['duration']),
      route: _s(m['route']),
      startDate: _date(m['start_date']),
      endDate: _date(m['end_date']),
      context: MedicineContext.fromDb(m['context']),
      page: _page(m['page'], pageOffset),
      evidenceText: evidence,
      needsReview: handwritten || _needsReview(m),
      reviewReason: _reason(m) ?? (handwritten ? ReviewReason.ambiguous : null),
    ));
  }
  final f = reply['follow_up'] is Map ? (reply['follow_up'] as Map).map((k, v) => MapEntry('$k', v)) : <String, Object?>{};
  var required = FindingState.fromReply(f['required'], allowNotMentioned: true);
  if (f['required'] == null) required = FindingState.notMentioned;
  final fEvidence = _s(f['evidence']);
  if (required != FindingState.notMentioned && fEvidence == null) required = FindingState.unclear;
  final mentioned = required != FindingState.notMentioned;
  final timing = mentioned ? _s(f['timing']) : null;
  FollowUpDateKind? dateKind;
  DateTime? date;
  if (mentioned) {
    dateKind = FollowUpDateKind.fromDb(f['date_kind']) ?? FollowUpDateKind.unclear;
    date = _date(f['date']);
    // A claimed written date that is not valid is never guessed.
    if (dateKind == FollowUpDateKind.explicit && date == null) dateKind = FollowUpDateKind.unclear;
    if (dateKind != FollowUpDateKind.explicit) date = null;
    if (dateKind == FollowUpDateKind.relative && timing == null) dateKind = FollowUpDateKind.unclear;
  }
  out.add(DocumentFinding(
    kind: FindingKind.followUp,
    state: required,
    followUpRequired: required,
    followUpDateKind: dateKind,
    followUpDate: date,
    hospital: mentioned ? _s(f['hospital']) : null,
    department: mentioned ? _s(f['department']) : null,
    doctor: mentioned ? _s(f['doctor']) : null,
    timing: timing,
    text: mentioned ? _s(f['instructions']) : null,
    page: mentioned ? _page(f['page'], pageOffset) : null,
    evidenceText: mentioned ? fEvidence : null,
    needsReview: mentioned && _needsReview(f),
    reviewReason: mentioned ? _reason(f) : null,
  ));
  for (final i in _items(reply, 'instructions')) {
    final text = _s(i['text']), evidence = _s(i['evidence']);
    if (text == null || evidence == null) continue;
    out.add(DocumentFinding(
      kind: _instructionKinds[i['kind']] ?? FindingKind.otherInstruction,
      state: FindingState.fromReply(i['state']),
      text: text,
      page: _page(i['page'], pageOffset),
      evidenceText: evidence,
      needsReview: _needsReview(i),
      reviewReason: _reason(i),
    ));
  }
  for (final p in _items(reply, 'return_precautions')) {
    final text = _s(p['text']), evidence = _s(p['evidence']);
    if (text == null || evidence == null) continue;
    out.add(DocumentFinding(
      kind: FindingKind.returnPrecaution,
      state: FindingState.fromReply(p['state']),
      text: text,
      page: _page(p['page'], pageOffset),
      evidenceText: evidence,
      needsReview: _needsReview(p),
      reviewReason: _reason(p),
    ));
  }
  return out;
}

/// The batches of a record's pages: at most [batchSize] per request, at
/// most [maxPages] pages in all. Each entry is (first page index, count).
List<(int, int)> readingBatches(int pageCount, {int batchSize = 6, int maxPages = 20}) {
  final total = pageCount < maxPages ? pageCount : maxPages;
  return [
    for (var start = 0; start < total; start += batchSize) (start, (total - start) < batchSize ? total - start : batchSize),
  ];
}

String _key(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

/// All batches' findings of one record ([batches] in page order, each with
/// its page offset), as one list:
/// - medicines, instructions and precautions are all kept (also when the
///   same item is read in two batches);
/// - the same medicine read with different strength, frequency, duration
///   or context in different batches: every such reading is flagged
///   [ReviewReason.conflict];
/// - follow-up: every batch that mentions one is kept (two different
///   timings or departments are flagged as a conflict); when no batch
///   mentions one, a single not_mentioned follow-up is kept.
List<DocumentFinding> mergeInstructionBatches(List<(int pageOffset, Map<String, Object?> reply)> batches) {
  final all = <DocumentFinding>[];
  for (final (offset, reply) in batches) {
    all.addAll(findingsFromReply(reply, pageOffset: offset));
  }
  final followUps = all.where((f) => f.kind == FindingKind.followUp).toList();
  final mentioned = followUps.where((f) => f.state != FindingState.notMentioned).toList();
  final rest = all.where((f) => f.kind != FindingKind.followUp).toList();

  // Medicines read differently in different batches.
  final byName = <String, List<int>>{};
  for (final (i, f) in rest.indexed) {
    if (f.kind == FindingKind.medicine && f.name != null) byName.putIfAbsent(_key(f.name!), () => []).add(i);
  }
  for (final idx in byName.values) {
    if (idx.length < 2) continue;
    String sig(DocumentFinding f) => [f.strength, f.frequency, f.duration, f.context?.dbValue].join('|');
    if (idx.map((i) => sig(rest[i])).toSet().length > 1) {
      for (final i in idx) {
        rest[i] = rest[i].flagged(ReviewReason.conflict);
      }
    }
  }

  var follow = mentioned;
  if (mentioned.length > 1) {
    String sig(DocumentFinding f) => [f.timing, f.department, f.doctor].map((v) => v == null ? '' : _key(v)).join('|');
    if (mentioned.map(sig).toSet().length > 1) follow = [for (final f in mentioned) f.flagged(ReviewReason.conflict)];
  }
  if (follow.isEmpty) {
    follow = [const DocumentFinding(kind: FindingKind.followUp, state: FindingState.notMentioned, followUpRequired: FindingState.notMentioned)];
  }
  // Medicines first, then follow-up, then instructions and precautions.
  return [
    ...rest.where((f) => f.kind == FindingKind.medicine),
    ...follow,
    ...rest.where((f) => f.kind != FindingKind.medicine),
  ];
}
