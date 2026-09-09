#!/usr/bin/env python3
import json
import uuid
from pathlib import Path

from PIL import Image
from pypdf import PdfReader

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "output/import/public_area_sipil_02-05_sep_2026"
PHOTOS = OUT / "photos"
NS = uuid.NAMESPACE_URL
PIC = "Diwan | Kuswanto | Abdul Ibrahim | Agus Arifin"
AREA = "Public Area Sipil"

SOURCES = {
    2: Path("/Volumes/DATA SHARING ENG/2026/DAILY REPORT/09 SEPTEMBER/020926/public civil 020926.pdf"),
    3: Path("/Volumes/DATA SHARING ENG/2026/DAILY REPORT/09 SEPTEMBER/030926/public civil 030926.pdf"),
    4: Path("/Volumes/DATA SHARING ENG/2026/DAILY REPORT/09 SEPTEMBER/040926/public civil 040926.pdf"),
    5: Path("/Volumes/DATA SHARING ENG/2026/DAILY REPORT/09 SEPTEMBER/050926/Public Area CV.pdf"),
}

GROUPS = {
    2: [
        ("16:39", "THF Lt. 3 - Cabana 3", "Dempul dan pengecatan besi cabana", "Pekerjaan dempul dan pengecatan besi cabana ketiga dilanjutkan.", "berlanjut", 14),
        ("16:39", "Kidspool", "Perbaikan cover wahana kidspool", "Perbaikan dan pengecatan cover wahana kidspool dilanjutkan.", "berlanjut", 4),
        ("16:42", "Tower C Lt. 1 - Koridor Lift", "Perbaikan plafon koridor lift", "Perbaikan plafon koridor lift lantai 1 Tower C dilanjutkan.", "berlanjut", 4),
    ],
    3: [
        ("16:38", "Kidspool", "Pengecatan wahana kidspool", "Pengecatan wahana kidspool dilanjutkan.", "berlanjut", 6),
        ("16:39", "TPA", "Bongkar material yang tidak bisa diangkut", "Pembongkaran material di TPA yang tidak dapat diangkut telah selesai.", "done", 6),
        ("16:40", "Clubhouse Lt. 1 - Area Boxing", "Pengecatan support samsak boxing", "Pengecatan support samsak boxing lantai 1 clubhouse telah selesai.", "done", 5),
    ],
    4: [
        ("16:37", "Tower C/D/E/F - Staircase GF-B3", "Perbaikan pintu staircase sesuai defect list", "Perbaikan pintu staircase dan aksesori Tower C, D, E, dan F lantai GF, B1, B2, dan B3 sesuai daftar telah selesai.", "done", 14),
        ("16:38", "THF Lt. 3 - Cabana 3", "Pengecatan besi cabana", "Pengecatan besi cabana ketiga telah selesai.", "done", 3),
        ("16:40", "Kidspool", "Pengecatan wahana kidspool", "Pengecatan wahana kidspool telah selesai.", "done", 4),
        ("16:41", "Tower C Lt. 1 - Koridor Lift", "Perbaikan plafon koridor lift passenger", "Perbaikan plafon koridor lift passenger lantai 1 Tower C dilanjutkan.", "berlanjut", 4),
    ],
    5: [
        ("13:30", "THF Lt. 3 - Cabana 4", "Dempul dan pengecatan besi cabana", "Pekerjaan dempul dan pengecatan besi cabana keempat dilanjutkan.", "berlanjut", 10),
        ("13:31", "Tower A/B - Staircase GF-B3", "Perbaikan pintu staircase sesuai defect list", "Perbaikan pintu staircase Tower A dan B lantai GF, B1, B2, dan B3 sesuai daftar telah selesai.", "done", 10),
        ("13:32", "THF Lt. 3 - Area Cabana", "Perbaikan lantai kayu cabana", "Perbaikan lantai kayu area cabana telah selesai.", "done", 4),
    ],
}


def uid(value):
    return str(uuid.uuid5(NS, value))


def main():
    PHOTOS.mkdir(parents=True, exist_ok=True)
    reports = []
    for day, source in SOURCES.items():
        images = []
        for page in PdfReader(str(source)).pages:
            for obj in page.images:
                image = obj.image
                if image.size == (150, 150):
                    continue
                images.append(image.copy())
        expected = sum(group[-1] for group in GROUPS[day])
        assert len(images) == expected, (day, len(images), expected)
        names = []
        for number, image in enumerate(images, start={2:114, 3:136, 4:160, 5:185}[day]):
            name = f"{number}.jpg"
            image.convert("RGB").save(PHOTOS / name, "JPEG", quality=95)
            names.append(name)
        items, cursor = [], 0
        for index, (time, location, job, description, status, count) in enumerate(GROUPS[day], 1):
            selected = names[cursor:cursor + count]
            cursor += count
            items.append({
                "id": uid(f"report-eng:public-area-sipil:{day}:{location}:{index}:{job}"),
                "date": f"2026-09-{day:02d}T{time}:00+07:00",
                "location": location,
                "job": job,
                "description": description,
                "imageFiles": selected,
                "status": status,
            })
        reports.append({
            "id": uid(f"report-eng:public-area-sipil:{day}"),
            "created_date": f"2026-09-{day:02d}T12:00:00+07:00",
            "area_kerja": AREA,
            "pic": PIC,
            "report_items": items,
            "source_pdf": source.name,
        })
    manifest = {"schema": "report_eng_import_v1", "reports": reports}
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    # Verify every written image can be decoded and is referenced exactly once.
    refs = [name for report in reports for item in report["report_items"] for name in item["imageFiles"]]
    assert len(refs) == len(set(refs)) == 88
    for name in refs:
        with Image.open(PHOTOS / name) as image:
            image.verify()
    print(json.dumps({"reports": len(reports), "items": sum(len(r["report_items"]) for r in reports), "photos": len(refs), "output": str(OUT)}))


if __name__ == "__main__":
    main()
