import 'package:flutter/foundation.dart';

import '../../documents/domain/document_query.dart';

/// The Records filters (type, category, hospital, date) shared by the
/// Timeline and the "By category" drill-down screens, so they survive
/// switching between the two. Session only: never saved. Whose records
/// are shown is not part of it (that is the app-wide active person), so
/// the filters stay when the person changes.
class RecordsFilter extends ChangeNotifier {
  DocumentQuery _value = const DocumentQuery();

  DocumentQuery get value => _value;

  set value(DocumentQuery query) {
    // Only the filters are shared: no search text, no person.
    final next = DocumentQuery(
      type: query.type,
      dateFilter: query.dateFilter,
      customStart: query.customStart,
      customEnd: query.customEnd,
      category: query.category,
      hospitalId: query.hospitalId,
      unknownHospital: query.unknownHospital,
    );
    if (_same(next, _value)) return;
    _value = next;
    notifyListeners();
  }

  void clear() => value = const DocumentQuery();

  static bool _same(DocumentQuery a, DocumentQuery b) =>
      a.type == b.type &&
      a.dateFilter == b.dateFilter &&
      a.customStart == b.customStart &&
      a.customEnd == b.customEnd &&
      a.category == b.category &&
      a.hospitalId == b.hospitalId &&
      a.unknownHospital == b.unknownHospital;
}
