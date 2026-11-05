import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/features/documents/data/identifier_redaction_job.dart';

/// Stored text from before identifier removal handled dots inside a value
/// is cleaned at start; clean text is never rewritten. Synthetic data only.
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<int> insertDoc(String ref, String? text) => db.customInsert(
        'INSERT INTO documents (document_type, title, file_path, file_kind, created_at, extracted_text) '
        'VALUES (?, ?, ?, ?, ?, ?)',
        variables: [
          Variable.withString('labReport'),
          Variable.withString('Synthetic'),
          Variable.withString(ref),
          Variable.withString('pdf'),
          Variable.withDateTime(DateTime(2026, 1, 1)),
          Variable<String>(text),
        ],
      );

  Future<String?> textOf(int id) async => (await db
          .customSelect('SELECT extracted_text AS t FROM documents WHERE id = ?', variables: [Variable.withInt(id)])
          .getSingle())
      .read<String?>('t');

  test('a leaked identifier tail is removed; other text and clean rows untouched; second run changes nothing',
      () async {
    final leaked = await insertDoc('a', 'UHID/MR No : [removed].0042001234\nCREATININE 0.66 mg/dL 0.5-1');
    final whole = await insertDoc('b', 'UHID/MR No : SYN1.0042001234\nHb 13.2 g/dL');
    final clean = await insertDoc('c', 'UHID: [removed]\nSODIUM 141 mmol/L');
    final empty = await insertDoc('d', null);

    expect(await redactStoredHospitalIdentifiers(db), 2);
    expect(await textOf(leaked), 'UHID/MR No : [removed]\nCREATININE 0.66 mg/dL 0.5-1');
    expect(await textOf(whole), 'UHID/MR No : [removed]\nHb 13.2 g/dL');
    expect(await textOf(clean), 'UHID: [removed]\nSODIUM 141 mmol/L');
    expect(await textOf(empty), isNull);

    expect(await redactStoredHospitalIdentifiers(db), 0);
  });
}
