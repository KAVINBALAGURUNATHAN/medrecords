import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/record_checks.dart';

// Date consistency checks. Synthetic text only (fictional patient, doctor
// and clinic). The checks only ever make a date UNCERTAIN; they never
// change it.

ExtractedRecord run(String text) {
  final c = const DocumentClassifier().classify(text);
  return const RuleBasedMedicalExtractor().extractRecord(text, c);
}

final _now = DateTime(2026, 10, 8, 15, 30);

ExtractedRecord check(
  DocumentType type, {
  DateTime? date,
  DateTime? report,
  DateTime? followUp,
  String source = '',
}) =>
    RecordChecks.apply(
      ExtractedRecord(
        type: ExtractedField.found(type),
        date: ExtractedField.of(date),
        reportDate: ExtractedField.of(report),
        followUpDate: ExtractedField.of(followUp),
      ),
      source,
      now: _now,
    );

String rx(String dateLine, {String extra = ''}) => '''
Test Clinic
Dr. Test Kumar
$dateLine
Patient: Test Person
Rx
Tab Testamol 500 mg 1-0-1 x 5 days
$extra''';

void main() {
  group('1. document date after today', () {
    test('a prescription dated tomorrow is accepted (one day of slack)', () {
      final r = check(DocumentType.prescription, date: DateTime(2026, 10, 9));
      expect(r.date.isFound, isTrue);
    });

    test('a prescription dated 2 days ahead is UNCERTAIN, the date is kept', () {
      final r = check(DocumentType.prescription, date: DateTime(2026, 10, 10));
      expect(r.date.isUncertain, isTrue);
      expect(r.date.value, DateTime(2026, 10, 10));
      expect(r.date.reason, RecordChecks.futureDateReason);
      expect(r.date.reason, startsWith('This date is after today'));
    });

    test('lab report, scan, bill and discharge summary dated in the future', () {
      for (final t in [DocumentType.labReport, DocumentType.scan, DocumentType.invoice, DocumentType.dischargeSummary]) {
        expect(check(t, date: DateTime(2026, 11, 1)).date.isUncertain, isTrue, reason: '$t');
      }
    });

    test('an appointment slip may be dated in the future', () {
      final r = check(DocumentType.appointment, date: DateTime(2026, 12, 1));
      expect(r.date.isFound, isTrue);
    });

    test('today is fine', () {
      expect(check(DocumentType.prescription, date: DateTime(2026, 10, 8)).date.isFound, isTrue);
    });
  });

  group('2. early dates and two-digit years', () {
    test('a date before 1950 is UNCERTAIN', () {
      final r = check(DocumentType.prescription, date: DateTime(1948, 3, 2));
      expect(r.date.isUncertain, isTrue);
      expect(r.date.reason, RecordChecks.earlyDateReason);
      expect(check(DocumentType.prescription, date: DateTime(1950, 1, 1)).date.isFound, isTrue);
    });

    test('"18/3/24" reads as 18 March 2024, "18/11/22" as 18 November 2022', () {
      expect(run(rx('Date: 18/3/24')).date.value, DateTime(2024, 3, 18));
      expect(run(rx('Date: 18/3/24')).date.isFound, isTrue);
      expect(run(rx('Date: 18/11/22')).date.value, DateTime(2022, 11, 18));
      expect(run(rx('Date: 14-Mar-24')).date.value, DateTime(2024, 3, 14));
    });

    test('a two-digit year that reads as a future year is UNCERTAIN', () {
      final r = run(rx('Date: 18/3/85'));
      expect(r.date.value, DateTime(2085, 3, 18), reason: 'the value is never changed');
      expect(r.date.isUncertain, isTrue);
      expect(r.date.reason, RecordChecks.twoDigitFutureYearReason);
      final named = run(rx('Date: 14-Mar-85'));
      expect(named.date.reason, RecordChecks.twoDigitFutureYearReason);
    });

    test('a four-digit future year gets the general reason', () {
      final r = run(rx('Date: 18/03/2085'));
      expect(r.date.isUncertain, isTrue);
      expect(r.date.reason, RecordChecks.futureDateReason);
    });

    test('a two-digit-year follow-up far in the future is UNCERTAIN', () {
      final r = run(rx('Date: 18/3/24', extra: 'Next visit: 20/4/85\n'));
      expect(r.followUpDate.value, DateTime(2085, 4, 20));
      expect(r.followUpDate.isUncertain, isTrue);
    });
  });

  group('3. report date', () {
    test('report a few days after collection is fine', () {
      final r = check(DocumentType.labReport, date: DateTime(2026, 9, 1), report: DateTime(2026, 9, 3));
      expect(r.reportDate.isFound, isTrue);
    });

    test('report before the collection date is UNCERTAIN', () {
      final r = check(DocumentType.labReport, date: DateTime(2026, 9, 10), report: DateTime(2026, 9, 3));
      expect(r.reportDate.isUncertain, isTrue);
      expect(r.reportDate.value, DateTime(2026, 9, 3));
      expect(r.reportDate.reason, RecordChecks.reportBeforeReason);
      expect(r.date.isFound, isTrue, reason: 'only the report date is flagged');
    });

    test('report more than 90 days after collection is UNCERTAIN', () {
      expect(
        check(DocumentType.labReport, date: DateTime(2026, 1, 1), report: DateTime(2026, 4, 1)).reportDate.isFound,
        isTrue,
        reason: '90 days',
      );
      final r = check(DocumentType.labReport, date: DateTime(2026, 1, 1), report: DateTime(2026, 4, 2));
      expect(r.reportDate.reason, RecordChecks.reportLateReason);
    });

    test('rule extractor: "Reported" before "Collected"', () {
      final r = run('''
Test Diagnostics
LABORATORY REPORT
Patient: Test Person
Collected : 14/Mar/2026
Reported : 12/Mar/2026
Haemoglobin 13.5 g/dL 12.0 - 15.0
''');
      expect(r.date.value, DateTime(2026, 3, 14));
      expect(r.reportDate.value, DateTime(2026, 3, 12));
      expect(r.reportDate.isUncertain, isTrue);
    });
  });

  group('4. several different document dates', () {
    const multiVisit = '''
Test Clinic
Dr. Test Kumar
Date: 23/03/2022
Patient: Test Person
Rx
Tab Testamol 500 mg 1-0-1 x 5 days
--- page 2 ---
Test Clinic
Date: 14/06/2024
Rx
Tab Testamol 650 mg 1-0-1 x 3 days
''';

    test('two labelled visit dates: document date UNCERTAIN, both listed', () {
      final r = run(multiVisit);
      expect(r.date.value, DateTime(2022, 3, 23), reason: 'the value is kept');
      expect(r.date.isUncertain, isTrue);
      expect(r.date.reason, 'Several different dates are written in this document (23 Mar 2022, 14 Jun 2024). '
          'Check which one is the document date.');
    });

    test('the same date printed on every page is fine', () {
      final r = run(rx('Date: 15/09/2026', extra: '--- page 2 ---\nDate: 15/09/2026\n'));
      expect(r.date.isFound, isTrue);
    });

    test('a birth date, report date or next-visit date is not a second visit date', () {
      final r = run(rx('Date: 15/09/2026',
          extra: 'Date of Birth: 01/02/1980\nNext visit date: 20/10/2026\nReport date: 16/09/2026\n'));
      expect(r.date.isFound, isTrue);
    });

    test('lists at most 3 dates', () {
      final reason = RecordChecks.severalDatesReason(
          [DateTime(2022, 1, 1), DateTime(2023, 1, 1), DateTime(2024, 1, 1), DateTime(2025, 1, 1)]);
      expect(reason, contains('(1 Jan 2022, 1 Jan 2023, 1 Jan 2024 and 1 more)'));
    });

    test('also for an LLM / hybrid record (the check reads the source text)', () {
      final r = RecordChecks.apply(
        ExtractedRecord(
          type: const ExtractedField.found(DocumentType.prescription),
          date: ExtractedField.found(DateTime(2024, 6, 14)),
        ),
        multiVisit,
        now: _now,
      );
      expect(r.date.isUncertain, isTrue);
    });
  });

  group('5. follow-up date', () {
    test('same day as the document date is UNCERTAIN', () {
      final r = check(DocumentType.prescription, date: DateTime(2026, 9, 1), followUp: DateTime(2026, 9, 1));
      expect(r.followUpDate.reason, RecordChecks.followUpSameDayReason);
    });

    test('an appointment slip\'s next visit is its own date: not flagged', () {
      final r = check(DocumentType.appointment, date: DateTime(2026, 11, 1), followUp: DateTime(2026, 11, 1));
      expect(r.followUpDate.isFound, isTrue);
    });

    test('more than 2 years after the document date is UNCERTAIN', () {
      expect(
        check(DocumentType.prescription, date: DateTime(2026, 9, 1), followUp: DateTime(2027, 9, 1)).followUpDate.isFound,
        isTrue,
      );
      final r = check(DocumentType.prescription, date: DateTime(2024, 9, 1), followUp: DateTime(2026, 9, 3));
      expect(r.followUpDate.reason, RecordChecks.followUpFarReason);
      expect(r.followUpDate.value, DateTime(2026, 9, 3));
    });

    test('before the document date is UNCERTAIN (existing)', () {
      final r = check(DocumentType.prescription, date: DateTime(2026, 9, 10), followUp: DateTime(2026, 9, 1));
      expect(r.followUpDate.reason, RecordChecks.followUpBeforeReason);
    });

    test('only date in the text (unlabelled document date = the review date): not same-day', () {
      final r = run('Review in Medicine OPD on 28/09/2026 with CBC report');
      expect(r.date.isUncertain, isTrue);
      expect(r.followUpDate.isFound, isTrue);
    });

    test('no document date: the follow-up is not compared', () {
      final r = check(DocumentType.prescription, followUp: DateTime(2026, 11, 1));
      expect(r.followUpDate.isFound, isTrue);
    });
  });

  group('6. ambiguous day / month', () {
    test('05/06/2026 stays UNCERTAIN with the swap reason', () {
      final r = run(rx('Date: 05/06/2026'));
      expect(r.date.isUncertain, isTrue);
      expect(r.date.reason, contains('Day and month could be swapped'));
    });

    test('an already uncertain date keeps its first reason', () {
      final r = RecordChecks.apply(
        ExtractedRecord(
          type: const ExtractedField.found(DocumentType.prescription),
          date: ExtractedField.uncertain(DateTime(2027, 5, 6), reason: 'Day and month could be swapped. Check the date.'),
        ),
        '',
        now: _now,
      );
      expect(r.date.reason, contains('swapped'));
    });
  });
}
