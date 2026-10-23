import '../domain/document_type.dart';

/// Pure display helpers for the record details screen. They only decide
/// how stored text is laid out: every value they return is a substring of
/// the stored text, as written. Nothing here changes what is saved.

/// How a record's stored (printed) title is shown under the type heading.
enum PrintedTitleDisplay {
  /// Blank, or only the type name ("DISCHARGE SUMMARY:").
  none,

  /// Specific and different from the type ("Lipid Profile", "MRI Brain"):
  /// a secondary line under the heading.
  secondary,

  /// The type name plus other words ("XYZ HOSPITAL DISCHARGE SUMMARY"), or
  /// very long: only a small "Printed title" row, never a big heading.
  detailRow,
}

/// Longer titles read like a raw OCR line, not a title.
const _maxSecondaryTitleLength = 60;

/// Phrases that only name the kind of document (normalised: lower case,
/// words split on anything that is not a letter, mark or digit).
const _typePhrases = <DocumentType, List<String>>{
  DocumentType.prescription: ['prescription'],
  DocumentType.labReport: ['lab report', 'laboratory report', 'test report', 'investigation report'],
  DocumentType.doctorVisit: ['doctor visit', 'consultation'],
  DocumentType.scan: ['scan imaging', 'imaging report', 'scan report', 'radiology report'],
  DocumentType.dischargeSummary: ['discharge summary', 'discharge report', 'discharge card'],
  DocumentType.appointment: ['appointment'],
  DocumentType.invoice: ['bill invoice', 'invoice', 'bill', 'receipt'],
  DocumentType.vaccination: ['vaccination', 'vaccination record', 'vaccination certificate'],
  DocumentType.referral: ['referral', 'referral letter'],
  DocumentType.other: [],
};

final _nonWord = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);

String _normalise(String s) => s.toLowerCase().replaceAll(_nonWord, ' ').trim();

/// Decides how [title] is shown for a record of [type]. [localLabel] is
/// the type name in the user's language (also only the type).
PrintedTitleDisplay printedTitleDisplay(DocumentType type, String title, {String? localLabel}) {
  final t = _normalise(title);
  if (t.isEmpty) return PrintedTitleDisplay.none;
  final phrases = {
    _normalise(type.label),
    if (localLabel != null) _normalise(localLabel),
    ...?_typePhrases[type],
  }..remove('');
  if (phrases.contains(t)) return PrintedTitleDisplay.none;
  final padded = ' $t ';
  if (phrases.any((p) => padded.contains(' $p '))) return PrintedTitleDisplay.detailRow;
  if (title.trim().length > _maxSecondaryTitleLength) return PrintedTitleDisplay.detailRow;
  return PrintedTitleDisplay.secondary;
}

// ------------------------------------------------------------------ vitals

enum VitalKind { pulse, bloodPressure, temperature, respiratoryRate, spo2, weight, height }

/// One vital sign read from the stored vitals text: [value] is the reading
/// with its unit exactly as written ("130/80 mmHg", "98.4 F", "88").
class VitalReading {
  const VitalReading(this.kind, this.value);

  final VitalKind kind;
  final String value;
}

/// [readings] in written order; [remainder]: the rest of the text that is
/// not a reading ("Afebrile, conscious"), or null.
class VitalsLayout {
  const VitalsLayout(this.readings, this.remainder);

  final List<VitalReading> readings;
  final String? remainder;
}

const _vitalLabels = <VitalKind, String>{
  VitalKind.pulse: r'pulse\s*rate|heart\s*rate|pulse|hr|pr',
  VitalKind.bloodPressure: r'blood\s*pressure|b\.p\.?|bp',
  VitalKind.temperature: r'temperature|temp\.?',
  VitalKind.respiratoryRate: r'resp(?:iratory)?\s*rate|r\.r\.?|rr',
  VitalKind.spo2: r'sp\s*o2|sao2|o2\s*sat(?:uration)?',
  VitalKind.weight: r'weight|wt\.?',
  VitalKind.height: r'height|ht\.?',
};

const _vitalUnit = r'(?:mm\s*of\s*hg|mm\s*hg|beats\s*/\s*min|breaths\s*/\s*min|bpm|b\s*/\s*min|/\s*min(?:ute)?|per\s*min(?:ute)?'
    r'|°\s*[cf]|º\s*[cf]|deg(?:ree)?s?\s*[cf]?|°|%|kgs?|cms?|ft|lbs?|[cf](?![a-z]))';

