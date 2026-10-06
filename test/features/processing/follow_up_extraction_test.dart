import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/follow_up.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';

// Synthetic text only (fictional patient, doctor and clinic).

ExtractedRecord run(String text) {
  final c = const DocumentClassifier().classify(text);
  return const RuleBasedMedicalExtractor().extractRecord(text, c);
}

/// What the app saves for a document read from [text].
FollowUpInfo followUpOf(String text) {
  final r = run(text);
  return classifyFollowUp(date: r.followUpDate.value, instructions: r.followUpInstructions.value);
}

const _rx = '''
Test Clinic
Dr. Test Kumar
Date: 15/09/2026
Patient: Test Person
Rx
Tab Testamol 500 mg 1-0-1 x 5 days
''';

void main() {
  group('rule extractor: follow-up classification', () {
    test('exact next-visit date', () {
      final r = run('${_rx}Next visit: 10 October 2026\n');
      expect(r.followUpDate.value, DateTime(2026, 10, 10));
      expect(followUpOf('${_rx}Next visit: 10 October 2026\n').kind, FollowUpKind.exactDate);
    });

    test('"Review after 4 weeks": interval, no date invented', () {
      final r = run('${_rx}Review after 4 weeks\n');
      expect(r.followUpDate.isMissing, isTrue, reason: 'never the document date');
      final info = followUpOf('${_rx}Review after 4 weeks\n');
      expect(info.kind, FollowUpKind.interval);
      expect(info.intervalValue, 4);
      expect(info.intervalUnit, FollowUpIntervalUnit.weeks);
    });

    test('"after 2 weeks" and "review in 1 month": intervals', () {
      expect(followUpOf('${_rx}Review after 2 weeks\n').intervalText, '2 weeks');
      final month = followUpOf('${_rx}Review in 1 month\n');
      expect(month.kind, FollowUpKind.interval);
      expect(month.intervalText, '1 month');
    });

    for (final line in ['Return if symptoms worsen', 'Come back as needed', 'SOS review']) {
      test('"$line": conditional, no date and no interval', () {
        final r = run('$_rx$line\n');
        expect(r.followUpInstructions.value, line);
        expect(r.followUpDate.isMissing, isTrue);
        expect(r.medicines.map((m) => m.value.name), isNot(contains(line)));
        final info = followUpOf('$_rx$line\n');
        expect(info.kind, FollowUpKind.conditional);
        expect(info.hasInterval, isFalse);
      });
    }

    for (final line in ['No follow-up required', 'No further review']) {
      test('"$line": none', () {
        expect(run('$_rx$line\n').followUpInstructions.value, line);
        expect(followUpOf('$_rx$line\n').kind, FollowUpKind.none);
      });
    }

    test('nothing about a follow-up: not specified', () {
      expect(followUpOf(_rx).kind, isNull);
    });
  });

  group('classifyFollowUp', () {
    test('a written date is exact', () {
      expect(classifyFollowUp(date: DateTime(2026, 10, 10)).kind, FollowUpKind.exactDate);
    });

    test('intervals in several forms', () {
      for (final (text, n, unit) in [
        ('Review after 4 weeks', 4, FollowUpIntervalUnit.weeks),
        ('after 2 weeks', 2, FollowUpIntervalUnit.weeks),
        ('review in 1 month', 1, FollowUpIntervalUnit.months),
        ('Review after 10 days', 10, FollowUpIntervalUnit.days),
        ('review after 2/52', 2, FollowUpIntervalUnit.weeks),
        ('Review after 2 weeks or earlier if needed', 2, FollowUpIntervalUnit.weeks),
      ]) {
        final info = classifyFollowUp(instructions: text);
        expect(info.kind, FollowUpKind.interval, reason: text);
        expect((info.intervalValue, info.intervalUnit), (n, unit), reason: text);
      }
    });

    test('conditional, none and uncertain', () {
      expect(classifyFollowUp(instructions: 'Return if symptoms worsen').kind, FollowUpKind.conditional);
      expect(classifyFollowUp(instructions: 'Come back as needed').kind, FollowUpKind.conditional);
      expect(classifyFollowUp(instructions: 'SOS review').kind, FollowUpKind.conditional);
      expect(classifyFollowUp(instructions: 'No follow-up required').kind, FollowUpKind.none);
      expect(classifyFollowUp(instructions: 'No further review').kind, FollowUpKind.none);
      expect(classifyFollowUp(instructions: 'Review with reports').kind, FollowUpKind.uncertain);
      expect(classifyFollowUp(instructions: 'Review after 1 week if fever persists').kind, FollowUpKind.uncertain);
      expect(classifyFollowUp(instructions: 'after 2 weeks or 1 month').kind, FollowUpKind.uncertain);
      expect(classifyFollowUp().kind, isNull);
      expect(classifyFollowUp(instructions: '  ').kind, isNull);
    });

    test('suggested date: interval from the document date only', () {
      final info = classifyFollowUp(instructions: 'Review after 4 weeks');
      expect(suggestedFollowUpDate(info, DateTime(2026, 9, 15)), DateTime(2026, 10, 13));
      expect(suggestedFollowUpDate(info, null), isNull, reason: 'no document date: no suggestion');
      expect(intervalSentence(info), 'Review after 4 weeks');
      expect(suggestionBasis(info, DateTime(2026, 9, 15)), 'Based on 4 weeks after 15 September 2026');
    });
  });
}
