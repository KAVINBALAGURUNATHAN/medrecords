// TESTING/DEBUGGING ONLY: "Messy Document Test Mode" - PDF corpus.
//
// Synthetic Indian medical PDFs (fictional people/clinics, footer
// "SYNTHETIC TEST DATA") whose text is the REAL pdfrx text layer, so the
// harness sees genuine PDF-text output rather than idealised text.
//
// Files live in test_messy/pdf_corpus/:
//   make_pdfs.py          reportlab generator for the *.pdf files
//   _extract_test.dart    extracts each PDF with pdfrx exactly like
//                         LocalDocumentTextExtractor (loadStructuredText()
//                         .fullText per page, pages joined with '\n\n') and
//                         writes <name>.txt next to it
//
// Regenerate:
//   python test_messy/pdf_corpus/make_pdfs.py
//   flutter test test_messy/pdf_corpus/_extract_test.dart
//
// [loadPdfCorpus] reads the .txt files at runtime (paths relative to the
// project root, which is the working directory under `flutter test`), so the
// text is byte-for-byte what pdfrx produced. Ground truth below describes what
// was actually put into each PDF by make_pdfs.py.

import 'dart:io';

import 'package:medrecords/features/documents/domain/document_type.dart';

import 'schema.dart';

const _dir = 'test_messy/pdf_corpus';

String _text(String name) => File('$_dir/$name.txt').readAsStringSync();

