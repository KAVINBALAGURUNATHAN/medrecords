import 'dart:async';

import '../domain/document_query.dart';
import '../domain/document_repository.dart';
import '../domain/document_search.dart';
import '../domain/medical_document.dart';

/// Plain text matching over the records on the device.
///
/// The record list (without extracted text) is watched once and shared by
/// every search stream, so each keystroke only filters in memory. Words
/// found only in a record's extracted (PDF/OCR) text are looked up in the
/// database, so that text is never loaded for a search.
class LocalDocumentSearch implements DocumentSearch {
  LocalDocumentSearch(this._documents);

  final DocumentRepository _documents;

  final _listeners = <MultiStreamController<List<MedicalDocument>>>{};
  StreamSubscription<List<MedicalDocument>>? _source;
  List<MedicalDocument>? _latest;

  /// Lowercased searchable fields per loaded record, kept as long as that
  /// list is.
  final _searchable = Expando<String>('searchable');

  @override
  Stream<List<MedicalDocument>> search(DocumentQuery query) =>
      _records().asyncMap((all) => _filter(all, query));

  Future<List<MedicalDocument>> _filter(List<MedicalDocument> all, DocumentQuery query) async {
    final hits = <String, Set<int>>{};
    for (final term in query.terms) {
      hits[term] ??= await _documents.idsWithExtractedTextContaining(term);
    }
    return [
      for (final doc in all)
        if (query.matches(
          doc,
          searchableText: _searchable[doc] ??= DocumentQuery.searchableTextOf(doc),
          textElsewhere: (term) => hits[term]?.contains(doc.id) ?? false,
        ))
          doc,
    ];
  }

  /// The shared record list: the latest value goes to each new listener at
  /// once. The database is watched while anyone listens.
  Stream<List<MedicalDocument>> _records() => Stream.multi((controller) {
        _listeners.add(controller);
        final latest = _latest;
        if (latest != null) controller.add(latest);
        _source ??= _documents.watchSummaries().listen(
          (docs) {
            _latest = docs;
            for (final l in _listeners.toList()) {
              l.add(docs);
            }
          },
          onError: (Object e, StackTrace s) {
            for (final l in _listeners.toList()) {
              l.addError(e, s);
            }
          },
        );
        controller.onCancel = () {
          _listeners.remove(controller);
          // The search screen cancels the old query's stream right before
          // listening to the next one: keep the source for that moment.
          scheduleMicrotask(() {
            if (_listeners.isNotEmpty) return;
            unawaited(_source?.cancel());
            _source = null;
            _latest = null;
          });
        };
      });
}
