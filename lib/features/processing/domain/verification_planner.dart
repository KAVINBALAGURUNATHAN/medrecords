import '../../documents/domain/document_type.dart';
import '../../documents/domain/field_review.dart';
import 'extracted_record.dart';
import 'page_image_renderer.dart';
import 'page_quality.dart';
import 'page_verification.dart';
import 'text_extraction.dart';

/// Which values are clinically critical: a cloud reading of these is only
/// ever a suggestion the person confirms (never applied automatically).
abstract final class CriticalFields {
  static const _criticalDoc = {
    'date', 'reportDate', 'followUpDate', 'followUpTime', 'diagnosis', 'followUpInstructions', 'admissionDate',
    'dischargeDate',
  };

  static bool isCritical(String fieldKey) {
    if (FieldKeys.isLab(fieldKey) || FieldKeys.isMed(fieldKey)) return true;
    if (FieldKeys.isPageFinding(fieldKey)) return true;
    if (fieldKey.toLowerCase().contains('allerg')) return true;
    if (fieldKey.startsWith('doc.')) return _criticalDoc.contains(fieldKey.substring(4));
    return true;
  }
}

/// Decides what the cloud check looks at (pure; no I/O):
///
/// - Text from a PDF itself is exact: nothing is sent.
/// - [VerificationMode.economy]: only doubtful pages (whole page) and
///   doubtful regions and values (regions).
/// - [VerificationMode.balanced]: economy, plus every page of a lab report,
///   prescription or discharge summary in full.
/// - [VerificationMode.high]: every page in full.
///
/// Regions and values are grouped per page (one entry per page), at most
/// [maxCloudPages] pages; the rest are counted as not checked.
abstract final class VerificationPlanner {
  static const importantTypes = {DocumentType.labReport, DocumentType.prescription, DocumentType.dischargeSummary};

  static VerificationPlan plan({
    required VerificationMode mode,
    required TextExtractionResult extraction,
    required ExtractedRecord record,
    Map<String, FieldReview> reviews = const {},
    Map<int, PageQualityReport> quality = const {},
    Map<int, OcrImageSize> sizes = const {},
    int maxPages = maxCloudPages,
  }) {
    if (extraction.method == ExtractionMethod.pdfText) return const VerificationPlan(textFromPdf: true);
    final pageCount = extraction.pagesProcessed ?? extraction.pageCount;
    if (pageCount < 1) return const VerificationPlan();
    final rowsByPage = <int, List<LayoutRow>>{};
    for (final r in extraction.layout) {
      rowsByPage.putIfAbsent(r.page, () => []).add(r);
    }
    final targets = fieldTargets(record, rowsByPage, reviews: reviews, sizes: {...extraction.pageSizes, ...sizes});
    final doubtful = {
      for (final t in targets.values.expand((l) => l))
        if (_isDoubtful(t.$1.fieldKey, record, reviews)) t.$1.fieldKey,
    };
    final important = importantTypes.contains(record.type.value);

    final plans = <PagePlan>[];
    for (var page = 1; page <= pageCount; page++) {
      final q = quality[page] ?? PageQualityReport(page: page);
      final onPage = [for (final t in targets[page] ?? const <(FieldTarget, PageBox?)>[]) t];
      final fields = [for (final t in onPage) t.$1];
      final doubtfulHere = [for (final t in onPage) if (doubtful.contains(t.$1.fieldKey)) t];
      final reasons = <String>{for (final i in q.issues) i.code};
      final whole = switch (mode) {
        VerificationMode.high => true,
        VerificationMode.balanced => important || q.wholePageDoubtful,
        VerificationMode.economy => q.wholePageDoubtful,
      };
      if (mode == VerificationMode.high) reasons.add('mode_high');
      if (important && mode == VerificationMode.balanced) reasons.add('important_document');
      if (whole) {
        plans.add(PagePlan(page: page, scope: CheckScope.page, fields: fields, reasons: reasons));
        continue;
      }
      final regions = [
        ...q.regions,
        for (final t in doubtfulHere) ?t.$2,
      ];
      if (doubtfulHere.isNotEmpty) reasons.add('doubtful_value');
      if (regions.isEmpty && doubtfulHere.isEmpty) continue;
      plans.add(PagePlan(
        page: page,
        scope: CheckScope.regions,
        regions: PageQualityAssessor.mergeRegions(regions),
        fields: [for (final t in doubtfulHere) t.$1],
        reasons: reasons,
      ));
    }
    // Most doubtful pages first when there are more than can be sent.
    if (plans.length > maxPages) {
      final ranked = [...plans]..sort((a, b) {
          int rank(PagePlan p) => (quality[p.page]?.wholePageDoubtful ?? false) ? 0 : (p.scope == CheckScope.page ? 1 : 2);
          final r = rank(a).compareTo(rank(b));
          return r != 0 ? r : a.page.compareTo(b.page);
        });
      final kept = ranked.take(maxPages).toList()..sort((a, b) => a.page.compareTo(b.page));
      return VerificationPlan(pages: kept, pagesNotChecked: plans.length - maxPages);
    }
    return VerificationPlan(pages: plans);
  }

