# TESTING ONLY: generates SYNTHETIC messy Indian medical PDFs for the
# "Messy Document Test Mode" harness. All names/clinics are fictional.
# Run from the project root: python test_messy/pdf_corpus/make_pdfs.py
# Then re-extract text: flutter test test_messy/pdf_corpus/_extract_test.dart
import os
from reportlab.lib.pagesizes import A4
from reportlab.pdfgen import canvas
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont

OUT = os.path.dirname(os.path.abspath(__file__))
W, H = A4

TAMIL = None
for p in (r"C:\Windows\Fonts\latha.ttf", r"C:\Windows\Fonts\Nirmala.ttf"):
    try:
        pdfmetrics.registerFont(TTFont("Tamil", p))
        TAMIL = "Tamil"
        break
    except Exception as e:  # noqa
        print("font failed", p, e)


def new(name):
    return canvas.Canvas(os.path.join(OUT, name), pagesize=A4)


def footer(c):
    c.setFont("Helvetica-Oblique", 7)
    c.drawCentredString(W / 2, 20, "SYNTHETIC TEST DATA")


def lines(c, x, y, rows, font="Helvetica", size=10, lead=14):
    c.setFont(font, size)
    for r in rows:
        c.drawString(x, y, r)
        y -= lead
    return y


def end_page(c):
    footer(c)
    c.showPage()


# 1. Two-column letterhead prescription, no word "Prescription".
def rx_letterhead():
    c = new("rx_letterhead.pdf")
    c.setFont("Helvetica-Bold", 16)
    c.drawString(40, H - 50, "Sri Murugan Clinic")
    lines(c, 40, H - 66, ["12, Gandhi Road, Tiruppur - 641601", "Ph: 0421-2234567"], size=9, lead=12)
    c.setFont("Helvetica-Bold", 12)
    c.drawRightString(W - 40, H - 50, "Dr. Arjun Venkatesh")
    c.setFont("Helvetica", 9)
    c.drawRightString(W - 40, H - 64, "MBBS, MD (Gen. Med.)")
    c.drawRightString(W - 40, H - 76, "Reg. No: TNMC 87654")
    c.line(40, H - 92, W - 40, H - 92)
    c.setFont("Helvetica", 10)
    c.drawString(40, H - 112, "Name: Lakshmi Narayanan")
    c.drawString(300, H - 112, "Age/Sex: 45/F")
    c.drawRightString(W - 40, H - 112, "Date: 14-08-2026")
    c.setFont("Helvetica-Bold", 20)
    c.drawString(40, H - 150, "Rx")
    y = lines(c, 60, H - 175, [
        "1) Tab Amlodipine 5mg        1-0-0   x 30d   after food",
        "2) Tab Metformin 500mg       1-0-1   BD   x 30d   after food",
        "3) Cap Omeprazole 20mg       1-0-0   x 14d   before food",
        "4) Syp Ascoril 10ml          SOS   for cough",
        "5) Tab Cetirizine 10mg       0-0-1   HS   x 5d",
    ], size=11, lead=20)
    lines(c, 40, y - 20, ["Review after 1 week", "", "Sign"], size=10)
    end_page(c)
    c.save()


