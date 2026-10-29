import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/identity.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/appointments/data/drift_appointment_repository.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/data/drift_person_repository.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/data/drift_hospital_repository.dart';
import 'package:medrecords/features/records/data/drift_hospital_visit_repository.dart';
import 'package:medrecords/features/records/data/drift_records_browser.dart';
import 'package:medrecords/features/records/domain/hospital.dart';
import 'package:medrecords/features/records/domain/record_browse.dart';
import 'package:medrecords/features/records/domain/record_category.dart';

/// Synthetic data only. Never put real names or documents in tests.
final _fakePdf = Uint8List.fromList('%PDF-1.4 fake test document'.codeUnits);

void main() {
  late Directory tmp;
  late AppDatabase db;
  late DriftDocumentRepository documents;
  late DriftAppointmentRepository appointments;
  late DriftPersonRepository people;
  late DriftHospitalRepository hospitals;
  late DriftHospitalVisitRepository visits;
  late DriftRecordsBrowser browser;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('medrecords_records');
    db = AppDatabase(NativeDatabase.memory());
    documents = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${tmp.path}/store')));
    appointments = DriftAppointmentRepository(db);
    people = DriftPersonRepository(db);
    hospitals = DriftHospitalRepository(db);
    visits = DriftHospitalVisitRepository(db, documents, appointments);
    browser = DriftRecordsBrowser(db);
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  var n = 0;
  Future<MedicalDocument> addDoc({
    int? personId,
    DocumentType type = DocumentType.labReport,
    String? hospital,
    String? location,
    DateTime? date,
    DateTime? reportDate,
    List<Medicine> medicines = const [],
  }) async {
    final f = File('${tmp.path}/doc${n++}.pdf')..writeAsBytesSync(_fakePdf);
    return documents.importDocument(
      sourcePath: f.path,
      metadata: NewDocumentMetadata(
        type: type,
        title: 'Synthetic $n',
        documentDate: date,
        reportDate: reportDate,
        hospital: hospital,
        facilityLocation: location,
        personId: personId, identity: chosenBy(personId),
        medicines: medicines,
      ),
    );
  }

  group('hospitals', () {
    test('save paths file records under one hospital per name key; text kept as entered', () async {
      final a = await addDoc(hospital: 'Apollo Hospitals Pvt Ltd', location: 'Synthetic Road');
      final b = await addDoc(hospital: 'APOLLO HOSPITAL');
      final ap = await appointments.add(AppointmentDraft(date: DateTime(2026, 11, 1), hospital: ' Apollo Hospital. '));
      final none = await addDoc();
      expect(a.hospitalId, isNotNull);
      expect(b.hospitalId, a.hospitalId);
      expect(ap.hospitalId, a.hospitalId);
      expect(none.hospitalId, isNull);
      expect(b.hospital, 'APOLLO HOSPITAL', reason: 'printed text unchanged');
      expect(ap.hospital, 'Apollo Hospital.');
      final all = await hospitals.watchAll().first;
      expect(all.map((h) => (h.name, h.location)), [('Apollo Hospitals Pvt Ltd', 'Synthetic Road')]);
    });

    test('editing a record: same text keeps its hospital, new text refiles, blank clears', () async {
      final doc = await addDoc(hospital: 'City Clinic');
      final other = await hospitals.findOrCreate('Lakeview Hospital');
      // The user moved it to another hospital (e.g. by merging).
      await hospitals.merge([doc.hospitalId!], other.id);
      final same = await documents.updateDocument(
          doc, const NewDocumentMetadata(type: DocumentType.labReport, title: 'Edited', hospital: 'City Clinic'));
      expect(same.hospitalId, other.id, reason: 'unchanged text keeps the merged hospital');
      final changed = await documents.updateDocument(
          same, const NewDocumentMetadata(type: DocumentType.labReport, title: 'Edited', hospital: 'Sunrise Clinic'));
      expect((await hospitals.findById(changed.hospitalId!))!.name, 'Sunrise Clinic');
      final cleared =
          await documents.updateDocument(changed, const NewDocumentMetadata(type: DocumentType.labReport, title: 'E'));
      expect(cleared.hospitalId, isNull);

      final ap = await appointments.add(AppointmentDraft(date: DateTime(2026, 11, 1), hospital: 'City Clinic'));
      final ap2 = await appointments.update(ap.id, AppointmentDraft(date: DateTime(2026, 11, 2), hospital: 'Apollo'));
      expect((await hospitals.findById(ap2.hospitalId!))!.name, 'Apollo');
    });

    test('findOrCreate reuses near-duplicates; similar suggests close names', () async {
      final a = await hospitals.findOrCreate('Apollo Hospitals Pvt Ltd', location: 'Synthetic Nagar');
      final b = await hospitals.findOrCreate('APOLLO HOSPITAL', location: 'Elsewhere');
      expect(b.id, a.id);
      expect(b.location, 'Synthetic Nagar', reason: 'an existing hospital is returned unchanged');
      await hospitals.findOrCreate('City Clinic');
      final s = await hospitals.similar('Apolo Hospital');
      expect(s.map((x) => x.hospital.id), [a.id]);
      expect(s.single.distance, 1);
      expect((await hospitals.similar('apollo hospitals ltd')).single.distance, 0);
      expect(await hospitals.similar('Zed'), isEmpty);
      expect(() => hospitals.findOrCreate('  '), throwsArgumentError);
    });

    test('edit renames; a clash with another hospital is refused', () async {
      final a = await hospitals.findOrCreate('Apolo Hospital');
      final b = await hospitals.findOrCreate('City Clinic');
      final renamed = await hospitals.edit(a.id, name: 'Apollo Hospital', location: 'Synthetic Road');
      expect((renamed.name, renamed.matchKey, renamed.location), ('Apollo Hospital', 'apollo hospital', 'Synthetic Road'));
      expect(() => hospitals.edit(b.id, name: 'APOLLO HOSPITALS'), throwsA(isA<HospitalNameConflictException>()));
    });

    test('merge re-points documents, appointments and visits; delete unlinks only', () async {
      final asha = await people.add(name: 'Synthetic Asha');
      final d1 = await addDoc(hospital: 'Apolo Hospital', personId: asha.id);
      final d2 = await addDoc(hospital: 'Apollo Hospital', personId: asha.id);
      final ap = await appointments.add(AppointmentDraft(date: DateTime(2026, 11, 1), hospital: 'Apolo Hospital'));
      final v = await visits.create(personId: asha.id, hospitalId: d1.hospitalId);
      await hospitals.merge([d1.hospitalId!], d2.hospitalId!);
      expect((await documents.findById(d1.id))!.hospitalId, d2.hospitalId);
      expect((await appointments.findById(ap.id))!.hospitalId, d2.hospitalId);
      expect((await visits.findById(v.id))!.hospitalId, d2.hospitalId);
      expect((await documents.findById(d1.id))!.hospital, 'Apolo Hospital', reason: 'printed text unchanged');
      expect(await hospitals.findById(d1.hospitalId!), isNull);

      await hospitals.delete(d2.hospitalId!);
      expect((await documents.findById(d1.id))!.hospitalId, isNull);
      expect((await documents.findById(d2.id))!.hospital, 'Apollo Hospital');
      expect((await appointments.findById(ap.id))!.hospitalId, isNull);
      expect((await visits.findById(v.id))!.hospitalId, isNull);
      expect(await documents.findById(d1.id), isNotNull, reason: 'records stay');
    });

    test('a hospital chosen in the picker is used; the printed text is kept', () async {
      final chosen = await hospitals.findOrCreate('Synthetic Care Clinic', location: 'Test Nagar');
      final f = File('${tmp.path}/picked.pdf')..writeAsBytesSync(_fakePdf);
      final d = await documents.importDocument(
        sourcePath: f.path,
        metadata: NewDocumentMetadata(
          type: DocumentType.labReport,
          title: 'Picked',
          hospital: 'SYNTH CARE CLINIC PVT LTD',
          hospitalId: chosen.id,
        ),
      );
      expect(d.hospitalId, chosen.id);
      expect(d.hospital, 'SYNTH CARE CLINIC PVT LTD');
      final other = await hospitals.findOrCreate('Other Synthetic Hospital');
      final edited = await documents.updateDocument(
        d,
        NewDocumentMetadata(type: DocumentType.labReport, title: 'Picked', hospital: d.hospital, hospitalId: other.id),
      );
      expect(edited.hospitalId, other.id);
      final ap = await appointments.add(AppointmentDraft(date: DateTime(2026, 11, 2), hospital: 'typed', hospitalId: chosen.id));
      expect(ap.hospitalId, chosen.id);
      expect(ap.hospital, 'typed');
      await hospitals.delete(other.id);
      final again = await appointments.update(
        ap.id,
        AppointmentDraft(date: DateTime(2026, 11, 2), hospital: 'Brand New Synthetic', hospitalId: other.id),
      );
      expect(again.hospitalId, isNot(other.id), reason: 'a deleted choice falls back to the name');
      expect(again.hospitalId, isNotNull);
    });

    test('hospital buckets carry location and latest date', () async {
      await addDoc(personId: null, hospital: 'Apollo Hospital', location: 'Synthetic Road', date: DateTime(2026, 1, 5));
      await addDoc(personId: null, hospital: 'Apollo Hospital', date: DateTime(2026, 3, 5));
      final b = await browser.hospitalsIn(PersonFilter.unassigned, RecordCategory.labReports);
      expect(b.single.location, 'Synthetic Road');
      expect(b.single.latestDate, DateTime(2026, 3, 5));
      final e = await browser.entries(PersonFilter.unassigned);
      expect(e.first.addedAt, isNotNull);
    });
  });

  group('visits', () {
    test('link same person; reject other person and unassigned records', () async {
      final asha = await people.add(name: 'Synthetic Asha');
      final ravi = await people.add(name: 'Synthetic Ravi');
      final v = await visits.create(personId: asha.id, visitDate: DateTime(2026, 9, 1, 15));
      expect(v.visitDate, DateTime(2026, 9, 1));
      final mine = await addDoc(personId: asha.id);
      final his = await addDoc(personId: ravi.id);
      final nobody = await addDoc();
      final myAppt = await appointments.add(AppointmentDraft(date: DateTime(2026, 9, 1), personId: asha.id));
      final hisAppt = await appointments.add(AppointmentDraft(date: DateTime(2026, 9, 1), personId: ravi.id));
      final noAppt = await appointments.add(AppointmentDraft(date: DateTime(2026, 9, 1)));

      await visits.linkDocument(v.id, mine.id);
      await visits.linkAppointment(v.id, myAppt.id);
      expect(() => visits.linkDocument(v.id, his.id), throwsA(isA<CrossPatientLinkException>()));
      expect(() => visits.linkDocument(v.id, nobody.id), throwsA(isA<CrossPatientLinkException>()));
      expect(() => visits.linkAppointment(v.id, hisAppt.id), throwsA(isA<CrossPatientLinkException>()));
      expect(() => visits.linkAppointment(v.id, noAppt.id), throwsA(isA<CrossPatientLinkException>()));
      await pumpEventQueue();
      expect((await documents.findById(his.id))!.hospitalVisitId, isNull);

      final contents = (await visits.contents(v.id))!;
      expect(contents.documents.map((d) => d.id), [mine.id]);
      expect(contents.appointments.map((a) => a.id), [myAppt.id]);
      expect((await visits.watchForPerson(asha.id).first).map((x) => x.id), [v.id]);
      expect(await visits.watchForPerson(ravi.id).first, isEmpty);
    });

    test('moving a record to another person (or unassigning it) takes it out of the visit', () async {
      final asha = await people.add(name: 'Synthetic Asha');
      final ravi = await people.add(name: 'Synthetic Ravi');
      final v = await visits.create(personId: asha.id);
      final doc = await addDoc(personId: asha.id);
      final doc2 = await addDoc(personId: asha.id);
      final ap = await appointments.add(AppointmentDraft(date: DateTime(2026, 9, 1), personId: asha.id));
      await visits.linkDocument(v.id, doc.id);
      await visits.linkDocument(v.id, doc2.id);
      await visits.linkAppointment(v.id, ap.id);

      await documents.assignPerson(doc.id, ravi.id, identity: chosenBy(ravi.id));
      expect((await documents.findById(doc.id))!.hospitalVisitId, isNull);
      final edited = await documents.updateDocument(
          doc2, const NewDocumentMetadata(type: DocumentType.labReport, title: 'Moved', personId: null));
      expect(edited.hospitalVisitId, isNull);
      await appointments.update(ap.id, AppointmentDraft(date: DateTime(2026, 9, 1), personId: ravi.id));
      expect((await appointments.findById(ap.id))!.hospitalVisitId, isNull);
    });

    test('deleting a visit unlinks only; deleting the person removes their visits', () async {
      final asha = await people.add(name: 'Synthetic Asha');
      final v = await visits.create(personId: asha.id);
      final doc = await addDoc(personId: asha.id);
      final ap = await appointments.add(AppointmentDraft(date: DateTime(2026, 9, 1), personId: asha.id));
      await visits.linkDocument(v.id, doc.id);
      await visits.linkAppointment(v.id, ap.id);
      await visits.delete(v.id);
      expect(await visits.findById(v.id), isNull);
      expect((await documents.findById(doc.id))!.hospitalVisitId, isNull);
      expect((await appointments.findById(ap.id))!.hospitalVisitId, isNull);

      final v2 = await visits.create(personId: asha.id);
      await visits.linkDocument(v2.id, doc.id);
      await visits.linkAppointment(v2.id, ap.id);
      await people.delete(asha.id);
      expect(await visits.findById(v2.id), isNull, reason: 'cascades with the person');
      final kept = (await documents.findById(doc.id))!;
      expect((kept.personId, kept.hospitalVisitId), (null, null));
      final keptAp = (await appointments.findById(ap.id))!;
      expect((keptAp.personId, keptAp.hospitalVisitId), (null, null));
      expect(() => visits.create(personId: asha.id), throwsArgumentError);
    });

    test('suggestVisits: same person, hospital and relevant date, 2 or more, not yet linked', () async {
      final asha = await people.add(name: 'Synthetic Asha');
      final ravi = await people.add(name: 'Synthetic Ravi');
      final day = DateTime(2026, 9, 10);
      // Collected on the day, reported later: filed under the collection day.
      final lab = await addDoc(personId: asha.id, hospital: 'Apollo Hospital', reportDate: DateTime(2026, 9, 12), date: day);
      final bill = await addDoc(personId: asha.id, type: DocumentType.invoice, hospital: 'APOLLO HOSPITALS', date: day);
      final ap = await appointments.add(AppointmentDraft(date: day, personId: asha.id, hospital: 'Apollo Hospital'));
      // Same hospital and day, other person: never grouped with Asha.
      await addDoc(personId: ravi.id, hospital: 'Apollo Hospital', date: day);
      // Alone on its day / unknown hospital / unknown date: no suggestion.
      await addDoc(personId: asha.id, hospital: 'Apollo Hospital', date: DateTime(2026, 9, 11));
      await addDoc(personId: asha.id, date: day);
      await addDoc(personId: asha.id, hospital: 'Apollo Hospital');
      await addDoc(personId: asha.id, hospital: 'Apollo Hospital');

      final s = await visits.suggestVisits(asha.id);
      expect(s, hasLength(1));
      expect(s.single.date, day);
      expect(s.single.hospitalId, lab.hospitalId);
      expect(s.single.documentIds, [lab.id, bill.id]);
      expect(s.single.appointmentIds, [ap.id]);
      expect(await visits.suggestVisits(ravi.id), isEmpty);
      expect(await db.select(db.hospitalVisits).get(), isEmpty, reason: 'suggestions only');

      final v = await visits.create(personId: asha.id, hospitalId: lab.hospitalId, visitDate: day);
      await visits.linkDocument(v.id, lab.id);
      await visits.linkDocument(v.id, bill.id);
      expect(await visits.suggestVisits(asha.id), isEmpty, reason: 'only one unlinked record left');
    });
  });

  group('browse', () {
    test('category -> hospital -> date -> records, per person; unknown buckets; never createdAt', () async {
      final asha = await people.add(name: 'Synthetic Asha');
      final ravi = await people.add(name: 'Synthetic Ravi');
      final day = DateTime(2026, 9, 10);
      // Same hospital and date for both patients.
      final aLab = await addDoc(personId: asha.id, hospital: 'Apollo Hospital', date: day);
      final rLab = await addDoc(personId: ravi.id, hospital: 'Apollo Hospital', date: day);
      final aLab2 =
          await addDoc(personId: asha.id, hospital: 'Apollo Hospital', reportDate: DateTime(2026, 8, 3));
      final aUndated = await addDoc(personId: asha.id, type: DocumentType.scan, hospital: 'Apollo Hospital');
      final aNoHosp = await addDoc(personId: asha.id, date: day);
      await addDoc(personId: asha.id, type: DocumentType.prescription, date: day);
      await addDoc(personId: asha.id, type: DocumentType.doctorVisit, date: day,
          medicines: const [Medicine(name: 'Synthetic Tab 5mg')]);
      await addDoc(personId: asha.id, type: DocumentType.doctorVisit, date: day);
      await addDoc(personId: asha.id, type: DocumentType.invoice, date: day);
      final aSlip = await addDoc(personId: asha.id, type: DocumentType.appointment, date: day, hospital: 'Apollo Hospital');
      final aAppt = await appointments.add(AppointmentDraft(date: DateTime(2026, 12, 1), personId: asha.id, hospital: 'Apollo'));
      await addDoc(hospital: 'Apollo Hospital', date: day); // unassigned

      final me = PersonFilter.person(asha.id);
      expect(await browser.categoryCounts(me), {
        RecordCategory.labReports: 3,
        RecordCategory.imaging: 1,
        RecordCategory.prescriptions: 2,
        RecordCategory.consultations: 1,
        RecordCategory.dischargeSummaries: 0,
        RecordCategory.vaccinations: 0,
        RecordCategory.billsReceipts: 1,
        RecordCategory.otherDocuments: 1,
      }, reason: 'the appointment slip is in Other documents; the scheduled visit is not counted');
      expect(() => browser.categoryCounts(PersonFilter.all), throwsArgumentError);

      final hosp = await browser.hospitalsIn(me, RecordCategory.labReports);
      expect(hosp.map((h) => (h.name, h.recordCount)), [('Apollo Hospital', 2), (null, 1)]);
      expect(hosp.last.isUnknown, isTrue);
      final apollo = HospitalRef.hospital(aLab.hospitalId!);

      final dates = await browser.dateGroups(me, RecordCategory.labReports, apollo);
      expect(dates.map((d) => (d.date, d.recordCount)), [(day, 1), (DateTime(2026, 8, 3), 1)]);

      final onDay = await browser.records(me, RecordCategory.labReports, apollo, day);
      expect(onDay.map((e) => e.id), [aLab.id], reason: "Ravi's record on the same hospital and day is not mixed in");
      expect(onDay.single.relevantDate.kind, DateKind.printedOnDocument);
      final reported = await browser.records(me, RecordCategory.labReports, apollo, DateTime(2026, 8, 3));
      expect(reported.single.id, aLab2.id);
      expect(reported.single.relevantDate.kind, DateKind.reportDate);
      final undated = await browser.records(me, RecordCategory.imaging, apollo, null);
      expect(undated.single.id, aUndated.id, reason: 'no printed date: date unknown, not the upload date');
      final unknownHosp = await browser.records(me, RecordCategory.labReports, const HospitalRef.unknown(), day);
      expect(unknownHosp.single.id, aNoHosp.id);

      final ravis = await browser.records(PersonFilter.person(ravi.id), RecordCategory.labReports, apollo, day);
      expect(ravis.map((e) => e.id), [rLab.id]);

      final others = await browser.entries(me, category: RecordCategory.otherDocuments);
      expect(others.map((e) => e.source), everyElement(RecordSource.document));
      expect(others.map((e) => e.id), contains(aSlip.id));
      final slipEntry = others.firstWhere((e) => e.id == aSlip.id);
      expect(slipEntry.relevantDate.kind, DateKind.printedOnDocument);
      // The scheduled visit is in no browse level.
      final all = await browser.entries(me);
      expect(all.where((e) => e.source == RecordSource.appointment || e.id == aAppt.id && e.source != RecordSource.document),
          isEmpty);
      for (final c in RecordCategory.values) {
        for (final h in await browser.hospitalsIn(me, c)) {
          expect(h.name, isNot('Apollo'), reason: "the scheduled visit's hospital ($c) is not a records bucket");
        }
      }

      final unassigned = await browser.categoryCounts(PersonFilter.unassigned);
      expect(unassigned[RecordCategory.labReports], 1);
      expect(unassigned.values.reduce((a, b) => a + b), 1);

      int total(Map<RecordCategory, int> c) => c.values.fold(0, (a, b) => a + b);
      final ashaCounts = await browser.categoryCounts(PersonFilter.person(asha.id));
      expect([total(ashaCounts), total(await browser.categoryCounts(PersonFilter.person(ravi.id))), total(unassigned)], [9, 1, 1],
          reason: 'scheduled visits are not counted');
      expect(ashaCounts[RecordCategory.otherDocuments], 1);
      expect(ashaCounts[RecordCategory.consultations], 1);
    });

    test('entries carry extraction source and the linked visit', () async {
      final asha = await people.add(name: 'Synthetic Asha');
      final f = File('${tmp.path}/ocr.pdf')..writeAsBytesSync(_fakePdf);
      final doc = await documents.importDocument(
        sourcePath: f.path,
        metadata: NewDocumentMetadata(
          type: DocumentType.labReport,
          title: 'OCR report',
          personId: asha.id, identity: chosenBy(asha.id),
          extractionSource: ExtractionSource.ocr,
          extractionEngine: ExtractionEngine.rules,
        ),
      );
      final v = await visits.create(personId: asha.id);
      await visits.linkDocument(v.id, doc.id);
      final e = (await browser.entries(PersonFilter.person(asha.id))).single;
      expect((e.extractionSource, e.extractionEngine, e.hospitalVisitId, e.userConfirmed),
          (ExtractionSource.ocr, ExtractionEngine.rules, v.id, true));
    });

    test('changes emits on record updates', () async {
      final events = <void>[];
      final sub = browser.changes.listen(events.add);
      await addDoc();
      await pumpEventQueue();
      expect(events, isNotEmpty);
      await sub.cancel();
    });
  });

  test('documents table has hospital columns indexed', () async {
    final idx = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'index' AND name LIKE '%hospital%'").get();
    expect(idx.map((r) => r.read<String>('name')).toSet(), {
      'hospital_visits_person_id_idx',
      'hospital_visits_hospital_id_idx',
      'hospital_visits_person_date_idx',
      'documents_hospital_id_idx',
      'documents_hospital_visit_id_idx',
      'appointments_hospital_id_idx',
      'appointments_hospital_visit_id_idx',
      'sqlite_autoindex_hospitals_1',
    });
  });
}
