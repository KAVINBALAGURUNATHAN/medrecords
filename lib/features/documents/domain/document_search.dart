import 'document_query.dart';
import 'medical_document.dart';

/// Finds documents for a [DocumentQuery]. The search screen only depends on
/// this interface, so OCR or semantic search can replace the local
/// implementation without changing the UI.
abstract interface class DocumentSearch {
  /// Matching documents, newest document date first. Emits again whenever
  /// records change.
  Stream<List<MedicalDocument>> search(DocumentQuery query);
}