# 2. Lab report, two pages with different table layouts.
def lab_two_layouts():
    c = new("lab_two_layouts.pdf")
    c.setFont("Helvetica-Bold", 15)
    c.drawString(40, H - 50, "Lifeline Diagnostics")
    c.setFont("Helvetica", 9)
    c.drawString(40, H - 64, "NABL accredited lab | 45 Anna Salai, Chennai")
    c.setFont("Helvetica", 10)
    c.drawString(40, H - 95, "Patient Name : Ramesh Kumar")
    c.drawString(320, H - 95, "Collected on : 21/09/2026")
    c.drawString(40, H - 110, "Age / Sex : 52 Y / M")
    c.drawString(320, H - 110, "Ref. by : Self")
    c.setFont("Helvetica-Bold", 11)
    c.drawString(40, H - 140, "HAEMATOLOGY")
    cols = [40, 210, 300, 400]
    c.setFont("Helvetica-Bold", 10)
    for x, t in zip(cols, ["Test", "Result", "Unit", "Reference range"]):
        c.drawString(x, H - 165, t)
    rows = [
        ("Haemoglobin", "11.2", "g/dL", "13.0 - 17.0"),
        ("Total WBC Count", "8400", "cells/cumm", "4000 - 11000"),
        ("RBC Count", "4.2", "mill/cumm", "4.5 - 5.5"),
        ("Platelet Count", "2.1", "lakhs/cumm", "1.5 - 4.5"),
        ("ESR", "28", "mm/hr", ""),
        ("Neutrophils", "62", "", "40 - 75"),
    ]
    c.setFont("Helvetica", 10)
    y = H - 185
    for r in rows:
        for x, t in zip(cols, r):
            if t:
                c.drawString(x, y, t)
        y -= 18
    end_page(c)
    # page 2: Result | Test | Range, then key: value list
    c.setFont("Helvetica-Bold", 11)
    c.drawString(40, H - 50, "BIOCHEMISTRY")
    cols = [40, 140, 330]
    c.setFont("Helvetica-Bold", 10)
    for x, t in zip(cols, ["Result", "Test", "Biological Ref. Interval"]):
        c.drawString(x, H - 75, t)
    c.setFont("Helvetica", 10)
    y = H - 95
    for r in [("210 mg/dL", "Total Cholesterol", "< 200"),
              ("165 mg/dL", "Triglycerides", "< 150"),
              ("38 mg/dL", "HDL Cholesterol", "> 40")]:
        for x, t in zip(cols, r):
            c.drawString(x, y, t)
        y -= 18
    y = lines(c, 40, y - 20, [
        "Fasting Blood Sugar : 126 mg/dL (Ref: 70 - 110)",
        "Serum Creatinine : 1.1 mg/dL (Ref: 0.7 - 1.3)",
    ])
    lines(c, 350, y - 40, ["Dr. Kavitha Rao, MD (Path)", "Consultant Pathologist"], size=9, lead=12)
    end_page(c)
    c.save()


# 3. Multi-page discharge summary.
def discharge():
    c = new("discharge_two_page.pdf")
    c.setFont("Helvetica-Bold", 16)
    c.drawCentredString(W / 2, H - 50, "Kaveri Multispeciality Hospital")
    c.setFont("Helvetica", 9)
    c.drawCentredString(W / 2, H - 64, "Trichy Road, Coimbatore - 641018")
    c.setFont("Helvetica-Bold", 13)
    c.drawCentredString(W / 2, H - 92, "DISCHARGE SUMMARY")
    c.setFont("Helvetica", 10)
    c.drawString(40, H - 120, "Patient: Mr. Senthil Kumar")
    c.drawString(330, H - 120, "IP No: 26/0915")
    c.drawString(40, H - 135, "Age/Sex: 58/M")
    c.drawString(330, H - 135, "Ward: CCU")
    c.drawString(40, H - 150, "Date of admission: 02.09.2026")
    c.drawString(330, H - 150, "Date of discharge: 06.09.2026")
    c.drawString(40, H - 165, "Consultant: Dr. Meena Sundaram, MD, DM (Cardiology)")
    lines(c, 40, H - 195, [
        "Diagnosis: Acute inferior wall myocardial infarction",
        "",
        "Presenting complaints: Patient came with retrosternal chest pain radiating to",
        "left arm for 2 hours, associated with sweating.",
        "",
        "Course in hospital: ECG showed ST elevation in II, III, aVF. Patient was",
        "thrombolysed and later underwent coronary angiography which showed single",
        "vessel disease. PTCA to RCA was done on 03.09.2026. Post procedure period",
        "was uneventful. Patient is haemodynamically stable at discharge.",
    ])
    end_page(c)
    c.setFont("Helvetica-Bold", 11)
    c.drawString(40, H - 50, "Medicines on discharge")
    cols = [40, 200, 270, 350, 440]
    c.setFont("Helvetica-Bold", 10)
    for x, t in zip(cols, ["Drug", "Dose", "Frequency", "Duration", "Remarks"]):
        c.drawString(x, H - 75, t)
    c.setFont("Helvetica", 10)
    y = H - 95
    for r in [("Tab Aspirin", "75 mg", "0-1-0", "To continue", "after food"),
              ("Tab Clopidogrel", "75 mg", "0-1-0", "3 months", "after food"),
              ("Tab Atorvastatin", "40 mg", "0-0-1", "1 month", ""),
              ("Tab Metoprolol", "25 mg", "1-0-1", "1 month", "")]:
        for x, t in zip(cols, r):
            if t:
                c.drawString(x, y, t)
        y -= 18
    lines(c, 40, y - 20, [
        "Advice: Low salt, low fat diet. Avoid exertion.",
        "Review in Cardiology OPD on 20.09.2026",
    ])
    end_page(c)
    c.save()


