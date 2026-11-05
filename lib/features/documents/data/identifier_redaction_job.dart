import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/app_logger.dart';
import '../domain/hospital_identifiers.dart';

/// Run at start: stored text saved while identifier removal stopped at a
/// dot inside the value ("UHID/MR No : [removed].0029016051") is redacted
/// again with the current rule ([redactHospitalIdentifiers]): the record's
/// extracted text and stored cloud-check replies. Only identifier values
/// change; rows already clean are not written. Idempotent. Returns how
/// many rows changed; only that count is logged.
Future<int> redactStoredHospitalIdentifiers(AppDatabase db) async {
  var changed = 0;
  for (final (table, column) in const [('documents', 'extracted_text'), ('page_verifications', 'result_json')]) {
    final rows = await db.customSelect('SELECT id, $column AS t FROM $table WHERE $column IS NOT NULL').get();
    for (final r in rows) {
      final text = r.read<String>('t');
      final redacted = redactHospitalIdentifiers(text);
      if (redacted == text) continue;
      // Only the row as it was read is changed.
      changed += await db.customUpdate(
        'UPDATE $table SET $column = ? WHERE id = ? AND $column = ?',
        variables: [Variable.withString(redacted), Variable.withInt(r.read<int>('id')), Variable.withString(text)],
        updateKind: UpdateKind.update,
      );
    }
  }
  if (changed > 0) AppLogger.event('identifier_redaction rows=$changed');
  return changed;
}
