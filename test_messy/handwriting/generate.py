"""Generates SYNTHETIC handwritten-style prescriptions with a known answer key.

Nothing here comes from a real patient: clinic, doctor and patient names are
invented, medicine names come from assets/data/medicine_names.txt, and the
"handwriting" is OFL/Apache handwriting fonts from github.com/google/fonts with
jitter, rotation, blur and noise.

    python test_messy/handwriting/generate.py          # from the repo root

Fonts are downloaded into test_messy/handwriting/fonts/ (git-ignored) on the
first run. Output (committed, small): pages/*.jpg and answer_key.json.
Deterministic: the same seed gives the same images.
"""

from __future__ import annotations

import json
import math
import random
import sys
import urllib.request
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
FONTS = HERE / "fonts"
PAGES = HERE / "pages"
SEED = 20261009

FONT_URLS = {
    "Caveat": "https://raw.githubusercontent.com/google/fonts/main/ofl/caveat/Caveat%5Bwght%5D.ttf",
    "HomemadeApple": "https://raw.githubusercontent.com/google/fonts/main/apache/homemadeapple/HomemadeApple-Regular.ttf",
    "NanumPenScript": "https://raw.githubusercontent.com/google/fonts/main/ofl/nanumpenscript/NanumPenScript-Regular.ttf",
    "ReenieBeanie": "https://raw.githubusercontent.com/google/fonts/main/ofl/reeniebeanie/ReenieBeanie.ttf",
}
PRINTED_FONT = ROOT / "assets" / "fonts" / "Roboto-Regular.ttf"
PRINTED_BOLD = ROOT / "assets" / "fonts" / "Roboto-Bold.ttf"

# Brand names from the bundled list (plain names; the strength is part of a
# few brand names, as in the list).
MEDICINES = [
    "Dolo 650", "Pan 40", "Montek LC", "Mucolite SR", "Sinarest", "Deslor", "Flutiflo", "Rucal D3",
    "Shelcal 500", "Telma 40", "Glycomet 500", "Thyronorm 50", "Ecosprin 75", "Atorva 10", "Azee 500",
    "Augmentin 625", "Allegra 120", "Ascoril LS", "Zerodol SP", "Rantac 150", "Ondem", "Levocet",
    "Becosules", "Neurobion Forte", "Amlong 5", "Rozavel 10", "Cetzine", "Limcee", "Meftal Spas", "Omez",
]
FREQUENCIES = ["1-0-1", "1-0-0", "0-0-1", "1-1-1", "1/2-0-1/2", "BD", "OD", "TDS", "HS", "SOS"]
DURATIONS = ["x 5d", "x 7 days", "for 2 weeks", "x 1 month", "x 3d", "for 10 days", None]
INSTRUCTIONS = ["after food", "before food", "at night", None, None]
FORMS = ["Tab", "Tab.", "Cap", "Syp", ""]
CLINICS = ["Sunrise Family Clinic", "Green Leaf Health Centre", "Lotus Polyclinic", "Riverbank Medical Centre"]
DOCTORS = ["Dr. A. Testwal MBBS", "Dr. R. Example MD", "Dr. S. Sample MBBS DNB", "Dr. K. Fictional MS"]
PATIENTS = ["Test Person", "Sample Patient", "Demo Kumar", "Fake Devi", "Mock Rao"]

W, H = 1000, 1333


def fonts() -> dict[str, Path]:
    FONTS.mkdir(exist_ok=True)
    out = {}
    for name, url in FONT_URLS.items():
        path = FONTS / f"{name}.ttf"
        if not path.exists():
            print(f"downloading {name} ...", file=sys.stderr)
            with urllib.request.urlopen(url, timeout=60) as r:  # noqa: S310 - fixed https URLs
                path.write_bytes(r.read())
        out[name] = path
    return out


def paper(rng: random.Random) -> Image.Image:
    tint = rng.randint(238, 252)
    img = Image.new("RGB", (W, H), (tint, tint, max(220, tint - rng.randint(0, 12))))
    px = img.load()
    for _ in range(9000):  # speckle
        x, y = rng.randrange(W), rng.randrange(H)
        v = rng.randint(180, 235)
        px[x, y] = (v, v, v)
    return img


def printed_header(d: ImageDraw.ImageDraw, rng: random.Random, clinic: str, doctor: str, patient: str, date: str) -> None:
    big = ImageFont.truetype(str(PRINTED_BOLD), 38)
    small = ImageFont.truetype(str(PRINTED_FONT), 22)
    d.text((60, 40), clinic, font=big, fill=(20, 40, 90))
    d.text((60, 92), doctor, font=small, fill=(30, 30, 30))
    d.text((60, 122), "Reg. No. 00000 (synthetic)   Ph: 00000 00000", font=small, fill=(60, 60, 60))
    d.line((50, 160, W - 50, 160), fill=(20, 40, 90), width=3)
    d.text((60, 175), f"Name: {patient}", font=small, fill=(30, 30, 30))
    d.text((W - 300, 175), f"Date: {date}", font=small, fill=(30, 30, 30))
    d.line((50, 215, W - 50, 215), fill=(150, 150, 150), width=1)