# 4. Bill with Rs. amounts, no word "Invoice".
def bill():
    c = new("bill_rs.pdf")
    c.setFont("Helvetica-Bold", 15)
    c.drawString(40, H - 50, "Green Valley Hospital")
    c.setFont("Helvetica", 9)
    c.drawString(40, H - 64, "GSTIN: 33ABCDE1234F1Z5 | Salem")
    c.setFont("Helvetica-Bold", 12)
    c.drawCentredString(W / 2, H - 92, "OP BILL / RECEIPT")
    c.setFont("Helvetica", 10)
    c.drawString(40, H - 115, "Bill No: GVH/2026/4471")
    c.drawRightString(W - 40, H - 115, "Date: 28-Sep-2026")
    c.drawString(40, H - 130, "Patient: Priya Raman")
    c.drawRightString(W - 40, H - 130, "UHID: GV-118230")
    c.drawString(40, H - 145, "Consultant: Dr. Harish Menon")
    c.setFont("Helvetica-Bold", 10)
    c.drawString(40, H - 175, "S.No")
    c.drawString(80, H - 175, "Particulars")
    c.drawRightString(W - 40, H - 175, "Amount")
    c.setFont("Helvetica", 10)
    y = H - 195
    for i, (p, a) in enumerate([("Consultation Charges", "Rs. 500.00"),
                                ("CBC", "Rs. 350.00"),
                                ("X-Ray Chest PA", "Rs. 600.00"),
                                ("Pharmacy", "Rs. 1,245.50")], 1):
        c.drawString(40, y, str(i))
        c.drawString(80, y, p)
        c.drawRightString(W - 40, y, a)
        y -= 18
    c.line(40, y + 6, W - 40, y + 6)
    c.setFont("Helvetica-Bold", 10)
    c.drawString(80, y - 10, "Net Amount")
    c.drawRightString(W - 40, y - 10, "Rs. 2,695.50")
    c.setFont("Helvetica", 9)
    c.drawString(40, y - 40, "Rupees Two Thousand Six Hundred Ninety Five and Fifty Paise Only. Paid by UPI.")
    end_page(c)
    c.save()


# 5. OPD consultation note with C/O, O/E, Dx:, Adv:
def opd():
    c = new("opd_note.pdf")
    c.setFont("Helvetica-Bold", 15)
    c.drawString(40, H - 50, "Anand Family Clinic")
    c.setFont("Helvetica-Bold", 11)
    c.drawRightString(W - 40, H - 50, "Dr. Farhan Siddiqui")
    c.setFont("Helvetica", 9)
    c.drawRightString(W - 40, H - 63, "MBBS, DNB (Family Med.)")
    c.setFont("Helvetica", 10)
    c.drawString(40, H - 95, "Pt: Mohammed Irfan   32/M")
    c.drawRightString(W - 40, H - 95, "05/06/2026")
    lines(c, 40, H - 125, [
        "C/O: Fever x 3 days, body ache, sore throat",
        "O/E: Temp 101 F, throat congested, chest clear, PR 96/min",
        "Dx: Acute pharyngitis",
        "Adv:",
        "   Tab Paracetamol 650mg  1-1-1  x 3d  after food",
        "   Tab Azithromycin 500mg  1-0-0  x 3d",
        "   Warm saline gargles, plenty of oral fluids",
        "Review after 3 days if fever persists",
    ], lead=18)
    end_page(c)
    c.save()