List<MessyDoc> loadPdfCorpus() => [
      // Two-column letterhead; Rx body with Tab/Cap/Syp, 1-0-1, BD, HS, SOS,
      // x 5d; the word "Prescription" never appears.
      MessyDoc(
        id: 'pdf_rx_letterhead',
        description: 'Letterhead Rx (clinic left, doctor+degrees+reg no '
            'right), no word "Prescription", dd-mm-yyyy date',
        categories: const [1, 2, 3],
        text: _text('rx_letterhead'),
        expectedType: DocumentType.prescription,
        doctor: const Expect.found('Dr. Arjun Venkatesh'),
        hospital: const Expect.found('Sri Murugan Clinic'),
        patient: const Expect.found('Lakshmi Narayanan'),
        date: const Expect.found('2026-08-14'),
        diagnosis: const Expect.missing(),
        followUp: const Expect.found('1 week'),
        medicines: const [
          ExpectedMedicine(
            nameKey: 'amlodipine',
            dosage: Expect.found('5mg'),
            frequency: Expect.found('1-0-0'),
            duration: Expect.found('30d'),
            instructions: Expect.found('after food'),
          ),
          ExpectedMedicine(
            nameKey: 'metformin',
            dosage: Expect.found('500mg'),
            frequency: Expect.found('1-0-1'),
            duration: Expect.found('30d'),
            instructions: Expect.found('after food'),
          ),
          ExpectedMedicine(
            nameKey: 'omeprazole',
            dosage: Expect.found('20mg'),
            frequency: Expect.found('1-0-0'),
            duration: Expect.found('14d'),
            instructions: Expect.found('before food'),
          ),
          ExpectedMedicine(
            nameKey: 'ascoril',
            dosage: Expect.found('10ml'),
            frequency: Expect.found('SOS'),
            duration: Expect.missing(),
            instructions: Expect.found('for cough'),
          ),
          ExpectedMedicine(
            nameKey: 'cetirizine',
            dosage: Expect.found('10mg'),
            frequency: Expect.found('0-0-1'),
            duration: Expect.found('5d'),
            instructions: Expect.missing(),
          ),
        ],
        labResults: const [],
      ),

      // Lab report: page 1 Test|Result|Unit|Range with blank cells, page 2
      // Result|Test|Range plus a "key : value (Ref: ...)" list.
      MessyDoc(
        id: 'pdf_lab_two_layouts',
        description: 'Two-page lab report, page 1 Test|Result|Unit|Range with '
            'blank unit/range cells, page 2 Result|Test|Range + key:value list',
        categories: const [2, 7, 9],
        text: _text('lab_two_layouts'),
        expectedType: DocumentType.labReport,
        // Only doctor named is the signing pathologist ("Ref. by : Self").
        doctor: const Expect.found('Dr. Kavitha Rao'),
        hospital: const Expect.found('Lifeline Diagnostics'),
        patient: const Expect.found('Ramesh Kumar'),
        date: const Expect.found('2026-09-21'),
        diagnosis: const Expect.missing(),
        followUp: const Expect.missing(),
        medicines: const [],
        labResults: const [
          ExpectedLab(
              nameKey: 'haemoglobin',
              value: '11.2',
              unit: 'g/dL',
              range: '13.0 - 17.0'),
          ExpectedLab(
              nameKey: 'wbc',
              value: '8400',
              unit: 'cells/cumm',
              range: '4000 - 11000'),
          ExpectedLab(
              nameKey: 'rbc',
              value: '4.2',
              unit: 'mill/cumm',
              range: '4.5 - 5.5'),
          ExpectedLab(
              nameKey: 'platelet',
              value: '2.1',
              unit: 'lakhs/cumm',
              range: '1.5 - 4.5'),
          ExpectedLab(nameKey: 'esr', value: '28', unit: 'mm/hr'),
          ExpectedLab(nameKey: 'neutrophil', value: '62', range: '40 - 75'),
          // "Total Cholesterol": key 'cholesterol' (HDL uses 'hdl').
          ExpectedLab(
              nameKey: 'cholesterol',
              value: '210',
              unit: 'mg/dL',
              range: '< 200'),
          ExpectedLab(
              nameKey: 'triglyceride',
              value: '165',
              unit: 'mg/dL',
              range: '< 150'),
          ExpectedLab(
              nameKey: 'hdl', value: '38', unit: 'mg/dL', range: '> 40'),
          ExpectedLab(
              nameKey: 'sugar',
              value: '126',
              unit: 'mg/dL',
              range: '70 - 110'),
          ExpectedLab(
              nameKey: 'creatinine',
              value: '1.1',
              unit: 'mg/dL',
              range: '0.7 - 1.3'),
        ],
      ),

      // Discharge summary: page 1 narrative (dd.mm.yyyy dates), page 2 a
      // medicines table.
      MessyDoc(
        id: 'pdf_discharge_two_page',
        description: 'Two-page discharge summary, dd.mm.yyyy admission/'
            'discharge dates, page 2 medicines table',
        categories: const [2, 3, 9],
        text: _text('discharge_two_page'),
        expectedType: DocumentType.dischargeSummary,
        doctor: const Expect.found('Dr. Meena Sundaram'),
        hospital: const Expect.found('Kaveri Multispeciality Hospital'),
        patient: const Expect.found('Senthil Kumar'),
        // Document date = date of discharge (admission 02.09.2026).
        date: const Expect.found('2026-09-06'),
        diagnosis:
            const Expect.found('Acute inferior wall myocardial infarction'),
        followUp: const Expect.found('2026-09-20'),
        medicines: const [
          ExpectedMedicine(
            nameKey: 'aspirin',
            dosage: Expect.found('75 mg'),
            frequency: Expect.found('0-1-0'),
            duration: Expect.found('To continue'),
            instructions: Expect.found('after food'),
          ),
          ExpectedMedicine(
            nameKey: 'clopidogrel',
            dosage: Expect.found('75 mg'),
            frequency: Expect.found('0-1-0'),
            duration: Expect.found('3 months'),
            instructions: Expect.found('after food'),
          ),
          ExpectedMedicine(
            nameKey: 'atorvastatin',
            dosage: Expect.found('40 mg'),
            frequency: Expect.found('0-0-1'),
            duration: Expect.found('1 month'),
            instructions: Expect.missing(),
          ),
          ExpectedMedicine(
            nameKey: 'metoprolol',
            dosage: Expect.found('25 mg'),
            frequency: Expect.found('1-0-1'),
            duration: Expect.found('1 month'),
            instructions: Expect.missing(),
          ),
        ],
        labResults: const [],
      ),

      // Bill with Rs. amounts; says "OP BILL / RECEIPT", never "Invoice".
      MessyDoc(
        id: 'pdf_bill_rs',
        description: 'OP bill with Rs. amounts, dd-Mon-yyyy date, no word '
            '"Invoice"; billed CBC/X-ray/Pharmacy are line items only',
        categories: const [2, 8],
        text: _text('bill_rs'),
        expectedType: DocumentType.invoice,
        doctor: const Expect.found('Dr. Harish Menon'),
        hospital: const Expect.found('Green Valley Hospital'),
        patient: const Expect.found('Priya Raman'),
        date: const Expect.found('2026-09-28'),
        diagnosis: const Expect.missing(),
        followUp: const Expect.missing(),
        medicines: const [],
        labResults: const [],
      ),

      // OPD note with C/O, O/E, Dx:, Adv: and an ambiguous dd/mm date.
      MessyDoc(
        id: 'pdf_opd_note',
        description: 'OPD consultation note (C/O, O/E, Dx:, Adv:), '
            'ambiguous date 05/06/2026, header columns merged on one line',
        categories: const [2, 3],
        text: _text('opd_note'),
        expectedType: DocumentType.doctorVisit,
        doctor: const Expect.found('Dr. Farhan Siddiqui'),
        hospital: const Expect.found('Anand Family Clinic'),
        patient: const Expect.found('Mohammed Irfan'),
        // 05/06/2026: 5 June (dd/mm) or 6 May (mm/dd).
        date: const Expect.uncertain('2026-06-05'),
        diagnosis: const Expect.found('Acute pharyngitis'),
        followUp: const Expect.found('3 days'),
        medicines: const [
          ExpectedMedicine(
            nameKey: 'paracetamol',
            dosage: Expect.found('650mg'),
            frequency: Expect.found('1-1-1'),
            duration: Expect.found('3d'),
            instructions: Expect.found('after food'),
          ),
          ExpectedMedicine(
            nameKey: 'azithromycin',
            dosage: Expect.found('500mg'),
            frequency: Expect.found('1-0-0'),
            duration: Expect.found('3d'),
            instructions: Expect.missing(),
          ),
        ],
        labResults: const [],
      ),

      // Ultrasound; never says "Report".
      MessyDoc(
        id: 'pdf_usg_abdomen',
        description: 'Ultrasound abdomen/pelvis without the word "Report", '
            'ISO date, IMPRESSION line (not labelled diagnosis)',
        categories: const [8],
        text: _text('usg_abdomen'),
        expectedType: DocumentType.scan,
        doctor: const Expect.found('Dr. Rajesh Iyer'),
        hospital: const Expect.found('Sunrise Scans & Imaging'),
        patient: const Expect.found('Deepa Krishnan'),
        date: const Expect.found('2026-09-15'),
        // "IMPRESSION: Grade I fatty liver" is a radiological impression, not
        // an explicit "Dx:/Diagnosis:" line: not scored.
        diagnosis: const Expect.ignore(),
        followUp: const Expect.missing(),
        medicines: const [],
        // Organ sizes in cm are measurements, not lab results.
        labResults: const [],
      ),

      // Tamil + English (Latha font; Tamil comes back as proper Unicode).
      MessyDoc(
        id: 'pdf_tamil_english_rx',
        description: 'Paediatric Rx mixing Tamil and English: Tamil hospital '
            'name, Tamil instructions with English in brackets',
        categories: const [1, 3, 5],
        text: _text('tamil_english_rx'),
        expectedType: DocumentType.prescription,
        doctor: const Expect.found('Dr. Ganesh Pandian'),
        // English line; the Tamil line above it is the same name.
        hospital: const Expect.found('Sri Lakshmi Childrens Hospital'),
        patient: const Expect.found('Anitha S'),
        date: const Expect.found('2026-09-19'),
        diagnosis: const Expect.missing(),
        followUp: const Expect.found('1 week'),
        medicines: const [
          // Syrups written as "250mg/5ml  5ml": strength vs dose is a
          // judgement call, so dosage is not scored for these two.
          ExpectedMedicine(
            nameKey: 'paracetamol',
            frequency: Expect.found('1-1-1'),
            duration: Expect.found('3 days'),
            instructions: Expect.found('after food'),
          ),
          ExpectedMedicine(
            nameKey: 'amoxicillin',
            frequency: Expect.found('BD'),
            duration: Expect.found('5 days'),
            instructions: Expect.found('after food'),
          ),
          ExpectedMedicine(
            nameKey: 'cetirizine',
            dosage: Expect.found('5ml'),
            frequency: Expect.found('0-0-1'),
            duration: Expect.found('5 days'),
            instructions: Expect.found('night only'),
          ),
        ],
        labResults: const [],
      ),

      // No doctor, no hospital, no date, no title.
      MessyDoc(
        id: 'pdf_missing_fields_slip',
        description: 'Bare lab slip: patient name and results only; no '
            'doctor, hospital, date or title',
        categories: const [4, 7, 8],
        text: _text('missing_fields_slip'),
        expectedType: DocumentType.labReport,
        doctor: const Expect.missing(),
        hospital: const Expect.missing(),
        patient: const Expect.found('Suresh Babu'),
        date: const Expect.missing(),
        diagnosis: const Expect.missing(),
        followUp: const Expect.missing(),
        // "Continue same medicines" names no drug.
        medicines: const [],
        labResults: const [
          ExpectedLab(
              nameKey: 'random',
              value: '182',
              unit: 'mg/dL',
              range: '70 - 140'),
          ExpectedLab(
              nameKey: 'hba1c', value: '7.8', unit: '%', range: '4.0 - 5.6'),
          ExpectedLab(nameKey: 'urine', value: 'Nil'),
        ],
      ),
    ];
