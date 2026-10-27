import 'person.dart';

/// Whether the patient name printed on a document belongs to the family
/// member a record is being saved for. Pure rules, no UI and no database.
///
/// The person selected in the app (the active person) is never evidence:
/// only the name read from the document is compared with the profile name.
enum IdentityStatus {
  /// The document's name is the person's name (ignoring case, spacing,
  /// punctuation, titles and initials).
  match,

  /// The document names someone else. Never assumed to be the same person.
  mismatch,

  /// No name on the document, or it could not be read clearly.
  unverified,

  /// The record is not being saved for anyone (unassigned).
  noPerson,
}

/// How the user settled whose record this is. Carried with every save so
/// the repository can check it again (see [enforceIdentity]).
enum IdentityDecision {
  /// The document's name matches the person; nothing to confirm.
  verifiedMatch,

  /// The user chose the person (or Unassigned) themself in a picker.
  userChoseOtherPerson,

  /// The user read the warning that the document names someone else and
  /// explicitly confirmed it is still this person's record (two steps).
  userConfirmedDespiteMismatch,

  /// No (clear) name on the document; the user confirmed whose it is.
  userConfirmedUnverified,

  /// Nothing was read from the document (details typed by hand) and the
  /// user confirmed whose it is. Only covers a document with no name.
  manualEntry,

  /// Set by the app, not the user: the document's name matched no single
  /// family member (or none was read clearly), so the record is saved
  /// Unassigned and the patient is not confirmed. Covers no person at all
  /// (only [IdentityStatus.noPerson]); assigning it later is checked as usual.
  autoUnassigned,
}

/// The user's decision for one save, with what it was checked against.
class IdentityResolution {
  const IdentityResolution(
    this.decision, {
    required this.personId,
    this.documentName,
    this.nameUncertain = false,
  });

  final IdentityDecision decision;

  /// The family member the decision was made for (null = unassigned). A
  /// decision never carries over to another person.
  final int? personId;

  /// The patient name as read from the document, before any edit by the
  /// user; null when none was read.
  final String? documentName;

  /// [documentName] was read unclearly and has not been confirmed.
  final bool nameUncertain;

  @override
  String toString() => 'IdentityResolution(${decision.name}, person: $personId)';
}

/// Saving would put a record under a person the document does not name,
/// or under someone without the user confirming it.
class IdentityNotResolvedException implements Exception {
  const IdentityNotResolvedException(this.status, {this.reason});

  final IdentityStatus status;
  final String? reason;

  @override
  String toString() => 'IdentityNotResolvedException(${status.name}${reason == null ? '' : ': $reason'})';
}

// ------------------------------------------------------------- normalising

/// Titles and honorifics written before a name (English and Indian).
const _titles = {
  'mr', 'mrs', 'ms', 'miss', 'mx', 'dr', 'smt', 'shri', 'sri', 'shree', 'selvi', 'selvan', //
  'thiru', 'thirumathi', 'tmt', 'kumari', 'kum', 'master', 'mast', 'baby', 'prof',
  'திரு', 'திருமதி', 'செல்வி', 'செல்வன்', // l10n-ignore: honorifics to remove, not UI text
};

/// Titles that are also given names: kept when nothing else is written.
const _nameLikeTitles = {'selvi', 'selvan', 'kumari', 'baby', 'master'};

/// "W/o Ravi", "S/O. Kumar", "wife of Ravi" ... : the relative's name that
/// follows is not the patient's, so it is removed with the marker.
final _relationSuffix = RegExp(
  r'(^|[\s,.(])([wsdcbh]\s*/\s*o|wife\s+of|son\s+of|daughter\s+of|husband\s+of|care\s+of|baby\s+of)\b.*$',
  caseSensitive: false,
);

/// Anything that is not a letter, a combining mark (Tamil vowel signs) or a
/// space separates words.
final _separators = RegExp(r'[^\p{L}\p{M}\s]+', unicode: true);
final _spaces = RegExp(r'\s+');

/// The words of a person's name, lower case, without punctuation, digits,
/// leading titles ("Mrs", "Smt", "Thiru" ...) or a relation suffix ("W/o
/// Ravi"). Initials stay as one-letter words: "K. Lalitha" -> "k lalitha".
/// Titles alone are no name, except those that are also given names
/// ("Selvi" alone is a name; "Mrs." alone is empty).
String normalizePersonName(String? raw) => _words(raw).join(' ');

List<String> _words(String? raw) {
  if (raw == null) return const [];
  var s = raw.replaceFirst(_relationSuffix, ' ');
  s = s.replaceAll(_separators, ' ').toLowerCase().trim();
  if (s.isEmpty) return const [];
  final words = s.split(_spaces);
  var start = 0;
  while (start < words.length && _titles.contains(words[start])) {
    start++;
  }
  // Only titles: "Mrs." is no name, but "Selvi" is also a given name.
  if (start == words.length) return [for (final w in words) if (_nameLikeTitles.contains(w)) w];
  return words.sublist(start);
}

