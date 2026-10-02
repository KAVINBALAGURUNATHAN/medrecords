import '../domain/document_query.dart';
import '../domain/document_repository.dart';
import '../domain/document_search.dart';
import '../domain/medical_document.dart';

/// Plain text matching over the metadata already on the device.
class LocalDocumentSearch implements DocumentSearch {
  LocalDocumentSearch(this._documents);

  final DocumentRepository _documents;

  @override
  Stream<List<MedicalDocument>> search(DocumentQuery query) => _documents
      .watchAll()
      .map((all) => all.where((d) => query.matches(d)).toList());
}
