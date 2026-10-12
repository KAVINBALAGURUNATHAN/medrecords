import '../../../l10n/l10n.dart';

/// Blood groups the user can pick. Stored as [label].
enum BloodGroup {
  aPos('A+'),
  aNeg('A-'),
  bPos('B+'),
  bNeg('B-'),
  abPos('AB+'),
  abNeg('AB-'),
  oPos('O+'),
  oNeg('O-'),
  unknown('Unknown');

  const BloodGroup(this.label);

  /// Stored value (A+ … O-, Unknown); not translated.
  final String label;

  /// What the user sees: "Unknown" in the app's language, the group as is.
  String get displayLabel => this == unknown ? currentL10n.emergBloodUnknown : label;

  static BloodGroup? fromLabel(String? label) =>
      values.where((g) => g.label == label).firstOrNull;
}

/// An emergency contact exactly as typed.
class EmergencyContact {
  const EmergencyContact({this.name, this.phone, this.relation});

  final String? name;
  final String? phone;
  final String? relation;

  bool get isEmpty => name == null && phone == null && relation == null;

  /// "Ravi (Son)", "Ravi", "Son" or null.
  String? get title {
    if (name != null && relation != null) return '$name ($relation)';
    return name ?? relation;
  }
}

/// What the user typed on a person's emergency card. Every value is stored
/// and shown as entered; blanks are null. Nothing is filled in by the app.
class EmergencyDetails {
  const EmergencyDetails({
    this.bloodGroup,
    this.allergies,
    this.conditions,
    this.implantsDevices,
    this.contact1 = const EmergencyContact(),
    this.contact2 = const EmergencyContact(),
    this.doctorName,
    this.doctorPhone,
    this.notes,
    this.updatedAt,
  });

  final BloodGroup? bloodGroup;
  final String? allergies;

  /// The user's own list, e.g. "Type 2 diabetes".
  final String? conditions;
  final String? implantsDevices;
  final EmergencyContact contact1;
  final EmergencyContact contact2;
  final String? doctorName;
  final String? doctorPhone;
  final String? notes;

  /// Set by the repository when saved; null for an unsaved draft.
  final DateTime? updatedAt;

  /// Contacts that have anything filled in, in order.
  List<EmergencyContact> get contacts => [
        if (!contact1.isEmpty) contact1,
        if (!contact2.isEmpty) contact2,
      ];

  /// True when nothing at all was entered (such a card is not kept).
  bool get isEmpty =>
      bloodGroup == null &&
      allergies == null &&
      conditions == null &&
      implantsDevices == null &&
      contact1.isEmpty &&
      contact2.isEmpty &&
      doctorName == null &&
      doctorPhone == null &&
      notes == null;

  /// Trims every value and turns blanks into null.
  EmergencyDetails normalized() => EmergencyDetails(
        bloodGroup: bloodGroup,
        allergies: blankToNull(allergies),
        conditions: blankToNull(conditions),
        implantsDevices: blankToNull(implantsDevices),
        contact1: EmergencyContact(
          name: blankToNull(contact1.name),
          phone: blankToNull(contact1.phone),
          relation: blankToNull(contact1.relation),
        ),
        contact2: EmergencyContact(
          name: blankToNull(contact2.name),
          phone: blankToNull(contact2.phone),
          relation: blankToNull(contact2.relation),
        ),
        doctorName: blankToNull(doctorName),
        doctorPhone: blankToNull(doctorPhone),
        notes: blankToNull(notes),
        updatedAt: updatedAt,
      );
}

String? blankToNull(String? s) {
  final t = s?.trim();
  return (t == null || t.isEmpty) ? null : t;
}
