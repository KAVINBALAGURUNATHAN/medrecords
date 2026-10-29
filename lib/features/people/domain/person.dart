import '../../documents/domain/medical_document.dart';
import '../../../l10n/l10n.dart';

/// True for the user themself: relation "Me" (stored by onboarding and the
/// English suggestion) or the Tamil suggestion "நான்".
bool isMeRelation(String? relation) {
  final r = relation?.trim().toLowerCase();
  return r == 'me' || r == 'நான்'; // l10n-ignore: stored relation values, not UI text
}

/// A family member whose records are kept in the app. Only what the user
/// typed: a name and an optional relation ("Me", "Mother").
class Person {
  const Person({
    required this.id,
    required this.name,
    this.relation,
    required this.createdAt,
  });

  final int id;
  final String name;

  /// As typed (or tapped as a chip) by the user; null when not given. Never
  /// inferred: not from a document ("W/o", "S/o", age, sex, titles), not
  /// from the name, and the add-member dialog always starts empty. The only
  /// value the app writes itself is "Me" in onboarding, where the user
  /// is creating their own profile.
  final String? relation;
  final DateTime createdAt;

  /// "Asha (Mother)", or just the name when there is no distinct relation.
  /// The app's own "Me" is shown in the app's language ("நான்").
  String get displayName {
    final r = relation?.trim();
    if (r == null || r.isEmpty || r.toLowerCase() == name.toLowerCase()) {
      return name;
    }
    return '$name (${isMe ? currentL10n.relationMe : r})';
  }

  /// The user themself (relation "Me" / "நான்").
  bool get isMe => isMeRelation(relation);
}

/// Whose records to show: everyone, one person, or records not yet
/// assigned to anyone.
class PersonFilter {
  const PersonFilter._(this._kind, this.personId);

  static const all = PersonFilter._(_Kind.all, null);
  static const unassigned = PersonFilter._(_Kind.unassigned, null);
  const PersonFilter.person(int id) : this._(_Kind.person, id);

  final _Kind _kind;

  /// Only for a single person.
  final int? personId;

  bool get isAll => _kind == _Kind.all;
  bool get isUnassigned => _kind == _Kind.unassigned;

  bool matches(MedicalDocument doc) => matchesPersonId(doc.personId);

  /// Same rule for anything that belongs to a person (e.g. appointments).
  bool matchesPersonId(int? id) => switch (_kind) {
        _Kind.all => true,
        _Kind.unassigned => id == null,
        _Kind.person => id == personId,
      };

  /// The filter for an owner id: that person, or unassigned for null.
  static PersonFilter ofOwner(int? personId) => personId == null ? unassigned : PersonFilter.person(personId);

  /// The filter that shows [doc]'s owner (unassigned when it has none).
  static PersonFilter forDocument(MedicalDocument doc) =>
      doc.personId == null ? unassigned : PersonFilter.person(doc.personId!);

  @override
  bool operator ==(Object other) =>
      other is PersonFilter && other._kind == _kind && other.personId == personId;

  @override
  int get hashCode => Object.hash(_kind, personId);
}

enum _Kind { all, unassigned, person }
