import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/processing/domain/instruction_reading.dart';

/// The reading's test matrix on synthetic replies (as the backend returns
/// them after cleaning): typed and handwritten prescriptions, a discharge
/// summary, a lab report, follow-up date kinds, an unlabelled "(6)" and a
/// 14-page document read in batches. Synthetic data only.

Map<String, Object?> _reply({
  List<Map<String, Object?>> medicines = const [],
  Map<String, Object?>? followUp,
}) =>
    {
      'medicines': medicines,
      'follow_up': followUp ?? {'required': 'NOT_MENTIONED'},
      'instructions': const [],
      'return_precautions': const [],
    };

Map<String, Object?> _m(String name,
        {String state = 'FOUND',
        bool handwritten = false,
        String? strength,
        String? dose,
        String? frequency,
        String? duration,
        String context = 'new',
        int page = 1,
        bool review = false,
        String? reason}) =>
    {
      'state': state,
      'name': name,
      'strength': strength,
      'dose': dose,
      'frequency': frequency,
      'duration': duration,
      'context': context,
      'handwritten': handwritten,
      'page': page,
      'evidence': '$name ${frequency ?? ''}',
      'needs_review': review,
      'review_reason': reason,
    };

DocumentFinding _followUp(List<DocumentFinding> all) => all.singleWhere((f) => f.kind == FindingKind.followUp);

void main() {
  test('typed prescription: printed names found, strength and dose kept apart, nothing to confirm one by one', () {
    final all = findingsFromReply(_reply(medicines: [
      _m('Synthocillin', strength: '500 mg', dose: '1 tablet', frequency: '1-0-1', duration: '5 days'),
    ]));
    final m = all.first;
    expect((m.state, m.handwritten, m.strength, m.dose, m.duration), (FindingState.found, false, '500 mg', '1 tablet', '5 days'));
    expect(m.unverified, isFalse);
  });

  test('handwritten prescription: never "found", always unverified and flagged', () {
    final all = findingsFromReply(_reply(medicines: [_m('Synthozol', handwritten: true, frequency: '0-0-1')]));
    final m = all.first;
    expect((m.state, m.handwritten, m.needsReview, m.reviewReason, m.unverified),
        (FindingState.unclear, true, true, ReviewReason.ambiguous, true));
  });

  test('discharge summary: past medicines stay historical; a relative follow-up keeps its timing and no date', () {
    final all = findingsFromReply(_reply(
      medicines: [
        _m('Oldamine', context: 'historical'),
        _m('Stoppamine', context: 'discontinued'),
        _m('Synthocillin', frequency: '1-0-1'),
      ],
      followUp: {
        'required': 'FOUND',
        'date_kind': 'relative',
        'date': '2026-12-01',
        'timing': 'after 7 days',
        'department': 'Cardiology',
        'hospital': 'Synth Clinic',
        'evidence': 'Review in Cardiology after 7 days',
        'page': 2,
      },
    ));
    expect(all.where((f) => f.kind == FindingKind.medicine).map((f) => f.context),
        [MedicineContext.historical, MedicineContext.discontinued, MedicineContext.newlyPrescribed]);
    final f = _followUp(all);
    expect((f.followUpDateKind, f.followUpDate, f.timing, f.hospital, f.page),
        (FollowUpDateKind.relative, null, 'after 7 days', 'Synth Clinic', 2));
  });

  test('lab report: no medicines and "Not mentioned" follow-up (never "not needed")', () {
    final all = mergeInstructionBatches([(0, _reply())]);
    expect(all.where((f) => f.kind == FindingKind.medicine), isEmpty);
    final f = _followUp(all);
    expect((f.state, f.followUpDateKind, f.followUpDate), (FindingState.notMentioned, null, null));
  });

  test('follow-up date kinds: explicit date, invalid date, no date, unreadable', () {
    DocumentFinding read(Map<String, Object?> fu) =>
        _followUp(findingsFromReply(_reply(followUp: {'required': 'FOUND', 'evidence': 'Review', ...fu})));
    final explicit = read({'date_kind': 'explicit', 'date': '2026-12-01', 'timing': '01/12/2026'});
    expect((explicit.followUpDateKind, explicit.followUpDate), (FollowUpDateKind.explicit, DateTime(2026, 12, 1)));
    // A claimed written date that is not a real date is never guessed.
    final bad = read({'date_kind': 'explicit', 'date': '2026-02-31'});
    expect((bad.followUpDateKind, bad.followUpDate), (FollowUpDateKind.unclear, null));
    expect(read({'date_kind': 'none'}).followUpDateKind, FollowUpDateKind.none);
    expect(read({'date_kind': 'relative'}).followUpDateKind, FollowUpDateKind.unclear, reason: 'relative without timing');
    expect(read({}).followUpDateKind, FollowUpDateKind.unclear);
  });

  test('an unlabelled "(6)" stays out of the duration and is flagged', () {
    // The backend leaves duration null and flags it; the app keeps it so.
    final all = findingsFromReply(_reply(medicines: [
      {
        ..._m('Synthomed', frequency: '1-0-1', review: true, reason: 'ambiguous'),
        'evidence': 'Synthomed 1-0-1 (6) AF',
      },
    ]));
    final m = all.first;
    expect((m.duration, m.needsReview, m.reviewReason, m.evidenceText),
        (null, true, ReviewReason.ambiguous, 'Synthomed 1-0-1 (6) AF'));
  });

  test('14 pages in 3 batches: pages shifted, the same medicine read differently is flagged as a conflict', () {
    expect(readingBatches(14), [(0, 6), (6, 6), (12, 2)]);
    final all = mergeInstructionBatches([
      (0, _reply(medicines: [_m('Synthocillin', dose: '1 tablet', frequency: '1-0-1', page: 3)])),
      (6, _reply(medicines: [_m('Synthozol', frequency: '0-0-1', page: 2)])),
      (12, _reply(medicines: [_m('Synthocillin', dose: '1 tablet', frequency: '0-0-1', page: 1)])),
    ]);
    final meds = all.where((f) => f.kind == FindingKind.medicine).toList();
    expect(meds.map((m) => (m.name, m.page)), [('Synthocillin', 3), ('Synthozol', 8), ('Synthocillin', 13)]);
    expect(meds.where((m) => m.name == 'Synthocillin').every((m) => m.reviewReason == ReviewReason.conflict), isTrue);
    expect(meds.singleWhere((m) => m.name == 'Synthozol').needsReview, isFalse);
  });
}
