import 'dart:typed_data';

import 'field_review.dart';
import 'medical_document.dart';
import 'verification_status.dart';

/// What the cloud check needs from saved records (v22). Kept apart from
/// DocumentRepository so existing fakes stay small.
abstract interface class CloudCheckRecords {
  Future<MedicalDocument?> findById(int id);

  /// The plain bytes of one page file (decrypted in memory).
  Future<Uint8List> readPage(DocumentPage page);

  Future<void> saveFieldReviews(int documentId, List<FieldReview> reviews);

  Future<void> setVerificationStatus(int documentId, DocumentVerificationStatus status, {DateTime? at});

  /// Marks lab rows (by review row key, 'lab:hb#0') approved or not: a
  /// row with a value to check stays out of Test Results and charts until
  /// the person settles it.
  Future<void> setLabRowsApproved(int documentId, Map<String, bool> byRowKey);

  /// "Use cloud reading" on a saved record: [fieldKey]'s value becomes
  /// the cloud reading of its review; the review records the person's
  /// choice. Only for values the person can see on the record.
  Future<void> useCloudReading(int documentId, FieldReview review);

  /// "Keep saved value": the review records the person's choice.
  Future<void> keepSavedValue(int documentId, FieldReview review);
}