# 6. Ultrasound without the word "Report".
def usg():
    c = new("usg_abdomen.pdf")
    c.setFont("Helvetica-Bold", 15)
    c.drawString(40, H - 50, "Sunrise Scans & Imaging")
    c.setFont("Helvetica", 9)
    c.drawString(40, H - 64, "3T MRI | CT | USG | Digital X-Ray")
    c.setFont("Helvetica", 10)
    c.drawString(40, H - 95, "Name: Deepa Krishnan")
    c.drawString(250, H - 95, "Age: 38 Yrs / F")
    c.drawRightString(W - 40, H - 95, "Date: 2026-09-15")
    c.setFont("Helvetica-Bold", 12)
    c.drawCentredString(W / 2, H - 125, "ULTRASONOGRAPHY - ABDOMEN AND PELVIS")
    y = lines(c, 40, H - 155, [
        "LIVER: Normal in size (13.8 cm). Diffusely increased echogenicity.",
        "No focal lesion. IHBR not dilated.",
        "GALL BLADDER: Well distended. No calculi.",
        "PANCREAS: Normal. SPLEEN: Normal in size (9.6 cm).",
        "KIDNEYS: Right 10.2 cm, Left 10.5 cm. Normal echotexture. No calculus.",
        "UTERUS: Anteverted, normal size. Endometrium 7 mm.",
        "OVARIES: Both normal.",
        "",
        "IMPRESSION: Grade I fatty liver. No other significant abnormality.",
    ], lead=16)
    lines(c, 350, y - 40, ["Dr. Rajesh Iyer", "MD (Radiodiagnosis)", "Consultant Radiologist"], size=9, lead=12)
    end_page(c)
    c.save()


# 7. Tamil + English prescription.
def tamil():
    if not TAMIL:
        print("No Tamil font; skipping tamil_english_rx.pdf")
        return
    c = new("tamil_english_rx.pdf")
    c.setFont(TAMIL, 15)
    c.drawString(40, H - 50, "ஸ்ரீ லட்சுமி குழந்தைகள் மருத்துவமனை")
    c.setFont("Helvetica-Bold", 13)
    c.drawString(40, H - 68, "Sri Lakshmi Childrens Hospital")
    c.setFont("Helvetica-Bold", 11)
    c.drawRightString(W - 40, H - 50, "Dr. Ganesh Pandian")
    c.setFont("Helvetica", 9)
    c.drawRightString(W - 40, H - 63, "MBBS, DCH")
    c.line(40, H - 80, W - 40, H - 80)
    c.setFont(TAMIL, 10)
    c.drawString(40, H - 100, "பெயர்")
    c.setFont("Helvetica", 10)
    c.drawString(80, H - 100, "/ Name: Anitha S")
    c.drawString(260, H - 100, "Age: 6 yrs")
    c.drawRightString(W - 40, H - 100, "Date: 19/09/2026")
    y = H - 135
    for eng, ta in [
        ("1. Syp Paracetamol 250mg/5ml  5ml  1-1-1  x 3 days", "உணவுக்குப் பின் (after food)"),
        ("2. Syp Amoxicillin 125mg/5ml  5ml  BD  x 5 days", "உணவுக்குப் பின் (after food)"),
        ("3. Syp Cetirizine 5ml  0-0-1  HS  x 5 days", "இரவு மட்டும் (night only)"),
    ]:
        c.setFont("Helvetica", 10)
        c.drawString(40, y, eng)
        c.setFont(TAMIL, 10)
        c.drawString(60, y - 15, ta)
        y -= 38
    c.setFont(TAMIL, 10)
    c.drawString(40, y - 10, "காய்ச்சல் அதிகமானால் உடனே வரவும்.")
    c.drawString(40, y - 28, "ஒரு வாரம் கழித்து வரவும்")
    c.setFont("Helvetica", 10)
    c.drawString(40, y - 44, "(Review after 1 week)")
    end_page(c)
    c.save()


# 8. No doctor, hospital or date: bare lab slip.
def missing_fields():
    c = new("missing_fields_slip.pdf")
    lines(c, 40, H - 60, [
        "Name: Suresh Babu",
        "Age: 61",
        "",
        "Blood Sugar (Random)      182 mg/dL      70 - 140",
        "HbA1c                     7.8 %          4.0 - 5.6",
        "Urine Sugar               Nil",
        "",
        "Continue same medicines. Diet control.",
    ], size=11, lead=18)
    end_page(c)
    c.save()


for f in (rx_letterhead, lab_two_layouts, discharge, bill, opd, usg, tamil, missing_fields):
    f()
print("done")