/// True when [a] and [b] name the same person: the same full words in any
/// order, where either may also have initials ("K. Lalitha" = "Lalitha K" =
/// "Lalitha"). Initials alone never match, and different initials on both
/// sides ("K Lalitha" vs "R Lalitha") are different people.
bool personNamesMatch(String? a, String? b) {
  final x = _words(a), y = _words(b);
  final fullX = [for (final w in x) if (w.runes.length > 1) w]..sort();
  final fullY = [for (final w in y) if (w.runes.length > 1) w]..sort();
  if (fullX.isEmpty || fullY.isEmpty) return false;
  if (fullX.join(' ') != fullY.join(' ')) return false;
  final initX = {for (final w in x) if (w.runes.length == 1) w};
  final initY = {for (final w in y) if (w.runes.length == 1) w};
  if (initX.isEmpty || initY.isEmpty) return true;
  return initX.containsAll(initY) || initY.containsAll(initX);
}

// ------------------------------------------------------------------ checks

/// Compares the name read from a document with [person]'s name.
/// No person -> [IdentityStatus.noPerson]. No readable name, or one read
/// with doubt ([uncertain]) -> [IdentityStatus.unverified]. Otherwise match
/// only by [personNamesMatch]; any other name is a mismatch.
IdentityStatus checkIdentity(String? extractedName, {bool uncertain = false, required Person? person}) {
  if (person == null) return IdentityStatus.noPerson;
  if (uncertain || normalizePersonName(extractedName).isEmpty) return IdentityStatus.unverified;
  return personNamesMatch(extractedName, person.name) ? IdentityStatus.match : IdentityStatus.mismatch;
}

/// [checkIdentity] over every name the record carries (the name as read
/// and the name being saved, which the user may have edited): any mismatch
/// wins, then unverified; match only when every given name matches.
IdentityStatus checkIdentityAll(Iterable<String?> names, {bool uncertain = false, required Person? person}) {
  if (person == null) return IdentityStatus.noPerson;
  final given = [for (final n in names) if (normalizePersonName(n).isNotEmpty) n];
  if (given.isEmpty) return IdentityStatus.unverified;
  final statuses = [for (final n in given) checkIdentity(n, person: person)];
  if (statuses.contains(IdentityStatus.mismatch)) return IdentityStatus.mismatch;
  if (uncertain) return IdentityStatus.unverified;
  return IdentityStatus.match;
}

/// Family members whose name matches the document's name (same rule as a
/// match), in the order given. Exactly one candidate for a name read
/// clearly is the owner a new import is assigned to ([autoOwner]).
List<Person> identityCandidates(String? extractedName, Iterable<Person> people) =>
    [for (final p in people) if (personNamesMatch(extractedName, p.name)) p];

/// Whose a newly read document is, from its printed patient name alone:
/// the one family member whose name matches ([identityCandidates]), or null
/// (Unassigned, not confirmed) when the name is missing, read with doubt
/// ([uncertain]), or matches nobody or several members. The app's active
/// person is never evidence.
Person? autoOwner(String? extractedName, Iterable<Person> people, {bool uncertain = false}) {
  if (uncertain || normalizePersonName(extractedName).isEmpty) return null;
  final matches = identityCandidates(extractedName, people);
  return matches.length == 1 ? matches.single : null;
}

/// Whether [decision] settles [status]. A mismatch needs the explicit
/// confirmation; a missing or unclear name needs the user to have chosen or
/// confirmed the person; [IdentityDecision.manualEntry] only covers a
/// document with no name at all.
bool decisionCovers(IdentityDecision decision, IdentityStatus status, {required bool documentHasName}) =>
    switch (status) {
      IdentityStatus.match || IdentityStatus.noPerson => true,
      IdentityStatus.mismatch => decision == IdentityDecision.userConfirmedDespiteMismatch,
      IdentityStatus.unverified => switch (decision) {
          IdentityDecision.userChoseOtherPerson ||
          IdentityDecision.userConfirmedUnverified ||
          IdentityDecision.userConfirmedDespiteMismatch => true,
          IdentityDecision.manualEntry => !documentHasName,
          IdentityDecision.verifiedMatch || IdentityDecision.autoUnassigned => false,
        },
    };

/// The shared rule every save goes through: recomputes the status for
/// [person] from the names themselves (never from the caller's claim) and
/// throws [IdentityNotResolvedException] unless [resolution] covers it and
/// was made for this same person. Returns the status.
IdentityStatus enforceIdentity({
  required Person? person,
  required String? savedName,
  required IdentityResolution? resolution,
  String? storedName,
}) {
  // "Unassigned, not confirmed" is set by the app only for no person.
  if (resolution?.decision == IdentityDecision.autoUnassigned && (person != null || resolution!.personId != null)) {
    throw const IdentityNotResolvedException(IdentityStatus.unverified, reason: 'autoUnassigned is only for no person');
  }
  final names = [resolution?.documentName, savedName, storedName];
  final status = checkIdentityAll(names, uncertain: resolution?.nameUncertain ?? false, person: person);
  if (status == IdentityStatus.match || status == IdentityStatus.noPerson) return status;
  if (resolution == null) {
    throw IdentityNotResolvedException(status, reason: 'no resolution');
  }
  if (resolution.personId != person?.id) {
    throw IdentityNotResolvedException(status, reason: 'resolution is for another person');
  }
  final hasName = names.any((n) => normalizePersonName(n).isNotEmpty);
  if (!decisionCovers(resolution.decision, status, documentHasName: hasName)) {
    throw IdentityNotResolvedException(status, reason: '${resolution.decision.name} does not cover it');
  }
  return status;
}
