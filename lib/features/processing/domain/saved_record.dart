import '../../documents/domain/medical_document.dart';
import 'extracted_record.dart';

/// A saved record as an extraction (every value found as saved), for
/// checking it again: approved lab rows first, then the rows left
/// unresolved, as the review trail keys them.
ExtractedRecord savedRecordOf(MedicalDocument d) => ExtractedRecord(
      type: ExtractedField.found(d.type),
      title: ExtractedField.of(d.title),
      date: ExtractedField.of(d.documentDate),
      reportDate: ExtractedField.of(d.reportDate),
      doctor: ExtractedField.of(d.doctor),
      hospital: ExtractedField.of(d.hospital),
      facilityLocation: ExtractedField.of(d.facilityLocation),
      patientName: ExtractedField.of(d.patientName),
      patientAge: ExtractedField.of(d.patientAge),
      patientSex: ExtractedField.of(d.patientSex),
      department: ExtractedField.of(d.department),
      diagnosis: ExtractedField.of(d.diagnosis),
      notes: ExtractedField.of(d.notes),
      followUpDate: ExtractedField.of(d.followUpDate),
      followUpInstructions: ExtractedField.of(d.followUpInstructions),
      testsOrdered: ExtractedField.of(d.testsOrdered),
      labResults: [
        for (final l in d.labResults) ExtractedItem(l),
        for (final l in d.unresolvedLabResults) ExtractedItem(l),
      ],
      medicines: [for (final m in d.medicines) ExtractedItem(m)],
    );
