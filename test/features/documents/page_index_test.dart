import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';

/// Synthetic records only.
MedicalDocument _doc(List<DocumentPage> pages, {DocumentFileKind kind = DocumentFileKind.image}) => MedicalDocument(
      id: 1,
      type: DocumentType.labReport,
      title: 'Synthetic panel',
      fileRef: 'p1',
      fileKind: kind,
      createdAt: DateTime(2026, 1, 1),
      pages: pages,
    );

DocumentPage _page(int id, int position, {DocumentFileKind kind = DocumentFileKind.image}) =>
    DocumentPage(id: id, position: position, fileRef: 'f$id', kind: kind);

void main() {
  group('pageIndexOf: the page an extracted row was read from', () {
    test('photos in the order they were added: the page itself', () {
      final doc = _doc([_page(5, 0), _page(6, 1), _page(7, 2)]);
      expect(doc.pageIndexOf(1), 0);
      expect(doc.pageIndexOf(3), 2);
    });

    test('unknown, out of range or one file: null (opens at the first page)', () {
      final doc = _doc([_page(5, 0), _page(6, 1)]);
      expect(doc.pageIndexOf(null), isNull);
      expect(doc.pageIndexOf(0), isNull);
      expect(doc.pageIndexOf(3), isNull);
      expect(_doc(const []).pageIndexOf(1), isNull);
    });

    test('pages reordered, or a PDF among them: never a guessed page', () {
      expect(_doc([_page(6, 0), _page(5, 1)]).pageIndexOf(1), isNull);
      expect(_doc([_page(5, 0), _page(6, 1, kind: DocumentFileKind.pdf)]).pageIndexOf(2), isNull);
    });
  });
}
