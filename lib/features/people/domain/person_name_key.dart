/// The one rule for "is this the same family member's name?" (v26).
///
/// Two people may never share a key. The key is the name with leading and
/// trailing whitespace removed, every run of whitespace collapsed to one
/// space, and lower-cased ("  Kavin  Balagurunathan " and
/// "kavin balagurunathan" are the same person). Letters, digits and
/// punctuation are otherwise kept, so Tamil names compare exactly as typed.
///
/// This is deliberately NOT `normalizePersonName` (patient_identity.dart),
/// which also drops titles ("Mrs."), relation suffixes and separators to
/// match a printed patient name against a family member: that looser rule
/// is for identity checks, while this key decides which names are taken.
String personNameKey(String name) => name.trim().replaceAll(_spaces, ' ').toLowerCase();

final _spaces = RegExp(r'\s+');

/// Saving was refused: another family member already has this name (after
/// [personNameKey]). Nothing was written.
class DuplicatePersonNameException implements Exception {
  const DuplicatePersonNameException(this.existingPersonId);

  /// The family member who already has the name.
  final int existingPersonId;

  @override
  String toString() => 'DuplicatePersonNameException(existing: $existingPersonId)';
}

/// Family members whose names share one key: created before names had to
/// be unique (before v26). Shown for the user to resolve; never merged.
class DuplicateNameGroup {
  const DuplicateNameGroup(this.key, this.personIds);

  final String key;

  /// Oldest first.
  final List<int> personIds;
}