final _vitalPattern = RegExp(
  '(?<![a-z0-9])(?:${[for (final e in _vitalLabels.entries) '(?<${e.key.name}>${e.value})'].join('|')})'
  r'(?![a-z])\s*[:=\-–]?\s*'
  r'(?<value>\d{1,3}(?:\.\d+)?(?:\s*/\s*\d{1,3}(?:\.\d+)?)?(?:\s*' '$_vitalUnit' r')?)',
  caseSensitive: false,
);

/// Reads vital signs from [text] for display. No readings -> empty list
/// (show the text as written).
VitalsLayout parseVitals(String text) {
  final readings = <VitalReading>[];
  final rest = <String>[];
  var last = 0;
  for (final m in _vitalPattern.allMatches(text)) {
    final kind = VitalKind.values.firstWhere((k) => m.namedGroup(k.name) != null);
    readings.add(VitalReading(kind, m.namedGroup('value')!.trim()));
    rest.add(text.substring(last, m.start));
    last = m.end;
  }
  rest.add(text.substring(last));
  return VitalsLayout(readings, _joinPieces(rest));
}

/// The pieces that are left, without the separators between readings;
/// null when only punctuation is left.
String? _joinPieces(List<String> pieces) {
  final kept = [
    for (final p in pieces)
      if (p.replaceAll(RegExp(r'^[\s,;:|.\-–]+|[\s,;:|\-–]+$'), '') case final t when t.isNotEmpty && RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(t)) t,
  ];
  return kept.isEmpty ? null : kept.join(', ');
}

// ------------------------------------------------------------- examination

enum ExamSystem { cvs, rs, cns, abdomen }

/// One body-system finding ("CVS- S1 S2+" -> cvs, "S1 S2+"), as written.
class ExamFinding {
  const ExamFinding(this.system, this.finding);

  final ExamSystem system;
  final String finding;
}

/// [general]: the examination text that is not a system finding (null when
/// none); [systems]: findings by system, in written order.
class ExamLayout {
  const ExamLayout(this.general, this.systems);

  final String? general;
  final List<ExamFinding> systems;
}

final _examPattern = RegExp(
  r'(?<![\p{L}\p{N}/])(?:(?<cvs>cvs)|(?<rs>rs)|(?<cns>cns)|(?<abdomen>p\s*/\s*a|pa|abdomen))\s*(?:[:=\-–]|\s-\s)\s*',
  caseSensitive: false,
  unicode: true,
);

/// Splits examination text into general text and system findings. Each
/// finding runs to the next system label or the end of its line. With no
/// system label, everything is general text, as written.
ExamLayout parseExamination(String text) {
  final matches = _examPattern.allMatches(text).toList();
  if (matches.isEmpty) return ExamLayout(text.trim().isEmpty ? null : text.trim(), const []);
  final general = <String>[text.substring(0, matches.first.start)];
  final systems = <ExamFinding>[];
  for (final (i, m) in matches.indexed) {
    final end = i + 1 < matches.length ? matches[i + 1].start : text.length;
    final segment = text.substring(m.end, end);
    final newline = segment.indexOf('\n');
    final finding = (newline < 0 ? segment : segment.substring(0, newline))
        .replaceAll(RegExp(r'[\s,;]+$'), '')
        .trim();
    if (newline >= 0) general.add(segment.substring(newline + 1));
    final system = ExamSystem.values.firstWhere((s) => m.namedGroup(s.name) != null);
    if (finding.isEmpty) {
      // A label with nothing after it stays in the text as written.
      general.add(text.substring(m.start, m.end));
    } else {
      systems.add(ExamFinding(system, finding));
    }
  }
  final rest = [
    for (final g in general)
      for (final line in g.split('\n'))
        if (line.replaceAll(RegExp(r'^[\s,;.]+|[\s,;]+$'), '') case final t when t.isNotEmpty) t,
  ];
  if (systems.isEmpty) return ExamLayout(text.trim(), const []);
  return ExamLayout(rest.isEmpty ? null : rest.join('\n'), systems);
}
