/// "Dr.SELF", "Self", "-": a referral to oneself, not a doctor to show.
bool isRealDoctor(String? doctor) {
  final d = doctor?.replaceAll(RegExp(r'^dr\.?\s*', caseSensitive: false), '').trim().toLowerCase();
  return d != null && d.isNotEmpty && !const {'self', '-', 'na', 'n/a', 'nil', 'none'}.contains(d);
}
