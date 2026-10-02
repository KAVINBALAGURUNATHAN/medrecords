// TESTING/DEBUGGING ONLY: HELD-OUT corpus for the messy-document benchmark.
//
// Purpose: measure extractors on documents they were NOT tuned on. The
// ground truth below was written purely from each document's text, without
// looking at any extractor code, the tuning corpora, or benchmark reports.
//
// Synthetic data only. Every person, clinic, lab, ID and phone number is
// fictional.
//
// RULE: this file must NOT be used to tune extractors. Do not adjust
// extraction rules, prompts or heuristics to make these documents pass;
// only run them to measure. If a document here is used for tuning, it stops
// being held-out and must be replaced.

import 'package:medrecords/features/documents/domain/document_type.dart';

import 'schema.dart';

const heldOutCorpus = <MessyDoc>[
  // ---------------------------------------------------------------- Rx 1
  MessyDoc(
    id: 'ho_rx_clinic_slip_columns',
    description: 'Printed clinic slip, Rx table with columns, A/F B/F codes, Dx line, review after N days.',
    categories: [1, 5],
    text: r'''SAMPLETOWN FAMILY CLINIC
Dr. R. Mockwell                         Clinic Timings: 9 AM - 1 PM
MBBS, MD (General Medicine)             Ph: 00000 11111
Reg. No. TEST/0000/R
No. 12, Placeholder Street, Sampletown
---------------------------------------------------------------
Patient: Arun Testkumar          Age/Sex: 34 / M       Date: 14/09/2026
Wt: 72 kg   Temp: 100.4 F   BP: 124/80
Dx: Acute pharyngitis
Rx
  Medicine                         Dose      When         Days
1 Tab. Azithromycin 500 mg        1-0-0      A/F        x 3 days
2 Tab. Paracetamol 650 mg         1-1-1      A/F        x 5 days
3 Syp. Dextromethorphan 10 ml     TDS        A/F        x 5 days
4 Cap. Pantoprazole 40 mg         1-0-0      B/F        x 5 days
Adv: Warm saline gargles. Plenty of oral fluids.
Review after 5 days.
                                              (Signature)
                                              Dr. R. Mockwell''',
    expectedType: DocumentType.prescription,
    doctor: Expect.found('Dr. R. Mockwell'),
    hospital: Expect.found('Sampletown Family Clinic'),
    patient: Expect.found('Arun Testkumar'),
    date: Expect.found('2026-09-14'),
    diagnosis: Expect.found('Acute pharyngitis'),
    followUp: Expect.found('5 days'),
    medicines: [
      ExpectedMedicine(
        nameKey: 'azithromycin',
        dosage: Expect.found('500 mg'),
        frequency: Expect.found('1-0-0'),
        duration: Expect.found('3 days'),
        instructions: Expect.found('A/F'),
      ),
      ExpectedMedicine(
        nameKey: 'paracetamol',
        dosage: Expect.found('650 mg'),
        frequency: Expect.found('1-1-1'),
        duration: Expect.found('5 days'),
        instructions: Expect.found('A/F'),
      ),
      ExpectedMedicine(
        nameKey: 'dextromethorphan',
        dosage: Expect.found('10 ml'),
        frequency: Expect.found('TDS'),
        duration: Expect.found('5 days'),
        instructions: Expect.found('A/F'),
      ),
      ExpectedMedicine(
        nameKey: 'pantoprazole',
        dosage: Expect.found('40 mg'),
        frequency: Expect.found('1-0-0'),
        duration: Expect.found('5 days'),
        instructions: Expect.found('B/F'),
      ),
    ],
    labResults: [],
  ),

  // ---------------------------------------------------------------- Rx 2
  MessyDoc(
    id: 'ho_rx_no_heading_bilingual',
    description: 'Prescription with no clinic heading or Rx marker, doctor only in footer stamp, one Tamil-English line.',
    categories: [1, 5, 6, 10],
    text: r'''Name: Selvi Mockraj      Age: 29 F
02-08-2026
T. Cetirizine 10mg            0-0-1  HS    5 days
T. Montelukast 10 mg          0-0-1        for 1 week
Syp. Ambroxol 5 ml            TDS          for 5 days
Tab Vitamin C 500 mg - காலை 1 இரவு 1 (1-0-1) சாப்பிட்ட பின் / after food - 10 days
Steam inhalation twice daily
Avoid cold drinks / ice cream
----------------------------
Dr. K. Fakenathan, MBBS, DCH
Reg No. TN-00000-TEST''',
    expectedType: DocumentType.prescription,
    doctor: Expect.found('Dr. K. Fakenathan'),
    hospital: Expect.missing(),
    patient: Expect.found('Selvi Mockraj'),
    date: Expect.found('2026-08-02'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [
      ExpectedMedicine(
        nameKey: 'cetirizine',
        dosage: Expect.found('10mg'),
        frequency: Expect.found('0-0-1'),
        duration: Expect.found('5 days'),
      ),
      ExpectedMedicine(
        nameKey: 'montelukast',
        dosage: Expect.found('10 mg'),
        frequency: Expect.found('0-0-1'),
        duration: Expect.found('1 week'),
        instructions: Expect.missing(),
      ),
      ExpectedMedicine(
        nameKey: 'ambroxol',
        dosage: Expect.found('5 ml'),
        frequency: Expect.found('TDS'),
        duration: Expect.found('5 days'),
        instructions: Expect.missing(),
      ),
      ExpectedMedicine(
        nameKey: 'vitamin c',
        dosage: Expect.found('500 mg'),
        frequency: Expect.found('1-0-1'),
        duration: Expect.found('10 days'),
        instructions: Expect.found('after food'),
      ),
    ],
    labResults: [],
  ),

  // ---------------------------------------------------------------- Rx 3
  MessyDoc(
    id: 'ho_rx_two_doctors_ordinal_date',
    description: 'Letterhead consultant plus a "Referred by" doctor; date written "3rd Oct 2025"; Diagnosis label; review after 1 month.',
    categories: [1, 3, 4, 5],
    text: r'''TESTVILLE HEART & DIABETES CENTRE
Dr. P. Samplesh  MD, DM (Cardiology)
Consultant Cardiologist
14/2 Mockingbird Road, Testville - 600000 | Ph 00000 22222
Referred by: Dr. L. Dummyan, MBBS (Family Physician)
Patient : Ramesh Notreal                     3rd Oct 2025
Age : 58 Yrs   Sex : Male   OP No : TV-OP-000123
BP 156/94 mmHg   PR 82/min   FBS 168 mg/dL
Diagnosis: Hypertension with Type 2 Diabetes Mellitus
Rx
1) Tab. Telmisartan 40 mg       1-0-0     x 30 days
2) Tab. Metformin 500 mg        BD        after food    x 30 days
3) Tab. Atorvastatin 10 mg      HS        x 30 days
4) Tab. Aspirin 75 mg           0-1-0     A/F    x 30 days
Adv: Salt restriction < 5 g/day, brisk walk 30 min daily.
Review after 1 month with FBS, PPBS, lipid profile.
Dr. P. Samplesh''',
    expectedType: DocumentType.prescription,
    doctor: Expect.found('Dr. P. Samplesh'),
    hospital: Expect.found('Testville Heart & Diabetes Centre'),
    patient: Expect.found('Ramesh Notreal'),
    date: Expect.found('2025-10-03'),
    diagnosis: Expect.found('Hypertension with Type 2 Diabetes Mellitus'),
    followUp: Expect.found('1 month'),
    medicines: [
      ExpectedMedicine(
        nameKey: 'telmisartan',
        dosage: Expect.found('40 mg'),
        frequency: Expect.found('1-0-0'),
        duration: Expect.found('30 days'),
        instructions: Expect.missing(),
      ),
      ExpectedMedicine(
        nameKey: 'metformin',
        dosage: Expect.found('500 mg'),
        frequency: Expect.found('BD'),
        duration: Expect.found('30 days'),
        instructions: Expect.found('after food'),
      ),
      ExpectedMedicine(
        nameKey: 'atorvastatin',
        dosage: Expect.found('10 mg'),
        frequency: Expect.found('HS'),
        duration: Expect.found('30 days'),
        instructions: Expect.missing(),
      ),
      ExpectedMedicine(
        nameKey: 'aspirin',
        dosage: Expect.found('75 mg'),
        frequency: Expect.found('0-1-0'),
        duration: Expect.found('30 days'),
        instructions: Expect.found('A/F'),
      ),
    ],
    labResults: null,
  ),

  // ---------------------------------------------------------------- Rx 4
  MessyDoc(
    id: 'ho_rx_dob_trap',
    description: 'Prescription where D.O.B (1961) appears before the visit date; injection with weekly frequency; next visit as a date.',
    categories: [1, 3, 5],
    text: r'''MOCKINGBIRD MULTISPECIALITY CLINIC
Endocrinology & Thyroid OPD
Patient Name : Meena Placeholder
D.O.B : 12/05/1961        Age : 65 Y        Gender : F
UHID : MMC-0000-4471
Date : 21.09.2026
Consultant : Dr. S. Exampleraj, MD, DNB (Endo)
Diagnosis: Hypothyroidism, Vitamin B12 deficiency
Rx
Inj. Vitamin B12 1500 mcg IM   once weekly   x 4 weeks
Tab. Levothyroxine 50 mcg      1-0-0   B/F (empty stomach)   for 6 weeks
Tab. Calcium + Vitamin D3      0-1-0   A/F   x 1 month
Next visit: 02/11/2026 with TSH report
Dr. S. Exampleraj''',
    expectedType: DocumentType.prescription,
    doctor: Expect.found('Dr. S. Exampleraj'),
    hospital: Expect.found('Mockingbird Multispeciality Clinic'),
    patient: Expect.found('Meena Placeholder'),
    date: Expect.found('2026-09-21'),
    diagnosis: Expect.found('Hypothyroidism, Vitamin B12 deficiency'),
    followUp: Expect.found('2026-11-02'),
    medicines: [
      ExpectedMedicine(
        nameKey: 'b12',
        dosage: Expect.found('1500 mcg'),
        frequency: Expect.found('once weekly'),
        duration: Expect.found('4 weeks'),
      ),
      ExpectedMedicine(
        nameKey: 'levothyroxine',
        dosage: Expect.found('50 mcg'),
        frequency: Expect.found('1-0-0'),
        duration: Expect.found('6 weeks'),
        instructions: Expect.found('B/F'),
      ),
      ExpectedMedicine(
        nameKey: 'calcium',
        frequency: Expect.found('0-1-0'),
        duration: Expect.found('1 month'),
        instructions: Expect.found('A/F'),
      ),
    ],
    labResults: [],
  ),

  // ---------------------------------------------------------------- Rx 5
  MessyDoc(
    id: 'ho_rx_dental_compact',
    description: 'Dental prescription, compact one-line meds (5D, SOS, no duration), US-style "Sep 7, 2026" date.',
    categories: [1, 3, 5, 6],
    text: r'''Sampletown Dental Care
Dr. N. Testwala BDS, MDS (Endodontics)
Sep 7, 2026
Pt: Rahul Fiction  /  41 M
C/O pain lower left back tooth, swelling x 2 days
Dx: Periapical abscess 36
Rx
Cap Amoxicillin 500mg TDS 5D
Tab Ibuprofen 400mg SOS (not more than 3/day)
Chlorhexidine mouthwash 10 ml BD x 1 week
RCT 36 planned. Review after 3 days.''',
    expectedType: DocumentType.prescription,
    doctor: Expect.found('Dr. N. Testwala'),
    hospital: Expect.found('Sampletown Dental Care'),
    patient: Expect.found('Rahul Fiction'),
    date: Expect.found('2026-09-07'),
    diagnosis: Expect.found('Periapical abscess 36'),
    followUp: Expect.found('3 days'),
    medicines: [
      ExpectedMedicine(
        nameKey: 'amoxicillin',
        dosage: Expect.found('500mg'),
        frequency: Expect.found('TDS'),
        duration: Expect.found('5D'),
      ),
      ExpectedMedicine(
        nameKey: 'ibuprofen',
        dosage: Expect.found('400mg'),
        frequency: Expect.found('SOS'),
        duration: Expect.missing(),
      ),
      ExpectedMedicine(
        nameKey: 'chlorhexidine',
        dosage: Expect.found('10 ml'),
        frequency: Expect.found('BD'),
        duration: Expect.found('1 week'),
      ),
    ],
    labResults: [],
  ),

  // ---------------------------------------------------------------- Lab 1
  MessyDoc(
    id: 'ho_lab_cbc_pipe_flags',
    description: 'CBC as a pipe table, Result before Range, H/L flag column, Sample Collected On / Reported On pair (same day), two doctors.',
    categories: [2, 3, 4],
    text: r'''TESTVILLE DIAGNOSTICS LAB
NABL-TEST-0000 | Ph: 00000 33333 | Testville
Patient Name : Vikram Sampleson        | Age/Gender : 45 Y / Male
Referred By  : Dr. A. Notreal          | Lab ID : TDL-26-000918
Sample Collected On : 18/09/2026 08:12 AM
Reported On         : 18/09/2026 05:40 PM
COMPLETE BLOOD COUNT
| Test                    | Result | Flag | Units        | Bio. Ref. Interval |
|-------------------------|--------|------|--------------|--------------------|
| Haemoglobin             | 11.2   | L    | g/dL         | 13.0 - 17.0        |
| Total Leucocyte Count   | 11800  | H    | cells/cumm   | 4000 - 11000       |
| RBC Count               | 4.1    | L    | million/cumm | 4.5 - 5.5          |
| PCV                     | 36.5   | L    | %            | 40 - 50            |
| Platelet Count          | 2.1    |      | lakhs/cumm   | 1.5 - 4.1          |
-- End of Report --
Dr. M. Fauxpath, MD (Pathology)
Consultant Pathologist''',
    expectedType: DocumentType.labReport,
    doctor: Expect.ignore(),
    hospital: Expect.found('Testville Diagnostics Lab'),
    patient: Expect.found('Vikram Sampleson'),
    date: Expect.found('2026-09-18'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [],
    labResults: [
      ExpectedLab(nameKey: 'haemoglobin', value: '11.2', unit: 'g/dL', range: '13.0 - 17.0'),
      ExpectedLab(nameKey: 'leucocyte', value: '11800', unit: 'cells/cumm', range: '4000 - 11000'),
      ExpectedLab(nameKey: 'rbc', value: '4.1', unit: 'million/cumm', range: '4.5 - 5.5'),
      ExpectedLab(nameKey: 'pcv', value: '36.5', unit: '%', range: '40 - 50'),
      ExpectedLab(nameKey: 'platelet', value: '2.1', unit: 'lakhs/cumm', range: '1.5 - 4.1'),
    ],
  ),

  // ---------------------------------------------------------------- Lab 2
  MessyDoc(
    id: 'ho_lab_range_first_method',
    description: 'Biochemistry with Method column and Reference Range BEFORE the observed value; Ref. Dr. SELF (no doctor).',
    categories: [2, 6, 8],
    text: r'''Sampletown Path Labs
Biochemistry Section
Name: Divya Testpriya             Age: 38 Yrs   Sex: F
Ref. Dr.: SELF                    Registered on: 05/09/2026
Investigation          Method          Reference Range    Units    Observed Value
Fasting Blood Sugar    Hexokinase      70 - 100           mg/dL    126
HbA1c                  HPLC            4.0 - 5.6          %        7.4
Serum Creatinine       Jaffe Kinetic   0.6 - 1.1          mg/dL    0.9
Serum Uric Acid        Uricase         2.6 - 6.0          mg/dL    6.8
Note: HbA1c >= 6.5 % is suggestive of diabetes (ADA).
Authorised Signatory''',
    expectedType: DocumentType.labReport,
    doctor: Expect.missing(),
    hospital: Expect.found('Sampletown Path Labs'),
    patient: Expect.found('Divya Testpriya'),
    date: Expect.found('2026-09-05'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [],
    labResults: [
      ExpectedLab(nameKey: 'fasting', value: '126', unit: 'mg/dL', range: '70 - 100'),
      ExpectedLab(nameKey: 'hba1c', value: '7.4', unit: '%', range: '4.0 - 5.6'),
      ExpectedLab(nameKey: 'creatinine', value: '0.9', unit: 'mg/dL', range: '0.6 - 1.1'),
      ExpectedLab(nameKey: 'uric', value: '6.8', unit: 'mg/dL', range: '2.6 - 6.0'),
    ],
  ),

  // ---------------------------------------------------------------- Lab 3
  MessyDoc(
    id: 'ho_lab_multipage_wrapped_name',
    description: 'Two-page lipid + LFT report, header block repeated on page 2, one test name wrapped over two lines, "<200" style ranges.',
    categories: [2, 8],
    text: r'''MOCKWELL CLINICAL LABORATORY
Patient : Gopal Imaginary          Age/Sex : 52/M
Lab No  : MCL/26/08/4410           Sample Date : 11/08/2026
Referred By : Dr. T. Pretendra
LIPID PROFILE (Fasting)
Test Name                    Result     Unit      Biological Ref. Range
Total Cholesterol            212        mg/dL     <200
Triglycerides                180        mg/dL     <150
HDL Cholesterol              38         mg/dL     >40
LDL Cholesterol              138        mg/dL     <100
VLDL Cholesterol             36         mg/dL     2 - 30
Page 1 of 2

MOCKWELL CLINICAL LABORATORY
Patient : Gopal Imaginary          Age/Sex : 52/M
Lab No  : MCL/26/08/4410           Sample Date : 11/08/2026
Referred By : Dr. T. Pretendra
LIVER FUNCTION TEST
Test Name                    Result     Unit      Biological Ref. Range
Total Bilirubin              0.8        mg/dL     0.2 - 1.2
Alanine Aminotransferase
(ALT/SGPT)                   54         U/L       0 - 45
Alkaline Phosphatase         96         U/L       40 - 129
Serum Albumin                4.2        g/dL      3.5 - 5.2
*** End of Report ***
Dr. B. Labwright, MD (Pathology)
Page 2 of 2''',
    expectedType: DocumentType.labReport,
    doctor: Expect.ignore(),
    hospital: Expect.found('Mockwell Clinical Laboratory'),
    patient: Expect.found('Gopal Imaginary'),
    date: Expect.found('2026-08-11'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [],
    labResults: [
      ExpectedLab(nameKey: 'total cholesterol', value: '212', unit: 'mg/dL', range: '<200'),
      ExpectedLab(nameKey: 'triglycerides', value: '180', unit: 'mg/dL', range: '<150'),
      ExpectedLab(nameKey: 'hdl', value: '38', unit: 'mg/dL', range: '>40'),
      ExpectedLab(nameKey: 'ldl', value: '138', unit: 'mg/dL', range: '<100'),
      ExpectedLab(nameKey: 'vldl', value: '36', unit: 'mg/dL', range: '2 - 30'),
      ExpectedLab(nameKey: 'bilirubin', value: '0.8', unit: 'mg/dL', range: '0.2 - 1.2'),
      ExpectedLab(nameKey: 'alanine', value: '54', unit: 'U/L', range: '0 - 45'),
      ExpectedLab(nameKey: 'alkaline', value: '96', unit: 'U/L', range: '40 - 129'),
      ExpectedLab(nameKey: 'albumin', value: '4.2', unit: 'g/dL', range: '3.5 - 5.2'),
    ],
  ),

  // ---------------------------------------------------------------- Lab 4
  MessyDoc(
    id: 'ho_lab_thyroid_reference_table_trap',
    description: 'Thyroid profile followed by explanatory pregnancy-range and interpretation tables that must NOT be read as results.',
    categories: [2, 6],
    text: r'''PLACEHOLDER DIAGNOSTICS
Immunoassay Division
Name : Kavya Notaperson     Age : 31 Years     Sex : Female
Ref  : Dr. J. Imaginath
Collected : 22/09/2026 07:50     Reported : 22/09/2026 14:05
THYROID PROFILE (T3, T4, TSH) - CLIA
Parameter        Value     Unit       Reference Interval
T3 Total         1.12      ng/mL      0.80 - 2.00
T4 Total         7.9       ug/dL      5.1 - 14.1
TSH              6.84      uIU/mL     0.27 - 4.20
Interpretation:
Reference ranges for TSH in pregnancy (uIU/mL)
Trimester        TSH
1st Trimester    0.1 - 2.5
2nd Trimester    0.2 - 3.0
3rd Trimester    0.3 - 3.0
TSH      T4        Suggested condition
High     Normal    Subclinical hypothyroidism
High     Low       Primary hypothyroidism
Low      High      Hyperthyroidism
Values to be correlated clinically.
Lab Incharge''',
    expectedType: DocumentType.labReport,
    doctor: Expect.found('Dr. J. Imaginath'),
    hospital: Expect.found('Placeholder Diagnostics'),
    patient: Expect.found('Kavya Notaperson'),
    date: Expect.found('2026-09-22'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [],
    labResults: [
      ExpectedLab(nameKey: 't3', value: '1.12', unit: 'ng/mL', range: '0.80 - 2.00'),
      ExpectedLab(nameKey: 't4', value: '7.9', unit: 'ug/dL', range: '5.1 - 14.1'),
      ExpectedLab(nameKey: 'tsh', value: '6.84', unit: 'uIU/mL', range: '0.27 - 4.20'),
    ],
  ),

  // ---------------------------------------------------------------- Lab 5
  MessyDoc(
    id: 'ho_lab_urine_space_aligned',
    description: 'Urine routine, space-aligned, qualitative results (Nil, Pale yellow), "/hpf" ranges, no doctor named.',
    categories: [2, 6],
    text: r'''SAMPLETOWN COMMUNITY HEALTH LAB
URINE ROUTINE EXAMINATION
Patient   Rohan Fakely                  Age  9 Y   Sex  M
Sample    Urine (mid-stream)            Date of Report  30-Jul-2026
PHYSICAL EXAMINATION
Colour               Pale Yellow
Appearance           Slightly turbid
Specific Gravity     1.020          1.005 - 1.030
CHEMICAL EXAMINATION
pH                   6.0            4.6 - 8.0
Protein              Nil            Nil
Glucose              Nil            Nil
MICROSCOPY
Pus Cells            8 - 10 /hpf    0 - 5
Epithelial Cells     2 - 3 /hpf     0 - 5
Checked by: Lab Technician''',
    expectedType: DocumentType.labReport,
    doctor: Expect.missing(),
    hospital: Expect.found('Sampletown Community Health Lab'),
    patient: Expect.found('Rohan Fakely'),
    date: Expect.found('2026-07-30'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [],
    labResults: [
      ExpectedLab(nameKey: 'colour', value: 'Pale Yellow'),
      ExpectedLab(nameKey: 'appearance', value: 'Slightly turbid'),
      ExpectedLab(nameKey: 'specific gravity', value: '1.020', range: '1.005 - 1.030'),
      ExpectedLab(nameKey: 'ph', value: '6.0', range: '4.6 - 8.0'),
      ExpectedLab(nameKey: 'protein', value: 'Nil', range: 'Nil'),
      ExpectedLab(nameKey: 'glucose', value: 'Nil', range: 'Nil'),
      ExpectedLab(nameKey: 'pus', value: '8 - 10', unit: '/hpf', range: '0 - 5'),
      ExpectedLab(nameKey: 'epithelial', value: '2 - 3', unit: '/hpf', range: '0 - 5'),
    ],
  ),

  // ---------------------------------------------------------------- Imaging 1
  MessyDoc(
    id: 'ho_usg_abdomen_impression',
    description: 'USG abdomen with organ-wise findings and IMPRESSION (not labelled diagnosis), referring doctor + sonologist.',
    categories: [4, 9],
    text: r'''TESTVILLE IMAGING CENTRE
ULTRASOUND - WHOLE ABDOMEN
Name: Lakshmi Mockup        Age/Sex: 47/F        Date: 09/09/2026
Ref. by: Dr. E. Notarealdoc
LIVER       : Normal in size (14.2 cm). Diffusely increased echogenicity.
              No focal lesion. IHBR not dilated.
GALL BLADDER: Distended. Multiple calculi, largest 8 mm. Wall normal (2 mm).
CBD         : 4 mm, normal.
PANCREAS    : Head and body normal. Tail obscured by bowel gas.
SPLEEN      : 10.1 cm, normal.
KIDNEYS     : RK 10.2 x 4.4 cm, LK 10.5 x 4.8 cm. Normal CMD. No calculus.
BLADDER     : Well distended, normal.
IMPRESSION:
* Grade I fatty liver.
* Cholelithiasis without features of cholecystitis.
Suggested clinical correlation.
Dr. V. Echoman, DMRD
Consultant Radiologist''',
    expectedType: DocumentType.scan,
    doctor: Expect.ignore(),
    hospital: Expect.found('Testville Imaging Centre'),
    patient: Expect.found('Lakshmi Mockup'),
    date: Expect.found('2026-09-09'),
    diagnosis: Expect.ignore(),
    followUp: Expect.missing(),
    medicines: [],
    labResults: [],
  ),

  // ---------------------------------------------------------------- Imaging 2
  MessyDoc(
    id: 'ho_ct_brain_single_radiologist',
    description: 'CT brain plain, yyyy/mm/dd exam date, only one doctor (radiologist), referred from Casualty.',
    categories: [3, 4, 9],
    text: r'''SAMPLETOWN SCAN & RESEARCH CENTRE
Dept. of Radiology - Computed Tomography
Patient Name: Harish Testdas      Age: 67 Y / M      Exam Date: 2026/08/27
Referred From: Casualty            Study: CT BRAIN (PLAIN)
Technique: Axial 5 mm sections from base of skull to vertex.
Findings:
Small chronic lacunar infarct in the left gangliocapsular region.
Periventricular white matter hypodensities - small vessel ischemic change.
No acute intracranial haemorrhage. No mass effect or midline shift.
Ventricles and sulci prominent, consistent with age-related atrophy.
Calvarium intact.
Impression:
No acute intracranial bleed.
Chronic left gangliocapsular lacunar infarct with small vessel ischemic changes.
Reported by:
Dr. F. Voxelson, MD (Radiodiagnosis)''',
    expectedType: DocumentType.scan,
    doctor: Expect.found('Dr. F. Voxelson'),
    hospital: Expect.found('Sampletown Scan & Research Centre'),
    patient: Expect.found('Harish Testdas'),
    date: Expect.found('2026-08-27'),
    diagnosis: Expect.ignore(),
    followUp: Expect.missing(),
    medicines: [],
    labResults: [],
  ),

  // ---------------------------------------------------------------- Discharge 1
  MessyDoc(
    id: 'ho_discharge_dengue_dated',
    description: 'Discharge summary with DOA/DOD plus an explicit signed date equal to DOD; Final Diagnosis; discharge meds; review after 1 week.',
    categories: [3, 5, 9],
    text: r'''TESTVILLE GENERAL HOSPITAL
DISCHARGE SUMMARY
Name : Anitha Samplekumari     Age/Sex : 26/F     IP No : TGH-IP-26-0912
DOA : 12/08/2026               DOD : 16/08/2026
Consultant : Dr. G. Testmurthy, MD (Gen Med)
Final Diagnosis : Dengue fever with thrombocytopenia (NS1 positive)
Presenting complaints: Fever x 4 days, myalgia, 2 episodes of vomiting.
Course in hospital: Managed with IV fluids and antipyretics. Platelet count
42,000 on admission, rose to 1,10,000 at discharge. No bleeding manifestations.
Condition at discharge: Afebrile, haemodynamically stable.
Medications on discharge:
1. Tab. Paracetamol 500 mg   1-1-1   x 3 days
2. Tab. Pantoprazole 40 mg   1-0-0   B/F   x 5 days
3. Tab. Domperidone 10 mg    SOS (for vomiting)
Advice: Oral fluids 3 L/day. Avoid NSAIDs.
Review in OPD after 1 week with CBC.
Date: 16/08/2026                         Dr. G. Testmurthy''',
    expectedType: DocumentType.dischargeSummary,
    doctor: Expect.found('Dr. G. Testmurthy'),
    hospital: Expect.found('Testville General Hospital'),
    patient: Expect.found('Anitha Samplekumari'),
    date: Expect.found('2026-08-16'),
    diagnosis: Expect.found('Dengue fever with thrombocytopenia (NS1 positive)'),
    followUp: Expect.found('1 week'),
    medicines: [
      ExpectedMedicine(
        nameKey: 'paracetamol',
        dosage: Expect.found('500 mg'),
        frequency: Expect.found('1-1-1'),
        duration: Expect.found('3 days'),
      ),
      ExpectedMedicine(
        nameKey: 'pantoprazole',
        dosage: Expect.found('40 mg'),
        frequency: Expect.found('1-0-0'),
        duration: Expect.found('5 days'),
        instructions: Expect.found('B/F'),
      ),
      ExpectedMedicine(
        nameKey: 'domperidone',
        dosage: Expect.found('10 mg'),
        frequency: Expect.found('SOS'),
        duration: Expect.missing(),
      ),
    ],
    labResults: null,
  ),

  // ---------------------------------------------------------------- Discharge 2
  MessyDoc(
    id: 'ho_discharge_surgical_ambiguous_date',
    description: 'Surgical discharge: admission/surgery/discharge dates only (doc date ambiguous), consultant vs anaesthetist, suture removal date.',
    categories: [3, 4, 5],
    text: r'''Sampletown Mission Hospital
Department of General Surgery
DISCHARGE SUMMARY
Patient Name      Imran Placeholder           Reg. No   SMH/2026/07/0331
Age / Sex         22 Yrs / Male
Date of Admission 03-07-2026    Date of Surgery 04-07-2026    Date of Discharge 06-07-2026
Consultant Surgeon : Dr. W. Scalpelton, MS
Anaesthetist       : Dr. Y. Gasman, DA
Diagnosis : Acute appendicitis
Procedure : Laparoscopic appendicectomy under GA (04-07-2026)
Post-op period uneventful. Tolerating oral diet. Port sites healthy.
Discharge Medication
Tab. Cefuroxime 500 mg                BD    A/F   x 5 days
Tab. Aceclofenac 100 mg + Paracetamol 325 mg   BD    after food   x 3 days
Tab. Rabeprazole 20 mg                OD    B/F   x 5 days
Suture removal on 13/07/2026 in surgical OPD.
Avoid lifting heavy weights for 4 weeks.''',
    expectedType: DocumentType.dischargeSummary,
    doctor: Expect.found('Dr. W. Scalpelton'),
    hospital: Expect.found('Sampletown Mission Hospital'),
    patient: Expect.found('Imran Placeholder'),
    date: Expect.ignore(),
    diagnosis: Expect.found('Acute appendicitis'),
    followUp: Expect.found('2026-07-13'),
    medicines: [
      ExpectedMedicine(
        nameKey: 'cefuroxime',
        dosage: Expect.found('500 mg'),
        frequency: Expect.found('BD'),
        duration: Expect.found('5 days'),
        instructions: Expect.found('A/F'),
      ),
      ExpectedMedicine(
        nameKey: 'aceclofenac',
        frequency: Expect.found('BD'),
        duration: Expect.found('3 days'),
        instructions: Expect.found('after food'),
      ),
      ExpectedMedicine(
        nameKey: 'rabeprazole',
        dosage: Expect.found('20 mg'),
        frequency: Expect.found('OD'),
        duration: Expect.found('5 days'),
        instructions: Expect.found('B/F'),
      ),
    ],
    labResults: null,
  ),

  // ---------------------------------------------------------------- OPD 1
  MessyDoc(
    id: 'ho_opd_ortho_with_dx',
    description: 'OPD consultation note with C/O, O/E, labelled Dx, short plan with two meds, F/U after 2 weeks.',
    categories: [5, 9],
    text: r'''Testville Ortho Clinic
OPD CONSULTATION NOTE
Date of visit: 15 Sep 2026                OPD No: TOC-5521
Patient: Radha Sampleton, 61 F
Consultant: Dr. O. Bonesworth, MS (Ortho)
C/O: Pain right knee x 3 months, worse on climbing stairs. Morning stiffness < 15 min.
O/E: Mild effusion (R) knee. Crepitus +. ROM 0-110 deg. No instability.
X-ray (R) knee (outside, dated 10/09/2026): reduced medial joint space, osteophytes.
Dx: Osteoarthritis (R) knee, Grade II
Plan:
- Quadriceps strengthening exercises, physiotherapy x 2 weeks
- Tab. Etoricoxib 60 mg OD A/F x 10 days
- Diclofenac gel local application TDS
- Weight reduction
F/U after 2 weeks.''',
    expectedType: DocumentType.doctorVisit,
    doctor: Expect.found('Dr. O. Bonesworth'),
    hospital: Expect.found('Testville Ortho Clinic'),
    patient: Expect.found('Radha Sampleton'),
    date: Expect.found('2026-09-15'),
    diagnosis: Expect.found('Osteoarthritis (R) knee, Grade II'),
    followUp: Expect.found('2 weeks'),
    medicines: [
      ExpectedMedicine(
        nameKey: 'etoricoxib',
        dosage: Expect.found('60 mg'),
        frequency: Expect.found('OD'),
        duration: Expect.found('10 days'),
        instructions: Expect.found('A/F'),
      ),
      ExpectedMedicine(
        nameKey: 'diclofenac',
        frequency: Expect.found('TDS'),
        duration: Expect.missing(),
      ),
    ],
    labResults: [],
  ),

  // ---------------------------------------------------------------- OPD 2
  MessyDoc(
    id: 'ho_opd_no_diagnosis',
    description: 'OPD note with C/O and O/E (high BP) but NO diagnosis line and no medicines; 2-digit-year date.',
    categories: [3, 6, 9],
    text: r'''SAMPLETOWN URBAN HEALTH CENTRE - GENERAL OPD
Dt. 01/10/26            OP Reg: SUHC/26/10/0042
Name - Suresh Unreal        Age - 49 yrs      Sex - M
Seen by Dr. E. Hypothetica (Medical Officer)
C/O  headache since 1 week, occasional giddiness
     no chest pain, no vomiting
O/E  BP 150/96 mmHg (R arm, sitting)   PR 84/min regular
     CVS S1 S2 normal   RS clear   CNS NFND
Advised:
  Lipid profile, RFT, ECG, urine routine
  Reduce salt, stop smoking
  Home BP log twice daily
Review after 10 days with reports.''',
    expectedType: DocumentType.doctorVisit,
    doctor: Expect.found('Dr. E. Hypothetica'),
    hospital: Expect.found('Sampletown Urban Health Centre'),
    patient: Expect.found('Suresh Unreal'),
    date: Expect.found('2026-10-01'),
    diagnosis: Expect.missing(),
    followUp: Expect.found('10 days'),
    medicines: [],
    labResults: [],
  ),

  // ---------------------------------------------------------------- Bill
  MessyDoc(
    id: 'ho_pharmacy_bill_with_hospital',
    description: 'Retail pharmacy GST bill naming a separate prescribing hospital; batch/expiry dates and amounts as distractors.',
    categories: [4, 6, 9],
    text: r'''TESTVILLE MEDICALS
Retail Pharmacy - Shop 4, Opp. Bus Stand, Testville
DL No: TEST-20B-0000 / TEST-21B-0000    GSTIN: 00TEST0000X0Z0
Ph: 00000 44444
TAX INVOICE                         Bill No: TM/26-27/08812
Bill Date: 19-09-2026 18:42
Pt Name : Fathima Demo
Dr Name : Dr. U. Kindheart
Hospital: Testville Care Hospital
Sl Product                 Batch     Exp     Qty   MRP      Amount
1  Amlodipine 5mg Tab      TB2209    08/28   30    2.10     63.00
2  Metoprolol 25mg Tab     MX0131    11/27   30    4.50     135.00
3  Clopidogrel 75mg Tab    CL7720    03/28   30    5.80     174.00
                                        Gross Amount :  372.00
                                        Discount 10% :   37.20
                                        Net Payable  :  334.80
Rupees Three Hundred Thirty Four and Eighty Paise Only
Goods once sold will not be taken back.
For TESTVILLE MEDICALS - Pharmacist''',
    expectedType: DocumentType.invoice,
    doctor: Expect.found('Dr. U. Kindheart'),
    hospital: Expect.found('Testville Care Hospital'),
    patient: Expect.found('Fathima Demo'),
    date: Expect.found('2026-09-19'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: null,
    labResults: [],
  ),

  // ---------------------------------------------------------------- Appointment
  MessyDoc(
    id: 'ho_appointment_sms',
    description: 'SMS-style appointment confirmation with doctor, clinic, date-time, token and booking id; no clinical content.',
    categories: [3, 6, 9],
    text: r'''SMPLTN-CLINIC
Dear Priya Testcase, your appointment with Dr. M. Calendaro (Dermatology) at Sampletown Skin & Hair Clinic is CONFIRMED for 08-Oct-2026, 11:30 AM. Token No: 17. Booking ID: APT-TEST-0042. Please arrive 15 mins early with previous prescriptions. To reschedule call 00000 55555. -Team SSHC''',
    expectedType: DocumentType.appointment,
    doctor: Expect.found('Dr. M. Calendaro'),
    hospital: Expect.found('Sampletown Skin & Hair Clinic'),
    patient: Expect.found('Priya Testcase'),
    date: Expect.found('2026-10-08'),
    diagnosis: Expect.missing(),
    followUp: Expect.ignore(),
    medicines: [],
    labResults: [],
  ),

  // ---------------------------------------------------------------- OCR 1
  MessyDoc(
    id: 'ho_ocr_rx_garbled_metformin',
    description: 'Phone-photo OCR of a diabetes Rx: garbled "Metforrnin 5O0 mg" line and "24/O9/2O26" date; other fields clean.',
    categories: [1, 5, 7],
    fromOcr: true,
    text: r'''SAMPLETOWN DIABETES CLINlC .
Dr. H. Glucoman MBBS, MD
| Date: 24/O9/2O26
Name : Kumaresan Testpillai   Age: 55/M
Diagnosis: Type 2 Diabetes Mellitus
Rx
1. Tab. Metforrnin 5O0 mg   1-0-1   A/F   x 30 days
2. Tab. Glimepiride 1 mg    1-0-0   B/F   x 30 days
3. Tab. Vildagliptin 50 mg  1-0-1   A/F   x 30 days
- Diet chart given . Walk daily
Review after 1 month with FBS / PPBS
— Dr. H. Glucoman''',
    expectedType: DocumentType.prescription,
    doctor: Expect.found('Dr. H. Glucoman'),
    hospital: Expect.uncertain('SAMPLETOWN DIABETES CLINlC'),
    patient: Expect.found('Kumaresan Testpillai'),
    date: Expect.uncertain('2026-09-24'),
    diagnosis: Expect.found('Type 2 Diabetes Mellitus'),
    followUp: Expect.found('1 month'),
    medicines: [
      ExpectedMedicine(
        nameKey: 'metfor',
        dosage: Expect.uncertain('5O0 mg'),
        frequency: Expect.found('1-0-1'),
        duration: Expect.found('30 days'),
        instructions: Expect.found('A/F'),
        uncertain: true,
      ),
      ExpectedMedicine(
        nameKey: 'glimepiride',
        dosage: Expect.found('1 mg'),
        frequency: Expect.found('1-0-0'),
        duration: Expect.found('30 days'),
        instructions: Expect.found('B/F'),
      ),
      ExpectedMedicine(
        nameKey: 'vildagliptin',
        dosage: Expect.found('50 mg'),
        frequency: Expect.found('1-0-1'),
        duration: Expect.found('30 days'),
        instructions: Expect.found('A/F'),
      ),
    ],
    labResults: [],
  ),

  // ---------------------------------------------------------------- OCR 2
  MessyDoc(
    id: 'ho_ocr_lab_garbled_values',
    description: 'Phone-photo OCR of a small lab slip: garbled "Haemog1obin l0.4" value and "2O/09/2026" date; other rows clean.',
    categories: [2, 7],
    fromOcr: true,
    text: r'''TESTVILLE CLINICAL LAB
Name  Sangeetha Fakeswaran     Age 33 F
Ref. By : Dr. D. Fictitia
Date : 2O/09/2026
TEST              RESULT    UNITS     NORMAL VALUES
Haemog1obin       l0.4      g/dL      12.0 - 15.0
Random Blood      142       mg/dL     70 - 140
Sugar
Serum Urea        28        mg/dL     15 - 40
Serum Creatinine  0.8       mg/dL     0.6 - 1.1
. . . End of report . . .''',
    expectedType: DocumentType.labReport,
    doctor: Expect.found('Dr. D. Fictitia'),
    hospital: Expect.found('Testville Clinical Lab'),
    patient: Expect.found('Sangeetha Fakeswaran'),
    date: Expect.uncertain('2026-09-20'),
    diagnosis: Expect.missing(),
    followUp: Expect.missing(),
    medicines: [],
    labResults: [
      ExpectedLab(nameKey: 'haemog', value: 'l0.4', unit: 'g/dL', range: '12.0 - 15.0', uncertain: true),
      ExpectedLab(nameKey: 'random', value: '142', unit: 'mg/dL', range: '70 - 140'),
      ExpectedLab(nameKey: 'urea', value: '28', unit: 'mg/dL', range: '15 - 40'),
      ExpectedLab(nameKey: 'creatinine', value: '0.8', unit: 'mg/dL', range: '0.6 - 1.1'),
    ],
  ),
];
