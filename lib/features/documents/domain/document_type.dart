/// Kind of medical document. Persisted by [name], so renaming a value
/// requires a database migration; adding new values does not.
enum DocumentType {
  prescription('Prescription'),
  labReport('Lab Report'),
  doctorVisit('Doctor Visit'),
  scan('Scan / Imaging'),
  dischargeSummary('Discharge Summary'),
  appointment('Appointment'),
  invoice('Bill / Invoice'),
  vaccination('Vaccination'),
  referral('Referral'),
  other('Other');

  const DocumentType(this.label);

  final String label;

  static DocumentType fromName(String name) => DocumentType.values.firstWhere(
        (t) => t.name == name,
        orElse: () => DocumentType.other,
      );
}