  /// A value the phone was unsure about, or changed automatically.
  static bool _isDoubtful(String key, ExtractedRecord r, Map<String, FieldReview> reviews) {
    final review = reviews[key];
    if (review != null && (review.status.isOpen || review.status == FieldReviewStatus.autoCorrected)) return true;
    if (FieldKeys.isLab(key)) {
      final row = key.substring(0, key.lastIndexOf('.'));
      return reviews.entries.any((e) => e.key.startsWith('$row.') && (e.value.status.isOpen || e.value.status == FieldReviewStatus.autoCorrected));
    }
    return false;
  }

  /// Every value of [r] worth checking, by page, with its OCR row id and
  /// the row's box (0-1000; null when the image size is unknown).
  static Map<int, List<(FieldTarget, PageBox?)>> fieldTargets(
    ExtractedRecord r,
    Map<int, List<LayoutRow>> rowsByPage, {
    Map<String, FieldReview> reviews = const {},
    Map<int, OcrImageSize> sizes = const {},
  }) {
    final out = <int, List<(FieldTarget, PageBox?)>>{};
    void add(String key, String? value, {int? page, List<String> anchors = const []}) {
      if (value == null || value.trim().isEmpty) return;
      final hit = locate(rowsByPage, [...anchors, value], page: page) ?? locate(rowsByPage, anchors, page: page);
      final p = hit?.$1 ?? page;
      if (p == null) return;
      final rowId = hit == null ? null : OcrRowRef.idFor(p, hit.$2);
      final size = sizes[p];
      final box = hit == null || size == null
          ? null
          : PageQualityAssessor.rowBox(rowsByPage[p]![hit.$2], size.width, size.height);
      out.putIfAbsent(p, () => []).add((
        FieldTarget(fieldKey: key, value: value, rowId: rowId, critical: CriticalFields.isCritical(key)),
        box,
      ));
    }

    for (final MapEntry(:key, value: f) in _scalars(r).entries) {
      if (f.isMissing) continue;
      add(FieldKeys.doc(key), _text(f.value));
    }
    final labKeys = FieldKeys.labRowKeys(r.labResults.map((l) => l.value.testName));
    for (final (i, item) in r.labResults.indexed) {
      final l = item.value;
      final anchors = [l.testName];
      add(FieldKeys.lab(labKeys[i], 'value'), l.value, page: l.page, anchors: anchors);
      add(FieldKeys.lab(labKeys[i], 'unit'), l.unit, page: l.page, anchors: anchors);
      add(FieldKeys.lab(labKeys[i], 'range'), l.referenceRange, page: l.page, anchors: anchors);
    }
    final medKeys = FieldKeys.medRowKeys(r.medicines.map((m) => m.value.name));
    for (final (i, item) in r.medicines.indexed) {
      final m = item.value;
      final anchors = [m.name];
      add(FieldKeys.med(medKeys[i], 'name'), m.name, page: m.page);
      add(FieldKeys.med(medKeys[i], 'dosage'), m.dosage, page: m.page, anchors: anchors);
      add(FieldKeys.med(medKeys[i], 'frequency'), m.frequency, page: m.page, anchors: anchors);
      add(FieldKeys.med(medKeys[i], 'duration'), m.duration, page: m.page, anchors: anchors);
      add(FieldKeys.med(medKeys[i], 'route'), m.route, page: m.page, anchors: anchors);
      add(FieldKeys.med(medKeys[i], 'instructions'), m.instructions, page: m.page, anchors: anchors);
    }
    return out;
  }

  /// Scalar values sent for checking (dates are compared by the
  /// reconciliation as dates).
  static Map<String, ExtractedField<Object>> _scalars(ExtractedRecord r) => {
        'date': r.date,
        'reportDate': r.reportDate,
        'doctor': r.doctor,
        'hospital': r.hospital,
        'patientName': r.patientName,
        'patientAge': r.patientAge,
        'patientSex': r.patientSex,
        'facilityLocation': r.facilityLocation,
        'department': r.department,
        'diagnosis': r.diagnosis,
        'notes': r.notes,
        'followUpDate': r.followUpDate,
        'followUpInstructions': r.followUpInstructions,
        'testsOrdered': r.testsOrdered,
      };

  static String? _text(Object? v) => switch (v) {
        null => null,
        DateTime d =>
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
        _ => v.toString(),
      };

  /// The first row (page, index) whose text contains every [needles]
  /// (case and spacing ignored); on [page] first when given.
  static (int, int)? locate(Map<int, List<LayoutRow>> rowsByPage, List<String> needles, {int? page}) {
    final want = [for (final n in needles) if (_norm(n).isNotEmpty) _norm(n)];
    if (want.isEmpty) return null;
    final pages = [?page, ...rowsByPage.keys.where((p) => p != page).toList()..sort()];
    for (final p in pages) {
      final rows = rowsByPage[p];
      if (rows == null) continue;
      for (final (i, row) in rows.indexed) {
        final t = _norm(row.text);
        if (want.every(t.contains)) return (p, i);
      }
    }
    return null;
  }

  static String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
}
