// SYNTHETIC TEST DATA ONLY. Ground truth written independently of the
// extractor implementation.
//
// TESTING/DEBUGGING ONLY: corpus for "Messy Document Test Mode".
// Every person, clinic, hospital, ID and phone number below is fictional.
//
// Conventions used in this ground truth:
// - Pages are separated by exactly one blank line; single-page documents
//   contain no blank lines.
// - Medicine `duration` values are recorded without a leading "x"
//   (e.g. "x 30d" -> '30d').
// - Indian convention is dd/mm. Dates whose day and month are both <= 12
//   are treated as ambiguous (Expect.uncertain); every "found" date has
//   day > 12 or a written month name.

import 'package:medrecords/features/documents/domain/document_type.dart';

import 'schema.dart';

const List<MessyDoc> messyCorpus = [
  // 1 ------------------------------------------------------------------
  MessyDoc(
    id: 'rx_no_heading_2digit_year',
    description:
        'Prescription without the word "Prescription"; 2-digit year; '
        'no hospital name.',
    categories: [1, 2, 3, 4, 8],
    text: r'''
Dr. S. Kumar MBBS MD
Reg No. TN-00000
Pt: Kavin   Age/Sex: 34/M
Date: 15/09/26
Rx
Tab Metformin 500
1-0-1 after food x 30d
Tab Atorva 10mg
0-0-1 x 3 months
Review after 4 wks''',
    expectedType: DocumentType.prescription,
    doctor: Expect.found('Dr. S. Kumar'),
    hospital: Expect.missing(),
    patient: Expect.found('Kavin'),
    date: Expect.found('2026-09-15'),
    diagnosis: Expect.missing(),
    followUp: Expect.found('4 wks'),
    medicines: [
      ExpectedMedicine(
        nameKey: 'metformin',
        dosage: Expect.found('500'),
        frequency: Expect.found('1-0-1'),
        duration: Expect.found('30d'),
        instructions: Expect.found('after food'),
      ),
      ExpectedMedicine(
        nameKey: 'atorva',
        dosage: Expect.found('10mg'),
        frequency: Expect.found('0-0-1'),
        duration: Expect.found('3 months'),
        instructions: Expect.missing(),
      ),
    ],
  ),

  // 2 ------------------------------------------------------------------
  MessyDoc(
    id: 'rx_dash_date_with_diagnosis',
    description:
        'Clinic prescription with dd-mm-yyyy date and an explicit '
        '"Diagnosis:" line; OD/TDS/before food/after food.',
    categories: [2, 3],
    text: r'''
SRI LAKSHMI CLINIC
No. 12, Gandhi Road, Erode - 638000   Ph: 0424-0000000
Dr. R. Priya MBBS, DNB (Family Medicine)
PRESCRIPTION
Patient: Test Patient        Age: 29 Y   Sex: F
Date: 15-09-2026
Diagnosis: Acute pharyngitis
Rx
1. Tab Azithromycin 500mg   OD   x 3 days   after food
2. Tab Paracetamol 650mg    TDS  x 5d       after food
3. Cap Pantoprazole 40mg    OD   x 5d       before food
4. Betadine gargle          TDS
Review after 5 days if fever persists''',
    expectedType: DocumentType.prescription,
    doctor: Expect.found('Dr. R. Priya'),
    hospital: Expect.found('Sri Lakshmi Clinic'),
    patient: Expect.found('Test Patient'),
    date: Expect.found('2026-09-15'),
    diagnosis: Expect.found('Acute pharyngitis'),
    followUp: Expect.found('after 5 days'),
    medicines: [
      ExpectedMedicine(
        nameKey: 'azithromycin',
        dosage: Expect.found('500mg'),
        frequency: Expect.found('OD'),
        duration: Expect.found('3 days'),
        instructions: Expect.found('after food'),
      ),
      ExpectedMedicine(
        nameKey: 'paracetamol',
        dosage: Expect.found('650mg'),
        frequency: Expect.found('TDS'),
        duration: Expect.found('5d'),
        instructions: Expect.found('after food'),
      ),
      ExpectedMedicine(
        nameKey: 'pantoprazole',
        dosage: Expect.found('40mg'),
        frequency: Expect.found('OD'),
        duration: Expect.found('5d'),
        instructions: Expect.found('before food'),
      ),
      ExpectedMedicine(
        nameKey: 'betadine',
        dosage: Expect.missing(),
        frequency: Expect.found('TDS'),
        duration: Expect.missing(),
        instructions: Expect.ignore(),
      ),
    ],
  ),

  // 3 ------------------------------------------------------------------
  MessyDoc(
    id: 'opd_note_imp_month_name_date',
    description:
        'OPD consultation note with C/O, O/E, Imp:, Adv:; date '
        'written as "15 Sep 2026"; SOS and HS.',
    categories: [2, 3, 8],
    text: r'''
Kaveri Family Clinic, Salem
Dr. P. Anand MBBS MD (Gen. Medicine)
Name: Kavin   34/M      15 Sep 2026
C/O fever x 3 days, body pain, sneezing
O/E: Temp 101 F, PR 96/min, BP 120/80, throat congested, chest clear
Imp: Viral fever
Adv:
Tab Dolo 650   1 tab SOS (if temp > 100 F)
Tab Cetirizine 10mg   HS x 5d
Plenty of oral fluids
Review after 5 days''',
    expectedType: DocumentType.doctorVisit,
    doctor: Expect.found('Dr. P. Anand'),
    hospital: Expect.found('Kaveri Family Clinic'),
    patient: Expect.found('Kavin'),
    date: Expect.found('2026-09-15'),
    diagnosis: Expect.found('Viral fever'),
    followUp: Expect.found('after 5 days'),
    medicines: [
      ExpectedMedicine(
        nameKey: 'dolo',
        dosage: Expect.found('650'),
        frequency: Expect.found('SOS'),
        duration: Expect.missing(),
        instructions: Expect.found('if temp > 100 F'),
      ),
      ExpectedMedicine(
        nameKey: 'cetirizine',
        dosage: Expect.found('10mg'),
        frequency: Expect.found('HS'),
        duration: Expect.found('5d'),
        instructions: Expect.missing(),
      ),
    ],
  ),

  // 4 ------------------------------------------------------------------
  MessyDoc(
    id: 'lab_pipe_table_dot_date',
    description:
        'CBC lab report with a pipe-separated table and '
        'dd.mm.yyyy date.',
    categories: [2, 7],
    text: r'''
GREEN VALLEY DIAGNOSTICS
NABL Accredited Laboratory | Trichy
LABORATORY REPORT
Patient Name : Kavin            Age/Sex : 34 Y / M
Ref. By      : Dr. A. Mehta
Lab No       : GV-26-00000      Collected On : 15.09.2026
COMPLETE BLOOD COUNT
Test | Result | Unit | Reference Range
Haemoglobin | 13.2 | g/dL | 13.0 - 17.0
Total WBC Count | 8400 | cells/cumm | 4000 - 11000
Platelet Count | 2.6 | lakhs/cumm | 1.5 - 4.5
RBC Count | 4.6 | million/cumm | 4.5 - 5.5
PCV | 41 | % | 40 - 50
*** End of Report ***''',
    expectedType: DocumentType.labReport,
    doctor: Expect.found('Dr. A. Mehta'),
    hospital: Expect.found('Green Valley Diagnostics'),
    patient: Expect.found('Kavin'),
    date: Expect.found('2026-09-15'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [],
    labResults: [
      ExpectedLab(nameKey: 'haemoglobin', value: '13.2', unit: 'g/dL', range: '13.0 - 17.0'),
      ExpectedLab(nameKey: 'wbc', value: '8400', unit: 'cells/cumm', range: '4000 - 11000'),
      ExpectedLab(nameKey: 'platelet', value: '2.6', unit: 'lakhs/cumm', range: '1.5 - 4.5'),
      ExpectedLab(nameKey: 'rbc', value: '4.6', unit: 'million/cumm', range: '4.5 - 5.5'),
      ExpectedLab(nameKey: 'pcv', value: '41', unit: '%', range: '40 - 50'),
    ],
  ),

  // 5 ------------------------------------------------------------------
  MessyDoc(
    id: 'rx_ambiguous_date',
    description:
        'Prescription with genuinely ambiguous date 05/06/2026 and '
        'no "Prescription" heading.',
    categories: [2, 3, 8],
    text: r'''
SUNRISE HEALTH CENTRE
Dr. M. Fathima MBBS DGO
Patient: Test Patient     F / 52
05/06/2026
BP: 152/94
Rx
Tab Amlodipine 5mg   OD   x 1 month
Tab Telmisartan 40   1-0-0  before food
Avoid extra salt
Review after 1 month with BP chart''',
    expectedType: DocumentType.prescription,
    doctor: Expect.found('Dr. M. Fathima'),
    hospital: Expect.found('Sunrise Health Centre'),
    patient: Expect.found('Test Patient'),
    date: Expect.uncertain('2026-06-05'),
    diagnosis: Expect.missing(),
    followUp: Expect.found('after 1 month'),
    medicines: [
      ExpectedMedicine(
        nameKey: 'amlodipine',
        dosage: Expect.found('5mg'),
        frequency: Expect.found('OD'),
        duration: Expect.found('1 month'),
        instructions: Expect.missing(),
      ),
      ExpectedMedicine(
        nameKey: 'telmisartan',
        dosage: Expect.found('40'),
        frequency: Expect.found('1-0-0'),
        duration: Expect.missing(),
        instructions: Expect.found('before food'),
      ),
    ],
  ),

  // 6 ------------------------------------------------------------------
  MessyDoc(
    id: 'rx_slip_meds_only',
    description:
        'Torn prescription slip: only medicine lines. No doctor, '
        'hospital, date or patient.',
    categories: [3, 4, 8],
    text: r'''
Tab Pantop 40   OD  before food  x 2 wks
Cap Becosules   1 OD  x 1 month
Syp Cremaffin   15ml  HS
Tab Ondem 4mg   SOS  for vomiting''',
    expectedType: DocumentType.prescription,
    doctor: Expect.missing(),
    hospital: Expect.missing(),
    patient: Expect.missing(),
    date: Expect.missing(),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [
      ExpectedMedicine(
        nameKey: 'pantop',
        dosage: Expect.found('40'),
        frequency: Expect.found('OD'),
        duration: Expect.found('2 wks'),
        instructions: Expect.found('before food'),
      ),
      ExpectedMedicine(
        nameKey: 'becosules',
        dosage: Expect.ignore(),
        frequency: Expect.found('OD'),
        duration: Expect.found('1 month'),
        instructions: Expect.missing(),
      ),
      ExpectedMedicine(
        nameKey: 'cremaffin',
        dosage: Expect.found('15ml'),
        frequency: Expect.found('HS'),
        duration: Expect.missing(),
        instructions: Expect.missing(),
      ),
      ExpectedMedicine(
        nameKey: 'ondem',
        dosage: Expect.found('4mg'),
        frequency: Expect.found('SOS'),
        duration: Expect.missing(),
        instructions: Expect.found('for vomiting'),
      ),
    ],
  ),

  // 7 ------------------------------------------------------------------
  MessyDoc(
    id: 'rx_tamil_english_mixed',
    description:
        'Mixed Tamil/English prescription; Tamil labels, Tamil '
        'timing/food instructions, explicit English diagnosis.',
    categories: [1, 3, 5],
    text: r'''
அம்மா கிளினிக் / AMMA CLINIC
Dr. K. Senthil MBBS, MD
பெயர்: Kavin      வயது: 34
தேதி: 20/08/2026
Diagnosis: Type 2 DM
Rx
Tab Metformin 500mg   1-0-1   உணவுக்குப் பின்   x 30 days
Tab Glimepiride 1mg   காலை மட்டும்   உணவுக்கு முன்
இனிப்பு தவிர்க்கவும் (avoid sweets)
அடுத்த வருகை: 2 வாரம் கழித்து''',
    expectedType: DocumentType.prescription,
    doctor: Expect.found('Dr. K. Senthil'),
    hospital: Expect.found('Amma Clinic'),
    patient: Expect.found('Kavin'),
    date: Expect.found('2026-08-20'),
    diagnosis: Expect.found('Type 2 DM'),
    // Tamil only: "next visit: after 2 weeks". Meaning is clear but no
    // English text exists to compare against.
    followUp: Expect.ignore(),
    medicines: [
      ExpectedMedicine(
        nameKey: 'metformin',
        dosage: Expect.found('500mg'),
        frequency: Expect.found('1-0-1'),
        duration: Expect.found('30 days'),
        // "உணவுக்குப் பின்" = after food (Tamil only).
        instructions: Expect.ignore(),
      ),
      ExpectedMedicine(
        nameKey: 'glimepiride',
        dosage: Expect.found('1mg'),
        // "காலை மட்டும்" = morning only (Tamil only).
        frequency: Expect.ignore(),
        duration: Expect.missing(),
        // "உணவுக்கு முன்" = before food (Tamil only).
        instructions: Expect.ignore(),
      ),
    ],
  ),

  // 8 ------------------------------------------------------------------
  MessyDoc(
    id: 'appointment_tamil_slip',
    description: 'Bilingual appointment slip (Tamil + English).',
    categories: [5],
    text: r'''
ஸ்ரீ முருகன் மருத்துவமனை
SRI MURUGAN HOSPITAL, Madurai
சந்திப்பு சீட்டு / APPOINTMENT SLIP
நோயாளி / Patient : Kavin
மருத்துவர் / Doctor : Dr. P. Anand (General Medicine)
தேதி / Date : 22-10-2026
நேரம் / Time : காலை 10:30 AM
Token No: 17
தயவுசெய்து 15 நிமிடம் முன்னதாக வரவும் (Please arrive 15 minutes early)''',
    expectedType: DocumentType.appointment,
    doctor: Expect.found('Dr. P. Anand'),
    hospital: Expect.found('Sri Murugan Hospital'),
    patient: Expect.found('Kavin'),
    date: Expect.found('2026-10-22'),
    diagnosis: Expect.missing(),
    followUp: Expect.ignore(),
    medicines: [],
  ),

  // 9 ------------------------------------------------------------------
  MessyDoc(
    id: 'rx_ocr_garbled',
    description:
        'Photographed prescription with heavy OCR character '
        'substitution (0/O, l/1) and header noise.',
    categories: [1, 3, 6, 10],
    fromOcr: true,
    text: r'''
|||  ~~ .,
Dr. Kurnar  MBBS
SRl LAKSHMl CL1NIC
Pt : Kav1n
Dt: l5/09/2O26
Rx
Tab Metformln 5OO  1-O-1  after fod x 3Od
Tab Paracetrnol 65O  SOS
Cap 0meprazole 2O  BD  bef0re food  x 5d
. , ~''',
    expectedType: DocumentType.prescription,
    doctor: Expect.uncertain('Dr. Kurnar'),
    hospital: Expect.uncertain('SRl LAKSHMl CL1NIC'),
    patient: Expect.uncertain('Kav1n'),
    date: Expect.uncertain('2026-09-15'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [
      ExpectedMedicine(
        nameKey: 'metformin',
        uncertain: true,
        dosage: Expect.uncertain('500'),
        frequency: Expect.uncertain('1-0-1'),
        duration: Expect.uncertain('30d'),
        instructions: Expect.uncertain('after food'),
      ),
      ExpectedMedicine(
        nameKey: 'paracetamol',
        uncertain: true,
        dosage: Expect.uncertain('650'),
        frequency: Expect.found('SOS'),
        duration: Expect.missing(),
        instructions: Expect.missing(),
      ),
      ExpectedMedicine(
        nameKey: 'omeprazole',
        uncertain: true,
        dosage: Expect.uncertain('20'),
        frequency: Expect.found('BD'),
        duration: Expect.found('5d'),
        instructions: Expect.uncertain('before food'),
      ),
    ],
  ),

  // 10 -----------------------------------------------------------------
  MessyDoc(
    id: 'lab_ocr_space_aligned',
    description:
        'Scanned CBC with a space-aligned table, broken words '
        '("Hae moglobin"), l/1 and O/0 swaps; no "Lab Report" heading.',
    categories: [6, 7, 8, 10],
    fromOcr: true,
    text: r'''
~ |  ' .
SR1 GANESH LAB0RAT0RY
Patient Name : Test Patient     Age : 40Y   Sex : F
Ref By : Dr. V. Rao
Sample Date : 23-09-2026
Test Name           Result     Units        Bio. Ref. Interval
Hae moglobin        12 .8      g/dL         12.0 - 15.5
Tota l WBC Count    72OO       cells/cumm   4000 - 11000
Platelet Count      2.5        lakhs/cumm   1.5 - 4.5
ESR                 l8         mm/hr        0 - 20
-- end --''',
    expectedType: DocumentType.labReport,
    doctor: Expect.found('Dr. V. Rao'),
    hospital: Expect.uncertain('SR1 GANESH LAB0RAT0RY'),
    patient: Expect.found('Test Patient'),
    date: Expect.found('2026-09-23'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [],
    labResults: [
      ExpectedLab(nameKey: 'haemoglobin', value: '12.8', unit: 'g/dL', range: '12.0 - 15.5', uncertain: true),
      ExpectedLab(nameKey: 'wbc', value: '7200', unit: 'cells/cumm', range: '4000 - 11000', uncertain: true),
      ExpectedLab(nameKey: 'platelet', value: '2.5', unit: 'lakhs/cumm', range: '1.5 - 4.5'),
      ExpectedLab(nameKey: 'esr', value: '18', unit: 'mm/hr', range: '0 - 20', uncertain: true),
    ],
  ),

  // 11 -----------------------------------------------------------------
  MessyDoc(
    id: 'lab_ocr_columns_as_lines',
    description:
        'Lipid profile where OCR emitted the table column by '
        'column: all names, then all values, units, ranges. No doctor.',
    categories: [2, 4, 7],
    fromOcr: true,
    text: r'''
KAVERI DIAGNOSTICS
LIPID PROFILE
Patient: Kavin
Date: 14 Aug 2026
Total Cholesterol
Triglycerides
HDL Cholesterol
LDL Cholesterol
212
180
38
138
mg/dL
mg/dL
mg/dL
mg/dL
< 200
< 150
> 40
< 100''',
    expectedType: DocumentType.labReport,
    doctor: Expect.missing(),
    hospital: Expect.found('Kaveri Diagnostics'),
    patient: Expect.found('Kavin'),
    date: Expect.found('2026-08-14'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [],
    labResults: [
      ExpectedLab(nameKey: 'total', value: '212', unit: 'mg/dL', range: '< 200'),
      ExpectedLab(nameKey: 'triglycerides', value: '180', unit: 'mg/dL', range: '< 150'),
      ExpectedLab(nameKey: 'hdl', value: '38', unit: 'mg/dL', range: '> 40'),
      ExpectedLab(nameKey: 'ldl', value: '138', unit: 'mg/dL', range: '< 100'),
    ],
  ),

  // 12 -----------------------------------------------------------------
  MessyDoc(
    id: 'discharge_two_pages',
    description:
        'Discharge summary: page 1 narrative with Final Diagnosis, '
        'page 2 a discharge-medication table and follow-up date.',
    categories: [2, 3, 9],
    text: r'''
DISCHARGE SUMMARY
Sri Venkateswara Multispeciality Hospital, Coimbatore
Patient Name: Kavin        IP No: 26-00000      Age/Sex: 34/M
Consultant: Dr. N. Ramesh MD (General Medicine)
Date of Admission: 18/09/2026
Date of Discharge: 21/09/2026
Final Diagnosis: Dengue fever with thrombocytopenia
Course in hospital: Patient was admitted with high grade fever, myalgia
and vomiting for 3 days. NS1 antigen positive. Platelet count dropped
to 45,000 on day 2 and was managed with IV fluids and monitoring.
Platelets recovered to 1,20,000 at discharge. Afebrile for 48 hours.
Condition at discharge: Stable.

Medications on discharge
S.No  Drug                 Dose     Freq   Days
1     Tab Paracetamol      500 mg   TDS    5
2     Tab Pantoprazole     40 mg    OD     5     (before breakfast)
3     ORS sachets          1 sachet in 1 L water, sip through the day
Follow-up: Review in Medicine OPD on 28/09/2026 with CBC report
Signature: Dr. N. Ramesh''',
    expectedType: DocumentType.dischargeSummary,
    doctor: Expect.found('Dr. N. Ramesh'),
    hospital: Expect.found('Sri Venkateswara Multispeciality Hospital'),
    patient: Expect.found('Kavin'),
    date: Expect.found('2026-09-21'),
    diagnosis: Expect.found('Dengue fever with thrombocytopenia'),
    followUp: Expect.found('2026-09-28'),
    medicines: [
      ExpectedMedicine(
        nameKey: 'paracetamol',
        dosage: Expect.found('500 mg'),
        frequency: Expect.found('TDS'),
        duration: Expect.found('5'),
        instructions: Expect.missing(),
      ),
      ExpectedMedicine(
        nameKey: 'pantoprazole',
        dosage: Expect.found('40 mg'),
        frequency: Expect.found('OD'),
        duration: Expect.found('5'),
        instructions: Expect.found('before breakfast'),
      ),
      ExpectedMedicine(
        nameKey: 'ors',
        dosage: Expect.ignore(),
        frequency: Expect.ignore(),
        duration: Expect.missing(),
        instructions: Expect.ignore(),
      ),
    ],
  ),

  // 13 -----------------------------------------------------------------
  MessyDoc(
    id: 'lab_two_pages_column_order',
    description:
        'Lab report: page 1 header + glucose table (Test, Result, '
        'Unit, Range); page 2 thyroid table with a different column order '
        '(Parameter, Range, Value, Unit).',
    categories: [2, 7, 9],
    text: r'''
NILA DIAGNOSTICS & RESEARCH CENTRE
Lab Report
Name: Test Patient         Age: 47 Yrs    Gender: Male
Referred by: Dr. S. Kumar
Collected: 07-Sep-2026    Reported: 07-Sep-2026
BIOCHEMISTRY
Test                         Result    Unit     Reference Range
Fasting Blood Sugar          126       mg/dL    70 - 100
Post Prandial Blood Sugar    188       mg/dL    < 140
HbA1c                        7.1       %        4.0 - 5.6

THYROID FUNCTION TEST                                Page 2 of 2
Parameter         Biological Ref Range    Observed Value    Unit
T3                0.8 - 2.0               1.2               ng/mL
T4                5.1 - 14.1              8.4               ug/dL
TSH               0.27 - 4.20             6.8               uIU/mL
-- End of report --''',
    expectedType: DocumentType.labReport,
    doctor: Expect.found('Dr. S. Kumar'),
    hospital: Expect.found('Nila Diagnostics & Research Centre'),
    patient: Expect.found('Test Patient'),
    date: Expect.found('2026-09-07'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [],
    labResults: [
      ExpectedLab(nameKey: 'fasting', value: '126', unit: 'mg/dL', range: '70 - 100'),
      ExpectedLab(nameKey: 'prandial', value: '188', unit: 'mg/dL', range: '< 140'),
      ExpectedLab(nameKey: 'hba1c', value: '7.1', unit: '%', range: '4.0 - 5.6'),
      ExpectedLab(nameKey: 't3', value: '1.2', unit: 'ng/mL', range: '0.8 - 2.0'),
      ExpectedLab(nameKey: 't4', value: '8.4', unit: 'ug/dL', range: '5.1 - 14.1'),
      ExpectedLab(nameKey: 'tsh', value: '6.8', unit: 'uIU/mL', range: '0.27 - 4.20'),
    ],
  ),

  // 14 -----------------------------------------------------------------
  MessyDoc(
    id: 'imaging_usg_no_report_word',
    description:
        'Ultrasound abdomen; title has no "Report"; IMPRESSION '
        'section; radiologist signature.',
    categories: [2, 8],
    text: r'''
SRI LAKSHMI SCANS
Digital X-ray | Ultrasound | CT
USG ABDOMEN & PELVIS
Patient: Kavin      Age/Sex: 34/M      Date: 16/09/2026
Ref by: Self
Liver: Normal in size (13.8 cm). Diffusely increased echotexture.
No focal lesion. Portal vein normal.
Gall bladder: Well distended. No calculi.
Pancreas, spleen: Normal.
Both kidneys: Normal in size and echotexture. No calculi or hydronephrosis.
Urinary bladder: Normal.
IMPRESSION: Grade I fatty liver. No other significant abnormality.
Dr. L. Iyer MD (Radio-diagnosis)
Consultant Radiologist''',
    expectedType: DocumentType.scan,
    doctor: Expect.found('Dr. L. Iyer'),
    hospital: Expect.found('Sri Lakshmi Scans'),
    patient: Expect.found('Kavin'),
    date: Expect.found('2026-09-16'),
    diagnosis: Expect.found('Grade I fatty liver'),
    followUp: Expect.missing(),
    medicines: [],
  ),

  // 15 -----------------------------------------------------------------
  MessyDoc(
    id: 'bill_rs_no_invoice_word',
    description:
        'Clinic cash receipt with Rs. amounts; never says '
        '"Invoice".',
    categories: [2, 8],
    text: r'''
SRI LAKSHMI CLINIC
No. 12, Gandhi Road, Erode
CASH RECEIPT
Receipt No: SLC/26/00412          Date: 16/09/2026
Patient: Kavin                    UHID: SLC-00000
Consultant: Dr. S. Kumar
Particulars                        Amount
Consultation charges               Rs. 300.00
CBC                                Rs. 350.00
Lipid profile                      Rs. 600.00
Total                              Rs. 1250.00
Paid by UPI. Received with thanks.''',
    expectedType: DocumentType.invoice,
    doctor: Expect.found('Dr. S. Kumar'),
    hospital: Expect.found('Sri Lakshmi Clinic'),
    patient: Expect.found('Kavin'),
    date: Expect.found('2026-09-16'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [],
    labResults: [],
  ),

  // 16 -----------------------------------------------------------------
  MessyDoc(
    id: 'appointment_sms_booking',
    description:
        'Appointment confirmation (SMS style) that says "Booking '
        'confirmed" instead of "Appointment".',
    categories: [2, 8],
    text: r'''
Sri Murugan Hospital: Booking confirmed.
Patient: Kavin
Doctor: Dr. R. Priya (Cardiology)
Visit on: 05-Oct-2026, 11:15 AM, OPD Block B, Room 4
Booking ID: SMH-000123
Please carry previous reports. To reschedule call 0452-0000000.''',
    expectedType: DocumentType.appointment,
    doctor: Expect.found('Dr. R. Priya'),
    hospital: Expect.found('Sri Murugan Hospital'),
    patient: Expect.found('Kavin'),
    date: Expect.found('2026-10-05'),
    diagnosis: Expect.missing(),
    followUp: Expect.ignore(),
    medicines: [],
  ),

  // 17 -----------------------------------------------------------------
  MessyDoc(
    id: 'opd_note_no_diagnosis',
    description:
        'OPD note with C/O, O/E, Adv: and NO diagnosis; dotted '
        'date; non-drug advice mixed with medicines.',
    categories: [2, 3, 4, 8],
    text: r'''
Kaveri Family Clinic
Dr. M. Fathima MBBS DGO
Name: Test Patient   F/32      Date: 19.09.2026
C/O cough x 1 wk, mild fever x 2 days
O/E: Temp 99.4 F, BP 118/76, SpO2 98%, chest clear
Adv:
Syp Ascoril LS  5ml  TDS x 5d
Tab Levocetirizine 5mg  HS x 5d
Steam inhalation BD
Warm saline gargles
Review SOS''',
    expectedType: DocumentType.doctorVisit,
    doctor: Expect.found('Dr. M. Fathima'),
    hospital: Expect.found('Kaveri Family Clinic'),
    patient: Expect.found('Test Patient'),
    date: Expect.found('2026-09-19'),
    diagnosis: Expect.missing(),
    // "Review SOS" = come back if needed; not a date or interval.
    followUp: Expect.ignore(),
    medicines: [
      ExpectedMedicine(
        nameKey: 'ascoril',
        dosage: Expect.found('5ml'),
        frequency: Expect.found('TDS'),
        duration: Expect.found('5d'),
        instructions: Expect.missing(),
      ),
      ExpectedMedicine(
        nameKey: 'levocetirizine',
        dosage: Expect.found('5mg'),
        frequency: Expect.found('HS'),
        duration: Expect.found('5d'),
        instructions: Expect.missing(),
      ),
    ],
  ),

  // 18 -----------------------------------------------------------------
  MessyDoc(
    id: 'vitals_fragment_type_unclear',
    description:
        'Fragment with vitals and one sugar value; type genuinely '
        'unclear. Only a patient name.',
    categories: [4, 8],
    typeClear: false,
    text: r'''
Name: Kavin
BP 130/84    Pulse 78
Wt 72 kg
Sugar (F) 118
Next 2 wks''',
    expectedType: DocumentType.other,
    doctor: Expect.missing(),
    hospital: Expect.missing(),
    patient: Expect.found('Kavin'),
    date: Expect.missing(),
    diagnosis: Expect.missing(),
    followUp: Expect.found('2 wks'),
    medicines: [],
  ),

  // 19 -----------------------------------------------------------------
  MessyDoc(
    id: 'rx_photo_skewed_lines',
    description:
        'Photographed prescription: stray characters, extra '
        'spaces, medicine lines wrapped across lines, spaced-out date.',
    categories: [1, 3, 6, 10],
    fromOcr: true,
    text: r'''
.  ' ~ |||| ,,
     Dr . A . Mehta    M.B.B.S
  Sunrise   Health  Centre   -  Ph 0000
Name  Kavin        Date 2 7 / 0 8 / 2026
Rx
Tab  Amoxyclav  625     1-0-1
x 5 d    after
food
Tab Pan  40  OD  bef ore  food
x  5d
Syp  Crocin  5 ml  SOS
'' ~ _ |''',
    expectedType: DocumentType.prescription,
    doctor: Expect.found('Dr. A. Mehta'),
    hospital: Expect.found('Sunrise Health Centre'),
    patient: Expect.found('Kavin'),
    date: Expect.uncertain('2026-08-27'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [
      ExpectedMedicine(
        nameKey: 'amoxyclav',
        dosage: Expect.found('625'),
        frequency: Expect.found('1-0-1'),
        duration: Expect.found('5d'),
        instructions: Expect.found('after food'),
      ),
      ExpectedMedicine(
        nameKey: 'pan',
        dosage: Expect.found('40'),
        frequency: Expect.found('OD'),
        duration: Expect.found('5d'),
        instructions: Expect.uncertain('before food'),
      ),
      ExpectedMedicine(
        nameKey: 'crocin',
        dosage: Expect.found('5 ml'),
        frequency: Expect.found('SOS'),
        duration: Expect.missing(),
        instructions: Expect.missing(),
      ),
    ],
  ),

  // 20 -----------------------------------------------------------------
  MessyDoc(
    id: 'lab_pipe_no_patient_2digit_year',
    description:
        'Pipe table with an extra Flag column; 2-digit year; '
        'patient name and doctor absent.',
    categories: [2, 4, 7],
    text: r'''
ARUL CLINICAL LABORATORY, Namakkal
Sample ID: AC-0000-26    Date: 22/09/26
Investigation | Result | Flag | Unit | Reference Range
Fasting Plasma Glucose | 142 | H | mg/dL | 70 - 100
Serum Creatinine | 0.9 | | mg/dL | 0.7 - 1.3
Blood Urea | 24 | | mg/dL | 15 - 40
Serum Uric Acid | 7.9 | H | mg/dL | 3.5 - 7.2
Lab Technician: R. Devi''',
    expectedType: DocumentType.labReport,
    doctor: Expect.missing(),
    hospital: Expect.found('Arul Clinical Laboratory'),
    patient: Expect.missing(),
    date: Expect.found('2026-09-22'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [],
    labResults: [
      ExpectedLab(nameKey: 'glucose', value: '142', unit: 'mg/dL', range: '70 - 100'),
      ExpectedLab(nameKey: 'creatinine', value: '0.9', unit: 'mg/dL', range: '0.7 - 1.3'),
      ExpectedLab(nameKey: 'urea', value: '24', unit: 'mg/dL', range: '15 - 40'),
      ExpectedLab(nameKey: 'uric', value: '7.9', unit: 'mg/dL', range: '3.5 - 7.2'),
    ],
  ),

  // 21 -----------------------------------------------------------------
  MessyDoc(
    id: 'followup_visit_ordinal_date',
    description:
        'Follow-up consultation with "Diagnosis:", ordinal date '
        '"1st Oct 2026" and explicit next-visit date.',
    categories: [2, 3],
    text: r'''
Sunrise Health Centre - Endocrine OPD
Follow-up Consultation
Dr. K. Senthil MD, DM (Endo)
Patient: Kavin       Visit date: 1st Oct 2026
Diagnosis: Hypothyroidism
TSH 6.8 (07-Sep-2026). Feels tired, weight stable.
Plan: Continue Tab Thyronorm 50 mcg OD before food (empty stomach)
Repeat TSH after 6 weeks.
Next visit: 15/12/2026''',
    expectedType: DocumentType.doctorVisit,
    doctor: Expect.found('Dr. K. Senthil'),
    hospital: Expect.found('Sunrise Health Centre'),
    patient: Expect.found('Kavin'),
    date: Expect.found('2026-10-01'),
    diagnosis: Expect.found('Hypothyroidism'),
    followUp: Expect.found('2026-12-15'),
    medicines: [
      ExpectedMedicine(
        nameKey: 'thyronorm',
        dosage: Expect.found('50 mcg'),
        frequency: Expect.found('OD'),
        duration: Expect.missing(),
        instructions: Expect.found('before food'),
      ),
    ],
  ),

  // 22 -----------------------------------------------------------------
  MessyDoc(
    id: 'rx_paediatric_syrups',
    description:
        'Paediatric prescription: syrups, 1-1-1, TDS, SOS, '
        'month-first written date, no "Prescription" heading.',
    categories: [1, 2, 3],
    text: r'''
CHILD CARE CLINIC
Dr. T. Selvi MD (Paed)
Child: Arjun     Age: 4 yrs    Wt: 16 kg
Sept 18, 2026
Rx
Syp Amoxicillin (125mg/5ml)   5ml  TDS  x 5d  after food
Syp Ambroxol   2.5ml   1-1-1   x 5 days
Syp Paracetamol (250mg/5ml)   5ml   SOS for fever above 100 F
Review after 3 days''',
    expectedType: DocumentType.prescription,
    doctor: Expect.found('Dr. T. Selvi'),
    hospital: Expect.found('Child Care Clinic'),
    patient: Expect.found('Arjun'),
    date: Expect.found('2026-09-18'),
    diagnosis: Expect.missing(),
    followUp: Expect.found('after 3 days'),
    medicines: [
      ExpectedMedicine(
        nameKey: 'amoxicillin',
        dosage: Expect.found('5ml'),
        frequency: Expect.found('TDS'),
        duration: Expect.found('5d'),
        instructions: Expect.found('after food'),
      ),
      ExpectedMedicine(
        nameKey: 'ambroxol',
        dosage: Expect.found('2.5ml'),
        frequency: Expect.found('1-1-1'),
        duration: Expect.found('5 days'),
        instructions: Expect.missing(),
      ),
      ExpectedMedicine(
        nameKey: 'paracetamol',
        dosage: Expect.found('5ml'),
        frequency: Expect.found('SOS'),
        duration: Expect.missing(),
        instructions: Expect.found('for fever above 100 F'),
      ),
    ],
  ),

  // 23 -----------------------------------------------------------------
  MessyDoc(
    id: 'rx_two_pages_investigations',
    description:
        'Two-page prescription: page 1 Rx, page 2 investigations '
        'advised (test names, no results) and diet advice.',
    categories: [1, 3, 8, 9],
    text: r'''
Dr. S. Kumar MBBS MD
Consultant Physician
Sri Lakshmi Clinic, Erode
Pt: Kavin    34/M    Date: 30-09-2026
Rx
Tab Metformin 500mg   BD   after food   x 1 month
Tab Rosuvas 10   HS   x 1 month
Tab Shelcal 500   OD   after lunch

Investigations advised:
FBS, PPBS, HbA1c
Lipid profile
Urine routine
Diet: avoid sugar, rice in small quantity, walk 30 min daily
Review after 1 month with reports''',
    expectedType: DocumentType.prescription,
    doctor: Expect.found('Dr. S. Kumar'),
    hospital: Expect.found('Sri Lakshmi Clinic'),
    patient: Expect.found('Kavin'),
    date: Expect.found('2026-09-30'),
    diagnosis: Expect.missing(),
    followUp: Expect.found('after 1 month'),
    medicines: [
      ExpectedMedicine(
        nameKey: 'metformin',
        dosage: Expect.found('500mg'),
        frequency: Expect.found('BD'),
        duration: Expect.found('1 month'),
        instructions: Expect.found('after food'),
      ),
      ExpectedMedicine(
        nameKey: 'rosuvas',
        dosage: Expect.found('10'),
        frequency: Expect.found('HS'),
        duration: Expect.found('1 month'),
        instructions: Expect.missing(),
      ),
      ExpectedMedicine(
        nameKey: 'shelcal',
        dosage: Expect.found('500'),
        frequency: Expect.found('OD'),
        duration: Expect.missing(),
        instructions: Expect.found('after lunch'),
      ),
    ],
    // Tests are only advised; there are no results.
    labResults: [],
  ),

  // 24 -----------------------------------------------------------------
  MessyDoc(
    id: 'sample_token_type_unclear',
    description:
        'Sample-collection token: has clinic, patient and date but '
        'no clear document type (not a report, bill or appointment).',
    categories: [4, 8],
    typeClear: false,
    fromOcr: true,
    text: r'''
SRI LAKSHMI CLINIC
Token: 23
Name: Kavin
Date: 30/09/2026
Sample: Blood   Fasting: Yes
Collect after 5 PM''',
    expectedType: DocumentType.other,
    doctor: Expect.missing(),
    hospital: Expect.found('Sri Lakshmi Clinic'),
    patient: Expect.found('Kavin'),
    date: Expect.found('2026-09-30'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [],
    labResults: [],
  ),

  // 25 -----------------------------------------------------------------
  MessyDoc(
    id: 'xray_no_date_no_hospital',
    description:
        'Chest X-ray with Impression; no date and no '
        'hospital/centre name.',
    categories: [4, 8],
    text: r'''
X-RAY CHEST PA VIEW
Patient: Test Patient    Age: 45    Sex: M
Trachea central. Cardiac silhouette normal.
Homogeneous opacity in right lower zone with air bronchogram.
Right costophrenic angle clear. Left lung clear.
Impression: Right lower lobe pneumonia.
Dr. L. Iyer, Radiologist''',
    expectedType: DocumentType.scan,
    doctor: Expect.found('Dr. L. Iyer'),
    hospital: Expect.missing(),
    patient: Expect.found('Test Patient'),
    date: Expect.missing(),
    diagnosis: Expect.found('Right lower lobe pneumonia'),
    followUp: Expect.missing(),
    medicines: [],
  ),

  // Next-visit date and time --------------------------------------------
  MessyDoc(
    id: 'appointment_opd_slip_time',
    description: 'Hospital OPD appointment slip: date and time on one line, token number, no clinical content.',
    categories: [2, 8],
    text: r'''
SAMPLETOWN GENERAL HOSPITAL
OPD APPOINTMENT SLIP
Patient: Test Patient   UHID: SGH-000777
Doctor: Dr. T. Kumar (Cardiology)
OPD Appointment 05-Nov-2026 Time 09:30
Token No: 21   Room 4
Please arrive 15 minutes early.''',
    expectedType: DocumentType.appointment,
    doctor: Expect.found('Dr. T. Kumar'),
    patient: Expect.found('Test Patient'),
    followUp: Expect.found('2026-11-05'),
    followUpTime: Expect.found('09:30'),
    diagnosis: Expect.missing(),
    medicines: [],
  ),
  MessyDoc(
    id: 'rx_review_on_date_at_time',
    description: 'Prescription with "Review on 13/10/26 at 11 AM" (Indian 2-digit year, time after the date).',
    categories: [1, 2],
    text: r'''
Dr. S. Kumar MBBS MD
Pt: Test Patient   Age/Sex: 52/M
Date: 28/09/2026
Rx
Tab Amlodipine 5 mg 1-0-0 x 15 days
Review on 13/10/26 at 11 AM''',
    expectedType: DocumentType.prescription,
    doctor: Expect.found('Dr. S. Kumar'),
    date: Expect.found('2026-09-28'),
    followUp: Expect.found('2026-10-13'),
    followUpTime: Expect.found('11:00'),
    diagnosis: Expect.missing(),
  ),
  MessyDoc(
    id: 'rx_next_visit_after_weeks',
    description: 'Prescription with "Next visit: after 2 weeks" and a consultation time that is NOT a visit time.',
    categories: [2],
    text: r'''
Dr. S. Kumar MBBS MD
Pt: Test Patient   Age/Sex: 52/M
Date: 28/09/2026   Time: 10:15 AM
Rx
Tab Amlodipine 5 mg 1-0-0 x 15 days
Next visit: after 2 weeks''',
    expectedType: DocumentType.prescription,
    doctor: Expect.found('Dr. S. Kumar'),
    date: Expect.found('2026-09-28'),
    followUp: Expect.found('2 weeks'),
    followUpTime: Expect.missing(),
    diagnosis: Expect.missing(),
  ),
  MessyDoc(
    id: 'lab_times_not_visit_time',
    description: 'Lab report with sample collection, report and print times: none of them is a visit time.',
    categories: [2],
    text: r'''
SAMPLETOWN DIAGNOSTICS
Patient: Test Patient   Age: 40 Y   Sex: M
Collected on: 12/10/2026 08:15 AM
Reported on: 12/10/2026 04:30 PM
Printed on: 12/10/2026 16:45 hrs
Test Result Unit Reference
Haemoglobin 13.5 g/dL 13.0-17.0''',
    expectedType: DocumentType.labReport,
    patient: Expect.found('Test Patient'),
    followUp: Expect.missing(),
    followUpTime: Expect.missing(),
    diagnosis: Expect.missing(),
  ),
];
