import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/appointments/domain/appointment_date_origin.dart';
import 'package:medrecords/features/appointments/domain/appointment_prefill.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/follow_up.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/l10n/l10n.dart';

// Where an appointment's date came from, kept apart from the linked
// record. Synthetic data only.

final _en = lookupAppLocalizations(AppLanguages.english);
final _ta = lookupAppLocalizations(AppLanguages.tamil);

MedicalDocument _rx({DateTime? documentDate, DateTime? followUpDate, String? instructions}) => MedicalDocument(
      id: 7,
      type: DocumentType.prescription,
      title: 'Prescription',
      fileRef: '7.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 1),
      documentDate: documentDate,
      followUpDate: followUpDate,
      followUpInstructions: instructions,
    );

Appointment _appt({AppointmentDateOrigin? origin, int? sourceDocumentId = 7, String? label = 'Prescription — date not specified'}) =>
    Appointment(
      id: 1,
      date: DateTime(2026, 10, 15),
      sourceDocumentId: sourceDocumentId,
      sourceDocumentLabel: label,
      dateOrigin: origin,
      createdAt: DateTime(2026, 10, 1),
      updatedAt: DateTime(2026, 10, 1),
    );

void main() {
  setUpAll(initAppDateFormatting);

  group('deriveAppointmentDateOrigin', () {
    const interval = FollowUpInfo(kind: FollowUpKind.interval, intervalValue: 4, intervalUnit: FollowUpIntervalUnit.weeks);

    test('the written next-visit date: from the document', () {
      expect(
        deriveAppointmentDateOrigin(date: DateTime(2026, 10, 10), followUpDate: DateTime(2026, 10, 10)),
        AppointmentDateOrigin.documentExact,
      );
    });

    test('the date suggested from "review after 4 weeks", unchanged: suggested', () {
      expect(
        deriveAppointmentDateOrigin(date: DateTime(2026, 10, 13), info: interval, documentDate: DateTime(2026, 9, 15)),
        AppointmentDateOrigin.documentSuggested,
      );
    });

    test('any other date: chosen by the user', () {
      // The reported case: nothing written, the user picked 15 Oct.
      expect(deriveAppointmentDateOrigin(date: DateTime(2026, 10, 15)), AppointmentDateOrigin.user);
      expect(
        deriveAppointmentDateOrigin(date: DateTime(2026, 10, 12), followUpDate: DateTime(2026, 10, 10)),
        AppointmentDateOrigin.user,
      );
      expect(
        deriveAppointmentDateOrigin(date: DateTime(2026, 10, 14), info: interval, documentDate: DateTime(2026, 9, 15)),
        AppointmentDateOrigin.user,
      );
      // No document date: no suggestion could have been made.
      expect(deriveAppointmentDateOrigin(date: DateTime(2026, 10, 13), info: interval), AppointmentDateOrigin.user);
    });

    test('stored values round-trip', () {
      for (final o in AppointmentDateOrigin.values) {
        expect(AppointmentDateOrigin.fromDb(o.dbValue), o);
      }
      expect(AppointmentDateOrigin.fromDb(null), isNull);
      expect(AppointmentDateOrigin.fromDb('other'), isNull);
    });
  });

  group('prefill origin', () {
    test('a written date: from the document', () {
      setCurrentLocale(AppLanguages.english);
      final p = appointmentPrefillFrom(_rx(documentDate: DateTime(2026, 9, 15), followUpDate: DateTime(2030, 3, 12)));
      expect(p.dateOrigin, AppointmentDateOrigin.documentExact);
    });

    test('an interval: suggested', () {
      final p = appointmentPrefillFrom(_rx(documentDate: DateTime(2026, 9, 15), instructions: 'Review after 4 weeks'));
      expect(p.dateOrigin, AppointmentDateOrigin.documentSuggested);
      expect(suggestionBasisOf(_rx(instructions: 'Review after 4 weeks')), 'Review after 4 weeks');
    });

    test('nothing written: no date and no origin (the user picks one)', () {
      final p = appointmentPrefillFrom(_rx());
      expect(p.date, isNull);
      expect(p.dateOrigin, isNull);
      expect(suggestionBasisOf(_rx()), isNull);
    });
  });

  group('wording', () {
    test('English: linked record and date origin, never "From:" alone', () {
      expect(linkedRecordLine('Prescription — date not specified', l10n: _en), 'Linked record: Prescription — date not specified');
      expect(dateOriginLine(AppointmentDateOrigin.documentExact, l10n: _en), 'Date from the document');
      expect(
        dateOriginLine(AppointmentDateOrigin.documentSuggested, basis: 'Review after 4 weeks', l10n: _en),
        'Suggested from “Review after 4 weeks”',
      );
      expect(dateOriginLine(AppointmentDateOrigin.documentSuggested, l10n: _en), 'Date suggested from the document’s follow-up');
      expect(dateOriginLine(AppointmentDateOrigin.user, l10n: _en), 'Date chosen by you');
      expect(dateOriginLine(null, l10n: _en), isNull, reason: 'not known: nothing is guessed');
    });

    test('Tamil', () {
      expect(linkedRecordLine('மருந்துச் சீட்டு', l10n: _ta), 'இணைக்கப்பட்ட பதிவு: மருந்துச் சீட்டு');
      expect(dateOriginLine(AppointmentDateOrigin.documentExact, l10n: _ta), 'ஆவணத்தில் எழுதப்பட்ட தேதி');
      expect(
        dateOriginLine(AppointmentDateOrigin.documentSuggested, basis: '4 வாரங்களுக்குப் பிறகு', l10n: _ta),
        '“4 வாரங்களுக்குப் பிறகு” என்பதிலிருந்து பரிந்துரைக்கப்பட்ட தேதி',
      );
      expect(dateOriginLine(AppointmentDateOrigin.user, l10n: _ta), 'நீங்கள் தேர்ந்தெடுத்த தேதி');
    });

    test('list lines: linked record then origin; nothing without a linked record', () {
      expect(appointmentSourceLines(_appt(origin: AppointmentDateOrigin.user), l10n: _en), [
        'Linked record: Prescription — date not specified',
        'Date chosen by you',
      ]);
      expect(appointmentSourceLines(_appt(), l10n: _en), ['Linked record: Prescription — date not specified']);
      expect(appointmentSourceLines(_appt(sourceDocumentId: null, label: null, origin: AppointmentDateOrigin.user), l10n: _en),
          isEmpty);
      expect(appointmentSourceLines(_appt(origin: AppointmentDateOrigin.documentExact), l10n: _ta), [
        'இணைக்கப்பட்ட பதிவு: Prescription — date not specified',
        'ஆவணத்தில் எழுதப்பட்ட தேதி',
      ]);
    });
  });
}
