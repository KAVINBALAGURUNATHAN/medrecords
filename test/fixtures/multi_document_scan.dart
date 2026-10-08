// Synthetic OCR-shaped scan of three separate documents in one PDF: an OPD
// letterhead page, a printed prescription form and a consultation record.
// Mostly handwritten in the imagined original, so only the printed form
// text is here. Every name, number and address is invented.

const multiDocPage1 = 'SUNRISE A\n150099 SPECIALITY HOSPITALS\nlo.\nAllergic To\nent Name\nAge/Sex\nDate/Time\nBxamination\n'
    'Dr. Ravi Menon, MBBS. MD. Dio Cab\nGeneral PhýsTcian & Diabetotogist\nReg No : 12345\n'
    'Blood Sample Collection At Home :9000 000 000\nSUNRISE SPECIALITY HOSPITALS PVT.LTD.\n'
    'No.1/23, Old Test Road, Testnagar, Chennai - 600 000. 24/7\nadmin@example.invalid\n'
    'For Appointment /Further Details : www.example.invalid';
const multiDocPage2 = "Lakeview\nPRESCRIPTION Lakeview Super Specıalty Hospital\nEmpowering Every Breath\nDate\nTime:\n"
    "Doctor's Name (in block letters)\nHosp. No. :\nMorning NoonEvening Night\nDrug Dosage\nR\nDr.S. Priya\n"
    'Consultant ENT Surgeon\nLakeview Super Spfcality Hostal\n1. Please file all reports & Prescription\n'
    '2. Consult Doctor in case of any doubt regarding drugs Signature with Seal';
const multiDocPage3 = "Lakeview Super Speciality Hospital\nCONSULTATION RECORD\nNAME\nHOSPITAL NO. RESP..\nAGE & SEX B.P.:\n"
    "CONSULTANT\nName of referring Doctor and his Remarks:\nCONSULTATION'S REPORT & RECOMMENDATIONS\n"
    'SIGNATURE OF THE DOCTOR';

const multiDocPages = [multiDocPage1, multiDocPage2, multiDocPage3];
