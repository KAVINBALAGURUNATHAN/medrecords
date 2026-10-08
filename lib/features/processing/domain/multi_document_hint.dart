import 'document_classifier.dart';
import 'rule_based_medical_extractor.dart';

/// True when the pages of a multi-page file look like separate documents:
/// different hospitals printed on different pages, or different document
/// headings (e.g. PRESCRIPTION and CONSULTATION RECORD) on different pages.
///
/// Only a hint for the user (nothing is split); [pageStartLines] are the
/// 1-based lines where each page starts (see joinPages).
bool looksLikeSeveralDocuments(String text, List<int> pageStartLines) {
  if (pageStartLines.length < 2) return false;
  int pageOf(int line) {
    var page = 1;
    for (final (i, start) in pageStartLines.indexed) {
      if (start <= line) page = i + 1;
    }
    return page;
  }

  final headingPages = {
    for (final (i, _) in DocumentClassifier.documentHeadingsIn(text)) pageOf(i + 1),
  };
  if (headingPages.length > 1) return true;

  final printed = RuleBasedMedicalExtractor.printedHospitals(text, pageStartLines);
  if (RuleBasedMedicalExtractor.distinctHospitals(printed) < 2) return false;
  return {for (final p in printed) p.page}.length > 1;
}
