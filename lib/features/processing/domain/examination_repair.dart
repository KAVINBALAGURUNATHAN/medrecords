import 'field_relevance.dart';
import 'medical_label_registry.dart';
import 'rule_based_medical_extractor.dart';

/// Discharge summaries saved while the reader still moved vital signs out
/// of "On examination" into a made-up Vitals section (until 1 Nov 2026,
/// commit 69126c4): "S/E: HR- 63bpm" and "BP - 130/90 mmHg" became
/// vitals "HR 63 bpm, BP 130/90 mmHg" and were dropped from the
/// examination.
///
/// [examinationAsPrinted] gives such a record its examination back as
/// printed, and no Vitals, only when every one of these holds:
/// - the saved vitals are not empty;
/// - the stored document text prints no Vitals / Vital signs heading;
/// - the saved vitals are exactly what that old rule derives from the
///   examination printed in the stored text, and the saved examination is
///   exactly what that rule left of it (so neither was changed by the
///   user since; spacing inside a line may differ).
/// Anything else returns null: the record is left as it is.
abstract final class ExaminationRepair {
  /// Review method of the repair (field_reviews.method).
  static const method = 'repair:examination_as_printed';

  /// Value-free reason code (field_reviews.reason).
  static const reason = 'vitals_kept_in_examination';

  /// A printed vitals heading anywhere in the text.
  static final _vitalsHeading = RegExp(r'^\s*(?:[-•*·]\s*)?vital(?:s|\s+signs?)\b', caseSensitive: false, multiLine: true);

  /// The examination as printed for a saved record with [examination] and
  /// [vitals], read from its stored [extractedText]; null when the record
  /// is not one the old rule made (see [ExaminationRepair]).
  static String? examinationAsPrinted({
    required String? extractedText,
    required String? examination,
    required String? vitals,
  }) {
    final savedVitals = vitals?.trim() ?? '';
    final text = extractedText ?? '';
    if (savedVitals.isEmpty || text.trim().isEmpty) return null;
    if (_vitalsHeading.hasMatch(text)) return null;
    final reading = RuleBasedMedicalExtractor.dischargeExamination(text);
    if (reading.vitals != null) return null;
    final read = reading.examination?.trim();
    if (read == null || read.isEmpty) return null;
    // As saved: the reader's text, then the same clean-up as every read
    // (RecordChecks: identifiers, phone numbers, stray end punctuation).
    final legacy = legacyVitalsSplit(legacyExamination(read));
    if (legacy == null) return null;
    if (FieldRelevanceClassifier.scrub(legacy.vitals) != savedVitals) return null;
    final saved = _spacing(examination?.trim() ?? '');
    if (_spacing(FieldRelevanceClassifier.scrub(legacy.rest) ?? '') != saved) return null;
    final printed = FieldRelevanceClassifier.scrub(read);
    if (printed == null || _spacing(printed) == saved) return null;
    return printed;
  }

  /// [examination] as the reader saved it before it kept the labels of
  /// lines inside the section: "O/E: Patient is ..." -> "Patient is ...";
  /// a label with nothing after it was not kept.
  static String legacyExamination(String examination) => [
        for (final line in examination.split('\n'))
          switch (MedicalLabelRegistry.atLineStart(line)) {
            final m? when m.label == MedicalLabel.examination => m.value,
            _ => line,
          },
      ].where((l) => l.isNotEmpty).join('\n').trim();

  /// Vital signs as the old rule wrote them, each with its unit when one
  /// is printed.
  static final List<(String, RegExp)> _vitalSigns = [
    ('HR', RegExp(r'\b(?:HR|Heart\s+rate)\s*[:\-–=]?\s*(\d{2,3})\s*(bpm|beats?\s*/\s*min|/\s*min)?', caseSensitive: false)),
    ('Pulse', RegExp(r'\b(?:PR|Pulse(?:\s+rate)?)\s*[:\-–=]?\s*(\d{2,3})\s*(bpm|beats?\s*/\s*min|/\s*min)?', caseSensitive: false)),
    ('BP', RegExp(r'\b(?:BP|Blood\s+pressure)\s*[:\-–=]?\s*(\d{2,3}\s*/\s*\d{2,3})\s*(mm\s*(?:of\s*)?Hg)?', caseSensitive: false)),
    ('RR', RegExp(r'\b(?:RR|Resp(?:iratory)?\.?\s+rate)\s*[:\-–=]?\s*(\d{1,2})\s*(breaths\s*/\s*min|/\s*min|cpm)?', caseSensitive: false)),
    ('SpO2', RegExp(r'\bSp\s*O\s*2\s*[:\-–=]?\s*(\d{2,3})\s*(%)', caseSensitive: false)),
    ('Temp', RegExp(r'\bTemp(?:erature)?\.?\s*[:\-–=]?\s*(\d{2,3}(?:\.\d)?)\s*(°\s*[FC]\b|[FC]\b)?', caseSensitive: false)),
  ];

  /// What the old rule took as an empty line once its vital signs were out.
  static final _emptyRest = RegExp(r'^[\s:,;.\-–]*(?:(?:[SO]\s*/\s*E|Vitals?)\b[\s:,;.\-–]*)?$', caseSensitive: false);

  /// The old rule, unchanged (removed from the reader in 69126c4): the
  /// vital signs it derived from [examination] and the examination it
  /// kept; null when it derived none.
  static ({String vitals, String rest})? legacyVitalsSplit(String examination) {
    final found = <String>[];
    final rest = <String>[];
    for (final line in examination.split('\n')) {
      var left = line;
      for (final (name, re) in _vitalSigns) {
        final m = re.firstMatch(left);
        if (m == null) continue;
        final unit = m[2]?.replaceAll(RegExp(r'\s+'), '');
        final value = m[1]!.replaceAll(RegExp(r'\s+'), '');
        found.add(unit == null ? '$name $value' : unit == '%' ? '$name $value%' : '$name $value $unit');
        left = left.replaceRange(m.start, m.end, ' ');
      }
      if (left == line || !_emptyRest.hasMatch(left)) rest.add(line);
    }
    if (found.isEmpty) return null;
    return (vitals: found.join(', '), rest: rest.join('\n').trim());
  }

  /// Lines with their spacing evened out, for comparing saved text.
  static String _spacing(String s) => [
        for (final line in s.split('\n'))
          if (line.replaceAll(RegExp(r'[ \t]+'), ' ').trim() case final t when t.isNotEmpty) t,
      ].join('\n');
}
