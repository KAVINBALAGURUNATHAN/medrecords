import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/schedule_suggestions.dart';

List<String> times(String? f, {String? dosage}) =>
    suggestSchedule(f, dosage: dosage).times.map((t) => t.format()).toList();

void main() {
  group('frequency -> suggested times', () {
    test('abbreviations', () {
      expect(times('OD'), ['08:00']);
      expect(times('BD'), ['08:00', '21:00']);
      expect(times('B.D.'), ['08:00', '21:00']);
      expect(times('twice a day'), ['08:00', '21:00']);
      expect(times('TDS'), ['08:00', '14:00', '21:00']);
      expect(times('tid'), ['08:00', '14:00', '21:00']);
      expect(times('QID'), ['08:00', '12:00', '16:00', '20:00']);
      expect(times('HS'), ['21:00']);
      expect(times('once daily at night'), ['21:00']);
      expect(times('daily'), ['08:00']);
      expect(times('morning and evening'), ['08:00', '18:00']);
    });

    test('dose patterns', () {
      expect(times('1-0-1'), ['08:00', '21:00']);
      expect(times('1-1-1'), ['08:00', '14:00', '21:00']);
      expect(times('0-0-1'), ['21:00']);
      expect(times('1-0-0'), ['08:00']);
      expect(times('½-0-1'), ['08:00', '21:00']);
      expect(times('1-1-1-1'), ['08:00', '14:00', '18:00', '21:00']);
      // Written in the dosage column instead.
      expect(times(null, dosage: '1-0-1 after food'), ['08:00', '21:00']);
    });

    test('SOS / PRN: as needed, no times', () {
      for (final f in ['SOS', 's.o.s', 'PRN', 'as needed', 'when required for pain']) {
        final s = suggestSchedule(f);
        expect(s.asNeeded, isTrue, reason: f);
        expect(s.times, isEmpty, reason: f);
      }
    });

    test('unknown or not daily: no suggestion', () {
      for (final f in [null, '', 'as directed', 'weekly', 'once a week', 'alternate days', 'every 8 hours', 'once or twice daily', '0-0-0']) {
        final s = suggestSchedule(f);
        expect(s.hasSuggestion, isFalse, reason: '$f');
        expect(s.times, isEmpty);
      }
    });

    test('basis is the text as written', () {
      expect(suggestSchedule('1-0-1').basis, '1-0-1');
    });
  });

  group('duration -> end date', () {
    final start = DateTime(2025, 5, 16);
    test('periods count from the prescription date', () {
      expect(suggestEndDate('x 5 days', start), DateTime(2025, 5, 20));
      expect(suggestEndDate('5 days', start), DateTime(2025, 5, 20));
      expect(suggestEndDate('for 2 weeks', start), DateTime(2025, 5, 29));
      expect(suggestEndDate('30d', start), DateTime(2025, 6, 14));
      expect(suggestEndDate('3 months', start), DateTime(2025, 8, 15));
      expect(suggestEndDate('one week', start), DateTime(2025, 5, 22));
      expect(suggestEndDate('1/52', start), DateTime(2025, 5, 22));
    });

    test('unknown -> no end date', () {
      expect(suggestEndDate(null, start), isNull);
      expect(suggestEndDate('continue', start), isNull);
      expect(suggestEndDate('till next visit', start), isNull);
      expect(suggestEndDate('5 days then 3 days', start), isNull);
      expect(suggestEndDate('5 days', null), isNull, reason: 'no prescription date');
    });
  });

  group('follow-up suggestion', () {
    final doc = DateTime(2025, 5, 16);
    test('from written instructions', () {
      expect(suggestFollowUpDate('Review after 2 weeks', doc), DateTime(2025, 5, 30));
      expect(suggestFollowUpDate('4 wks', doc), DateTime(2025, 6, 13));
      expect(suggestFollowUpDate('review after 1 month with reports', doc), DateTime(2025, 6, 16));
      expect(suggestFollowUpDate('review after 2/52', doc), DateTime(2025, 5, 30));
    });

    test('nothing when unclear or undated', () {
      expect(suggestFollowUpDate('review with reports', doc), isNull);
      expect(suggestFollowUpDate('review after 2 weeks', null), isNull);
    });

    test('reminder defaults', () {
      expect(reminderDayBefore(DateTime(2025, 6, 1)), DateTime(2025, 5, 31, 9));
      expect(monthsLaterAtNine(DateTime(2025, 1, 31, 15), 1), DateTime(2025, 2, 28, 9));
    });
  });

  test('DoseTime list round trip', () {
    expect(DoseTime.formatList(DoseTime.parseList('21:00, 8:00,08:00,bad')), '08:00,21:00');
  });
}
