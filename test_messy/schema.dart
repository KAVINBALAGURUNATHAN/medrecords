// TESTING/DEBUGGING ONLY: "Messy Document Test Mode".
//
// Ground-truth format for synthetic messy medical documents. The corpus is
// written from what is actually in each document's text, independently of
// how the extractor works, so the report measures the extractor honestly.
//
// All people, clinics and values are fictional.

import 'package:medrecords/features/documents/domain/document_type.dart';

/// What a correct extractor should do for one field.
class Expect {
  /// Clearly written in the document: must be extracted with this value.
  /// Being flagged UNCERTAIN instead of FOUND is acceptable (over-cautious).
  const Expect.found(String this.value) : kind = ExpectKind.found;

  /// Not in the document at all: must be MISSING (null). Anything else is
  /// a hallucinated/invented value.
  const Expect.missing() : value = null, kind = ExpectKind.missing;

  /// Present but unreliable (garbled OCR, ambiguous date): must be flagged
  /// UNCERTAIN. [value] is the text as written/read, if any. FOUND here is
  /// "false certainty"; MISSING is a safe miss.
  const Expect.uncertain([this.value]) : kind = ExpectKind.uncertain;

  /// The field is not scored for this document.
  const Expect.ignore() : value = null, kind = ExpectKind.ignore;

  final String? value;
  final ExpectKind kind;
}

enum ExpectKind { found, missing, uncertain, ignore }

class ExpectedMedicine {
  const ExpectedMedicine({
    required this.nameKey,
    this.dosage = const Expect.ignore(),
    this.frequency = const Expect.ignore(),
    this.duration = const Expect.ignore(),
    this.instructions = const Expect.ignore(),
    this.uncertain = false,
  });

  /// Lower-case word that must appear in the extracted medicine name,
  /// e.g. "metformin". Used to match extracted rows to expected rows.
  final String nameKey;
  final Expect dosage;

  /// e.g. "1-0-1", "BD", "twice daily" (compared loosely, see harness).
  final Expect frequency;
  final Expect duration;
  final Expect instructions;

  /// True when the medicine line itself is garbled and should be flagged.
  final bool uncertain;
}

class ExpectedLab {
  const ExpectedLab({required this.nameKey, required this.value, this.unit, this.range, this.uncertain = false});

  final String nameKey;
  final String value;
  final String? unit;
  final String? range;
  final bool uncertain;
}

class MessyDoc {
  const MessyDoc({
    required this.id,
    required this.description,
    required this.categories,
    required this.text,
    required this.expectedType,
    this.typeClear = true,
    this.fromOcr = false,
    this.doctor = const Expect.ignore(),
    this.hospital = const Expect.ignore(),
    this.patient = const Expect.ignore(),
    this.date = const Expect.ignore(),
    this.diagnosis = const Expect.ignore(),
    this.followUp = const Expect.ignore(),
    this.followUpTime = const Expect.ignore(),
    this.medicines,
    this.labResults,
  });

  final String id;
  final String description;

  /// Scenario numbers from the test plan (1-10) this document covers.
  final List<int> categories;

  /// Raw text exactly as the extractor receives it (PDF text layer or
  /// simulated OCR output). Pages separated by a blank line.
  final String text;

  /// The true document type.
  final DocumentType expectedType;

  /// False when the text gives too little evidence for any type: the
  /// correct output is then "Other / Needs review".
  final bool typeClear;

  /// Simulated OCR output (scanned/photographed).
  final bool fromOcr;

  final Expect doctor;
  final Expect hospital;
  final Expect patient;

  /// Medical/document date as ISO yyyy-mm-dd for found/uncertain.
  final Expect date;
  final Expect diagnosis;

  /// Follow-up date (ISO) or interval text such as "4 wks".
  final Expect followUp;

  /// Time of the next visit as "HH:mm" (24-hour).
  final Expect followUpTime;

  /// null = not scored. Empty list = document has no medicines (any
  /// extracted medicine is hallucinated).
  final List<ExpectedMedicine>? medicines;
  final List<ExpectedLab>? labResults;
}
