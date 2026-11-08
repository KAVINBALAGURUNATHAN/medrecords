import 'package:flutter/foundation.dart';

import 'medical_details.dart';
import 'medical_document.dart';

/// Where a saved record stands with reading its details.
enum DocumentAnalysisStatus { notAnalyzed, processing, completed, failed }

/// What the saved record says, with nothing running. Text was read (or an
/// engine suggested details): completed. No reading and no details: not
/// analyzed. Details typed by hand: null, as there is nothing to say and
/// reading again could only compete with what the person entered.
DocumentAnalysisStatus? storedAnalysisStatus(MedicalDocument d) {
  final read = d.extractionEngine != null ||
      d.extractionSource == ExtractionSource.pdfText ||
      d.extractionSource == ExtractionSource.ocr;
  if (read) return DocumentAnalysisStatus.completed;
  return _hasDetails(d) ? null : DocumentAnalysisStatus.notAnalyzed;
}

bool _hasDetails(MedicalDocument d) {
  bool has(String? s) => s != null && s.trim().isNotEmpty;
  return d.documentDate != null ||
      d.followUpDate != null ||
      has(d.doctor) ||
      has(d.hospital) ||
      has(d.patientName) ||
      has(d.diagnosis) ||
      has(d.notes) ||
      has(d.testsOrdered) ||
      has(d.followUpInstructions) ||
      d.labResults.isNotEmpty ||
      d.unresolvedLabResults.isNotEmpty ||
      d.medicines.isNotEmpty ||
      d.imaging != null ||
      d.bill != null ||
      d.discharge != null ||
      d.otherDetails.isNotEmpty;
}

/// Readings under way and failed in this run of the app. Not stored (no
/// schema change): after a restart a failed record shows "Not analyzed", with
/// the same action, and nothing can still be running.
class DocumentAnalysisTracker extends ChangeNotifier {
  final _running = <int>{};
  final _failed = <int>{};

  /// False when [id] is already being read: the caller must not start again.
  bool begin(int id) {
    if (!_running.add(id)) return false;
    _failed.remove(id);
    notifyListeners();
    return true;
  }

  void finish(int id, {required bool failed}) {
    _running.remove(id);
    if (failed) _failed.add(id);
    notifyListeners();
  }

  DocumentAnalysisStatus? statusOf(MedicalDocument d) {
    if (_running.contains(d.id)) return DocumentAnalysisStatus.processing;
    final stored = storedAnalysisStatus(d);
    if (stored == DocumentAnalysisStatus.notAnalyzed && _failed.contains(d.id)) return DocumentAnalysisStatus.failed;
    return stored;
  }

  @visibleForTesting
  void reset() {
    _running.clear();
    _failed.clear();
  }
}

/// One for the app: a list and a details screen show the same reading.
final documentAnalysis = DocumentAnalysisTracker();
