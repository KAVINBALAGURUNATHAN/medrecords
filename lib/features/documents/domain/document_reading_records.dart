import 'dart:typed_data';

import 'document_date_kind.dart';
import 'document_type.dart';
import 'medical_document.dart';

/// What background reading of type and date needs from saved records.
/// Kept apart from DocumentRepository so existing fakes stay small.
///
/// A record waits for reading while its verification status is pending and
/// it has no extraction engine (file-only uploads); once read it has engine
/// cloudAi and status cloudChecked. No schema change: existing columns.
abstract interface class DocumentReadingRecords {
  /// Records still waiting to be read, oldest first.
  Future<List<MedicalDocument>> awaitingReading();

  Future<MedicalDocument?> findById(int id);

  /// The plain bytes of one page file (decrypted in memory).
  Future<Uint8List> readPage(DocumentPage page);

  /// Marks record [documentId] as read and stores ONLY [type] and [date]
  /// (with [dateKind]) and the printed [patientName]. A type is set only on a
  /// record that is still Other, a date only on a record without one, a name
  /// only on a record without one: never over a value already set. Never
  /// changes whose record it is (the person): the name is only a suggestion
  /// the user confirms. Nothing happens if the record was read before or no
  /// longer exists.
  Future<void> saveTypeAndDate(
    int documentId, {
    DocumentType? type,
    DateTime? date,
    DocumentDateKind? dateKind,
    String? patientName,
  });
}
