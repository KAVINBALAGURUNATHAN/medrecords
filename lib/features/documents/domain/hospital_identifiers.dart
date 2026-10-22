/// Hospital identifiers (UHID, MR / MRD / IP / OP numbers, hospital,
/// registration, patient, visit and order numbers) are never kept by the
/// app (v19). Only the internal person id says whose record it is.
library;

/// Labels printed before a hospital identifier, longest first.
const hospitalIdentifierLabels = [
  'UHID / MR No', 'UHID/MR No', 'Registration Number', 'Registration No', 'Hospital Number', 'Hospital No',
  'Admission Number', 'Admission No', 'Encounter ID', 'Patient ID', 'Patient No', 'MR Number', 'MRD Number',
  'IP Number', 'OP Number', 'Order Number', 'Order No', 'Visit Number', 'Visit No', 'Visit ID', 'IPD No', 'OPD No',
  'MRD No', 'UHID No', 'Reg. No.', 'Reg. No', 'Reg No', 'MR No', 'IP No', 'OP No', 'Pt ID', 'UHID', 'MRD', 'MRN',
];

final _label = [
  for (final l in hospitalIdentifierLabels)
    l
        .split(' ')
        .map((w) => RegExp.escape(w.replaceAll('.', '')).replaceAll('/', r'\s*/\s*') + (w.endsWith('.') ? r'\.?' : ''))
        .join(r'\s*'),
].join('|');

/// A label, its separator, and a value that holds at least one digit
/// ("UHID: SYN-0042", "IP No 26/0412"). Only such labelled values match.
final _labelled = RegExp(
  '(?<![A-Za-z])($_label)(?![A-Za-z])(\\s*[:#\\-–.]?\\s*)((?=[A-Za-z0-9/\\-]*\\d)[A-Za-z0-9][A-Za-z0-9/\\-]*)',
  caseSensitive: false,
);

/// Placeholder written where an identifier value was.
const removedIdentifier = '[removed]';

/// [text] with every labelled hospital identifier value replaced by
/// [removedIdentifier]; the labels and all other text are kept as they
/// are. Conservative: a value is replaced only right after a known label
/// and only when it contains a digit.
String redactHospitalIdentifiers(String text) =>
    text.replaceAllMapped(_labelled, (m) => '${m[1]}${m[2]}$removedIdentifier');
