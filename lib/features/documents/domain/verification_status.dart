/// Cloud check state of a whole record (documents.verification_status).
enum DocumentVerificationStatus {
  /// Saved before the cloud check existed (null in the database).
  notChecked('not_checked'),

  /// Nothing needed the cloud: text from a PDF (exact), or the phone's
  /// checks found nothing to ask about.
  locallyChecked('locally_checked'),

  /// Waiting to be sent (skipped, timed out, or the app was closed).
  pending('pending'),

  /// Checked by cloud AI (which is not a guarantee that every value is
  /// right).
  cloudChecked('cloud_checked'),

  /// Tried and failed (after retries); values stay as checked on the phone.
  failed('verification_failed'),

  /// This version of the app has no cloud service.
  unavailable('cloud_unavailable');

  const DocumentVerificationStatus(this.dbValue);

  final String dbValue;

  static DocumentVerificationStatus fromDb(String? v) =>
      values.where((s) => s.dbValue == v).firstOrNull ?? notChecked;
}
