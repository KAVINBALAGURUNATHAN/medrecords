import '../../documents/domain/document_date_kind.dart';
import '../../documents/domain/document_type.dart';

/// What background reading keeps from cloud AI's reply: the document's type,
/// its medical date and the patient name printed on it, nothing else. Any may
/// be null ("Other", "Date not known", no name): nothing is guessed.
///
/// The printed name is only ever used to SUGGEST whose record it is; the
/// record stays Unassigned until the user confirms (never assigned here).
class TypeAndDate {
  const TypeAndDate({
    this.type,
    this.date,
    this.dateKind,
    this.patientName,
    this.suggestedDate,
    this.suggestionEvidence,
    this.suggestionHandwritten = false,
  });

  /// A type other than Other, stated by cloud AI as FOUND.
  final DocumentType? type;

  /// A date printed in the document (FOUND, with the text it was read from).
  final DateTime? date;

  /// What [date] is, from the label printed next to it (null when unlabelled).
  final DocumentDateKind? dateKind;

  /// The patient name exactly as printed (FOUND, not blank). Personal data:
  /// never log it.
  final String? patientName;

  /// When no date was read for sure: the one possible reading of a date
  /// written on it (often by hand), for the user to confirm. Never applied
  /// to the record by itself. Null when there is none or [date] is set.
  final DateTime? suggestedDate;

  /// That date exactly as written.
  final String? suggestionEvidence;
  final bool suggestionHandwritten;

  bool get isEmpty => type == null && date == null;
}

/// Reads [TypeAndDate] from the extraction reply (the backend's JSON shape,
/// see backend/app/prompt.py). [today] (the phone's date) rejects a date in
/// the future. Every other part of the reply is ignored and never kept.
TypeAndDate typeAndDateFromReply(Map<String, Object?> reply, {required DateTime today}) {
  final type = _type(reply['document_type']);
  var date = _date(reply['document_date'], today);
  DocumentDateKind? kind;
  if (date != null) {
    final label = reply['date_label'];
    kind = label is Map && label['status'] == 'FOUND' && label['value'] is String
        ? DocumentDateKind.fromPrintedLabel(label['value'] as String)
        : null;
  } else if (type == DocumentType.dischargeSummary) {
    // A discharge summary's printed date is often only "Date of discharge".
    final discharge = reply['discharge'];
    if (discharge is Map) {
      date = _date(discharge['discharge_date'], today);
      if (date != null) kind = DocumentDateKind.discharge;
    }
  }
  final suggestion = date == null ? reply['date_suggestion'] : null;
  final suggestedDate = suggestion is Map ? _isoDay(suggestion['value'], today) : null;
  final evidence = suggestion is Map && suggestion['evidence'] is String ? (suggestion['evidence'] as String).trim() : null;
  final hasSuggestion = suggestedDate != null && evidence != null && evidence.isNotEmpty;
  return TypeAndDate(
    type: type,
    date: date,
    dateKind: kind,
    patientName: _name(reply['patient_name']),
    suggestedDate: hasSuggestion ? suggestedDate : null,
    suggestionEvidence: hasSuggestion ? evidence : null,
    suggestionHandwritten: hasSuggestion && suggestion is Map && suggestion['handwritten'] == true,
  );
}

String? _name(Object? field) {
  if (field is! Map || field['status'] != 'FOUND') return null;
  final value = field['value'];
  if (value is! String) return null;
  final name = value.trim().replaceAll(RegExp(r'\s+'), ' ');
  return name.isEmpty || name.length > 100 ? null : name;
}

DocumentType? _type(Object? field) {
  if (field is! Map || field['status'] != 'FOUND') return null;
  final value = field['value'];
  if (value is! String) return null;
  final type = DocumentType.fromId(value.trim());
  return type == DocumentType.other ? null : type;
}

final _isoDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// A FOUND date with its printed text; a real calendar day, not in the
/// future, not before 1900.
DateTime? _date(Object? field, DateTime today) {
  if (field is! Map || field['status'] != 'FOUND') return null;
  final value = field['value'];
  final evidence = field['evidence'];
  if (value is! String || evidence is! String || !RegExp(r'\d').hasMatch(evidence)) return null;
  return _isoDay(value, today);
}

/// A YYYY-MM-DD string as a real calendar day, not in the future, not
/// before 1900.
DateTime? _isoDay(Object? value, DateTime today) {
  if (value is! String) return null;
  final m = _isoDate.firstMatch(value.trim());
  if (m == null) return null;
  final y = int.parse(m[1]!), mo = int.parse(m[2]!), d = int.parse(m[3]!);
  final date = DateTime(y, mo, d);
  if (date.year != y || date.month != mo || date.day != d) return null;
  if (y < 1900 || date.isAfter(DateTime(today.year, today.month, today.day))) return null;
  return date;
}
