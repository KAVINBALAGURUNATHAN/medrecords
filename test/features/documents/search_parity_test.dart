import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_query.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';

import '../../helpers/synthetic_records.dart';

/// The search before the light list: every word must appear in the joined,
/// lowercased fields of the fully loaded record (extracted text included).
/// Kept verbatim as the reference the new search must agree with.
bool _oldMatchesText(DocumentQuery q, MedicalDocument doc) {
  final terms = q.text.toLowerCase().split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
  if (terms.isEmpty) return true;
  final haystack = [
    doc.title,
    doc.type.label,
    ?doc.doctor,
    ?doc.hospital,
    ?doc.patientName,
    ?doc.department,
    ?doc.diagnosis,
    ?doc.notes,
    ?doc.testsOrdered,
    for (final t in doc.labResults) t.testName,
    for (final m in doc.medicines) m.name,
    ?doc.imaging?.scanType,
    ?doc.imaging?.bodyPart,
    ?doc.imaging?.impression,
    ?doc.extractedText,
  ].join('\n').toLowerCase();
  return terms.every(haystack.contains);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late DriftDocumentRepository repo;

  // Text whose Dart lowercase differs from SQLite's (ASCII-only) lower().
  const edgeTexts = {
    9001: 'TEMPERATURE 300 K (KELVIN SIGN)',
    9002: 'İSTANBUL CLINIC REPORT',
    9003: 'ΑΝΑΛΥΣΗ ΑΙΜΑΤΟΣ',
    9004: 'ДАТА АНАЛИЗА',
    9005: 'பரிசோதனை RESULT ÉLEVATED',
  };

  setUpAll(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${Directory.systemTemp.path}/mr_parity_unused')));
    await insertSyntheticRecords(db, count: 300, labsPerDoc: 8, seed: 3);
    for (final MapEntry(:key, :value) in edgeTexts.entries) {
      await db.into(db.documents).insert(DocumentsCompanion.insert(
            id: Value(key),
            documentType: DocumentType.other.name,
            title: 'Edge $key',
            filePath: 'edge_$key.pdf',
            fileKind: 'pdf',
            extractedText: Value(value),
          ));
    }
  });

  tearDownAll(() => db.close());

  const queries = [
    ...syntheticQueries,
    'kelvin', 'k', '300 k', 'istanbul', 'i̇stanbul', 'clinic', //
    'ανάλυση', 'αναλυση', 'анализа',
    'ДАТА', 'élevated', 'ÉLEVATED', 'பரிசோதனை result', 'edge', 'other',
    'creatinine synthetic', 'HAEMOGLOBIN   tsh', 'dr.', 'mg', '1', 'ravi',
  ];

  test('search finds the same records, in the same order, as before', () async {
    final full = await repo.watchAll().first;
    final search = LocalDocumentSearch(repo);
    for (final text in queries) {
      final q = DocumentQuery(text: text);
      final expected = [for (final d in full) if (_oldMatchesText(q, d)) d.id];
      final actual = (await search.search(q).first).map((d) => d.id).toList();
      expect(actual, expected, reason: 'query "$text"');
    }
    // Spot check that the parity covers real hits of each kind.
    Future<int> count(String t) async => (await search.search(DocumentQuery(text: t)).first).length;
    expect(await count('ferritin'), greaterThan(0)); // extracted text only
    expect(await count('இரத்த'), greaterThan(0)); // Tamil, extracted text
    expect(await count('மருத்துவமனை'), greaterThan(0)); // Tamil hospital name
    expect(await count('metformin'), greaterThan(0)); // medicine
    expect(await count('kelvin'), 1);
  });

  test('type filters still combine with text', () async {
    final full = await repo.watchAll().first;
    final search = LocalDocumentSearch(repo);
    const q = DocumentQuery(text: 'ferritin', type: DocumentType.labReport);
    final expected = [for (final d in full) if (d.type == DocumentType.labReport && _oldMatchesText(q, d)) d.id];
    expect((await search.search(q).first).map((d) => d.id), expected);
  });

  test('extracted-text lookup in the database agrees with Dart lowercase', () async {
    final full = await repo.watchAll().first;
    for (final term in [...queries.expand((q) => q.toLowerCase().split(RegExp(r'\s+'))), 'K', 'İ']) {
      if (term.isEmpty) continue;
      final needle = term.toLowerCase();
      final expected = {
        for (final d in full)
          if (d.extractedText?.toLowerCase().contains(needle) ?? false) d.id,
      };
      expect(await repo.idsWithExtractedTextContaining(term), expected, reason: 'term "$term"');
    }
    // Found only through Dart's lowercase (Kelvin sign, Greek, Cyrillic, É).
    expect(await repo.idsWithExtractedTextContaining('300 k'), {9001});
    expect(await repo.idsWithExtractedTextContaining('αιματο'), {9003});
    expect(await repo.idsWithExtractedTextContaining('анализ'), {9004});
    expect(await repo.idsWithExtractedTextContaining('élevated'), {9005});
  });

  test('summaries leave out only the extracted text', () async {
    final full = await repo.watchAll().first;
    final light = await repo.watchSummaries().first;
    expect(light.map((d) => d.id), full.map((d) => d.id));
    expect(light.every((d) => d.extractedText == null), isTrue);
    for (final (i, d) in light.indexed) {
      final f = full[i];
      expect(d.title, f.title);
      expect(d.documentDate, f.documentDate);
      expect(d.doctor, f.doctor);
      expect(d.hospital, f.hospital);
      expect(d.patientName, f.patientName);
      expect(d.labResults.map((t) => t.testName), f.labResults.map((t) => t.testName));
      expect(d.medicines.map((m) => m.name), f.medicines.map((m) => m.name));
    }
    // The details screen still gets the whole record.
    final withText = full.firstWhere((d) => d.extractedText != null);
    expect((await repo.findById(withText.id))!.extractedText, withText.extractedText);
  });
}
