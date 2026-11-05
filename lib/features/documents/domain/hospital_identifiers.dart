/// Hospital identifiers (UHID, MR / MRD / IP / OP numbers, hospital,
/// registration, patient, visit and order numbers, lab / sample / barcode /
/// accession numbers) are never kept by the app (v19). Only the internal
/// person id says whose record it is.
library;

/// Labels printed before a hospital identifier, longest first. Every word
/// also matches with a dot after it ("Hosp.No.", "Reg. No"), and short
/// all-capital abbreviations also with dots or a space between their
/// letters as OCR reads them ("U.H.I.D", "M R N").
const hospitalIdentifierLabels = [
  'UHID / MR No', 'Registration Number', 'Registration No', 'Registration ID', 'Hospital Number', 'Hospital No',
  'Admission Number', 'Admission No', 'Accession Number', 'Accession No', 'Encounter ID', 'Patient Number',
  'Patient ID', 'Patient No', 'Sample Number', 'Barcode Number', 'Barcode No', 'Bar Code', 'MR Number',
  'MRD Number', 'IPD Number', 'OPD Number', 'IP Number', 'OP Number', 'CR Number', 'Lab Number', 'Order Number',
  'Order No', 'Order ID', 'Token Number', 'Token No', 'Visit Number', 'Visit No', 'Visit ID', 'Sample ID', 'Sample No', 'Accession', 'Barcode',
  'Hosp No', 'IPD No', 'OPD No', 'MRD No', 'UHID No', 'Lab ID', 'Lab No', 'Reg No', 'Pt ID', 'Pt No', 'MR No',
  'IP No', 'OP No', 'CR No', 'UHID', 'MRD', 'MRN',
];

String _word(String w) {
  final bare = w.replaceAll('.', '');
  if (bare == '/') return r'\s*/\s*';
  // "UHID" -> U.H.I.D / U H I D as OCR reads it.
  final letters = RegExp(r'^[A-Z]{2,4}$').hasMatch(bare)
      ? bare.split('').map(RegExp.escape).join(r'\.?\s?')
      : RegExp.escape(bare);
  return '$letters${r'\.?'}';
}

final _label = [
  for (final l in hospitalIdentifierLabels) l.split(' ').map(_word).join(r'\s*'),
].join('|');

/// A label, its separator, and a value that holds at least one digit
/// ("UHID: SYN-0042", "IP No 26/0412", "HOSP NO: 0900 123 456",
/// "UHID/MR No : APJ1.0029016051"). A dot inside the value is part of it;
/// a dot at its end (end of a sentence) is not. Only such labelled values
/// match. At most two further groups of 3-4 digits (an ID or phone shape),
/// never a number with a unit after it ("Lab No: 2345 150 mg/dL" keeps
/// "150 mg/dL").
final _labelled = RegExp(
  '(?<![A-Za-z])($_label)(?![A-Za-z])'
  r'(\s*[:#\-–.]?\s*)'
  r'((?=[A-Za-z0-9/\-.]*\d)[A-Za-z0-9](?:[A-Za-z0-9/\-]|\.(?=[A-Za-z0-9]))*'
  r'(?: \d{3,4}(?![A-Za-z0-9/.,%])(?!\s*(?:[%/µ]|x\s*10|[A-Za-z]+/|'
  r'(?:mg|mcg|ng|pg|gm?|kg|ml|dl|l|mmol|meq|iu|u|cells|cumm|mm3?|cm|fl|lakhs?)\b))){0,2})',
  caseSensitive: false,
);

final _wholeLabel = RegExp('^\\s*(?:$_label)${r'\s*[:#\-–.]?\s*$'}', caseSensitive: false);

/// Placeholder written where an identifier value was.
const removedIdentifier = '[removed]';

/// Whether [label] (as printed, without its value) names a hospital
/// identifier ("HOSP NO", "Hosp.No.", "U.H.I.D", "Lab ID").
bool isHospitalIdentifierLabel(String label) => _wholeLabel.hasMatch(label);

/// [text] with every labelled hospital identifier value replaced by
/// [removedIdentifier]; the labels and all other text are kept as they
/// are. Conservative: a value is replaced only right after a known label
/// and only when it contains a digit.
String redactHospitalIdentifiers(String text) => text
    .replaceAllMapped(_labelled, (m) => '${m[1]}${m[2]}$removedIdentifier')
    .replaceAll(_leftAfterRemoved, removedIdentifier);

/// What an earlier, shorter match left of an identifier right after the
/// placeholder ("[removed].0029016051": the old rule stopped at the dot).
final _leftAfterRemoved = RegExp(r'\[removed\](?:[.\-/][A-Za-z0-9]+)+');

/// [text] without labelled hospital identifiers (label, separator and
/// value removed), for fields shown to the user; other text kept.
String stripHospitalIdentifiers(String text) => text
    .replaceAll(_labelled, '\u0000')
    .replaceAll(RegExp('[ \t]*[,;|/]?[ \t]*\u0000[ \t]*[,;|]?'), ' ')
    .replaceAll(RegExp(r'\(\s*\)|\[\s*\]'), ' ')
    .replaceAll(RegExp('[ \t]{2,}'), ' ')
    .split('\n')
    .map((l) => l.trim())
    .join('\n')
    .trim();