def hand_line(img: Image.Image, rng: random.Random, font_path: Path, text: str, x: int, y: int, size: int) -> tuple[int, int, int, int]:
    """Draws `text` in a handwriting font, word by word with jitter, on a
    transparent layer rotated slightly. Returns the ink bounding box."""
    font = ImageFont.truetype(str(font_path), size)
    layer = Image.new("RGBA", (W, 200), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ink = rng.choice([(20, 30, 120), (15, 15, 20), (30, 30, 90)])
    cx = 10
    for word in text.split(" "):
        dy = rng.randint(-4, 4)
        f = ImageFont.truetype(str(font_path), max(14, size + rng.randint(-3, 3)))
        ld.text((cx, 60 + dy), word, font=f, fill=ink + (rng.randint(215, 255),))
        cx += int(ld.textlength(word, font=f)) + int(font.size * rng.uniform(0.25, 0.6))
    angle = rng.uniform(-2.5, 2.5)
    layer = layer.rotate(angle, resample=Image.BICUBIC, center=(0, 100))
    bbox = layer.getbbox()
    img.paste(layer, (x - 10, y - 60), layer)
    if bbox is None:
        return (x, y, x, y)
    return (x - 10 + bbox[0], y - 60 + bbox[1], x - 10 + bbox[2], y - 60 + bbox[3])


def finish(img: Image.Image, rng: random.Random) -> Image.Image:
    img = img.rotate(rng.uniform(-1.8, 1.8), resample=Image.BICUBIC, fillcolor=(235, 235, 230))
    if rng.random() < 0.6:
        img = img.filter(ImageFilter.GaussianBlur(rng.uniform(0.3, 0.9)))
    return img


def norm_box(b: tuple[int, int, int, int]) -> list[int]:
    return [round(b[0] * 1000 / W), round(b[1] * 1000 / H), round(b[2] * 1000 / W), round(b[3] * 1000 / H)]


def make_doc(idx: int, rng: random.Random, font_paths: dict[str, Path], two_pages: bool) -> dict:
    font_name = list(font_paths)[idx % len(font_paths)]
    font = font_paths[font_name]
    size = {"Caveat": 46, "HomemadeApple": 34, "NanumPenScript": 52, "ReenieBeanie": 50}[font_name]
    clinic, doctor, patient = rng.choice(CLINICS), rng.choice(DOCTORS), rng.choice(PATIENTS)
    date = f"{rng.randint(1, 28):02d}/{rng.randint(1, 12):02d}/2026"
    meds = []
    for name in rng.sample(MEDICINES, rng.randint(2, 4)):
        meds.append({
            "name": name,
            "form": rng.choice(FORMS),
            "frequency": rng.choice(FREQUENCIES),
            "duration": rng.choice(DURATIONS),
            "instructions": rng.choice(INSTRUCTIONS),
        })

    page1 = paper(rng)
    d = ImageDraw.Draw(page1)
    printed_header(d, rng, clinic, doctor, patient, date)
    hand_line(page1, rng, font, "Rx", 70, 270, size + 6)
    y = 360
    key_meds = []
    for m in meds:
        text = " ".join(p for p in [m["form"], m["name"], m["frequency"], m["duration"] or "", m["instructions"] or ""] if p)
        name_text = " ".join(p for p in [m["form"], m["name"]] if p)
        # Box of the medicine NAME: draw the name part alone first (measure),
        # then the rest of the line after it.
        nb = hand_line(page1, rng, font, name_text, 110, y, size)
        rest = " ".join(p for p in [m["frequency"], m["duration"] or "", m["instructions"] or ""] if p)
        hand_line(page1, rng, font, rest, nb[2] + 30, y, size)
        key_meds.append({**{k: m[k] for k in ("name", "frequency", "duration", "instructions")}, "page": 1, "name_box": norm_box(nb)})
        y += int(size * 2.1)
    if rng.random() < 0.7:
        hand_line(page1, rng, font, f"Review after {rng.choice(['1 week', '2 weeks', '1 month'])}", 110, y + 40, size - 4)
    pages = [finish(page1, rng)]

    if two_pages:
        # Page 2: "notes" repeating one medicine with the same dose.
        page2 = paper(rng)
        d2 = ImageDraw.Draw(page2)
        d2.text((60, 40), "Notes (continued)", font=ImageFont.truetype(str(PRINTED_BOLD), 30), fill=(20, 40, 90))
        rep = meds[0]
        hand_line(page2, rng, font, "Adv: continue", 90, 160, size - 4)
        nb = hand_line(page2, rng, font, rep["name"], 110, 260, size)
        hand_line(page2, rng, font, rep["frequency"], nb[2] + 30, 260, size)
        key_meds.append({"name": rep["name"], "frequency": rep["frequency"], "duration": None, "instructions": None,
                         "page": 2, "name_box": norm_box(nb), "repeat_of": 0})
        pages.append(finish(page2, rng))

    files = []
    for p, img in enumerate(pages, start=1):
        fname = f"rx{idx + 1:02d}_p{p}.jpg"
        img.save(PAGES / fname, "JPEG", quality=72, optimize=True)
        files.append(fname)
    return {"id": f"rx{idx + 1:02d}", "font": font_name, "pages": files, "medicines": key_meds,
            "distinct_medicines": sorted({m["name"] for m in key_meds})}


def main() -> None:
    rng = random.Random(SEED)
    font_paths = fonts()
    PAGES.mkdir(exist_ok=True)
    docs = [make_doc(i, rng, font_paths, two_pages=i in (5, 11, 17)) for i in range(18)]
    key = {
        "about": "SYNTHETIC handwritten-style prescriptions (generate.py). Not real patients. "
                 "Boxes are [x0, y0, x1, y1] 0-1000 of the page image, around the medicine name.",
        "seed": SEED,
        "documents": docs,
    }
    (HERE / "answer_key.json").write_text(json.dumps(key, indent=1), encoding="utf-8")
    n = sum(len(d["pages"]) for d in docs)
    print(f"{len(docs)} documents, {n} page images -> {PAGES}")


if __name__ == "__main__":
    main()
