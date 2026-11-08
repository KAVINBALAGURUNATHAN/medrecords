import '../../../core/config/app_features.dart';
import 'dart:async';

import '../domain/document_query.dart';
import '../domain/document_repository.dart';
import '../domain/document_search.dart';
import '../domain/medical_document.dart';
import '../../people/domain/person.dart';

/// Plain text matching over the records on the device.
///
/// The record list (without extracted text) is watched once and shared by
/// every search stream, so each keystroke only filters in memory. Words
/// found only in a record's extracted (PDF/OCR) text are looked up in the
/// database, so that text is never loaded for a search.
class LocalDocumentSearch implements DocumentSearch {
  LocalDocumentSearch(this._documents);

  final DocumentRepository _documents;

  /// One shared, person-scoped record list per [PersonFilter] being
  /// searched (usually just one).
  final _shared = <PersonFilter, _SharedRecords>{};

  /// Lowercased searchable fields per loaded record, kept as long as that
  /// list is.
  final _searchable = Expando<String>('searchable');

  /// Only [DocumentQuery.person]'s records are loaded (filtered in the
  /// database); other people's records never reach the search.
  @override
  Stream<List<MedicalDocument>> search(DocumentQuery query) =>
      _records(query.person).asyncMap((all) => _filter(all, query));

  Future<List<MedicalDocument>> _filter(List<MedicalDocument> all, DocumentQuery query) async {
    final hits = <String, Set<int>>{};
    for (final term in AppFeatures.fileOnlyRecords ? const <String>[] : query.terms) {
      hits[term] ??= await _documents.idsWithExtractedTextContaining(term, person: query.person);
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

  /// The shared record list of [person]: the latest value goes to each new
  /// listener at once. The database is watched while anyone listens.
  Stream<List<MedicalDocument>> _records(PersonFilter person) => Stream.multi((controller) {
        final shared = _shared.putIfAbsent(person, _SharedRecords.new);
        shared.listeners.add(controller);
        final latest = shared.latest;
        if (latest != null) controller.add(latest);
        shared.source ??= _documents.watchSummaries(person: person).listen(
          (docs) {
            shared.latest = docs;
            for (final l in shared.listeners.toList()) {
              l.add(docs);
            }
          },
          onError: (Object e, StackTrace s) {
            for (final l in shared.listeners.toList()) {
              l.addError(e, s);
            }
          },
        );
        controller.onCancel = () {
          shared.listeners.remove(controller);
          // The search screen cancels the old query's stream right before
          // listening to the next one: keep the source for that moment.
          scheduleMicrotask(() {
            if (shared.listeners.isNotEmpty) return;
            unawaited(shared.source?.cancel());
            shared.source = null;
            shared.latest = null;
            if (identical(_shared[person], shared)) _shared.remove(person);
          });
        };
      });
}

class _SharedRecords {
  final listeners = <MultiStreamController<List<MedicalDocument>>>{};
  StreamSubscription<List<MedicalDocument>>? source;
  List<MedicalDocument>? latest;
}
