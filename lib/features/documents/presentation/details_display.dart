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
