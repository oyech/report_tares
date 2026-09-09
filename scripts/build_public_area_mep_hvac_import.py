#!/usr/bin/env python3
import json
import uuid
from pathlib import Path

from PIL import Image
from pypdf import PdfReader

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "output/import/public_area_mep_hvac_02-05_sep_2026"
PHOTOS = OUT / "photos"
AREA = "Public Area MEP-HVAC"
PIC = "M. Nurhuda | Iqbal Heriyanto | Sarjito | Gunawan | Hendi Suhendi | Suwarno"

SOURCES = {
    2: Path("/Volumes/DATA SHARING ENG/2026/DAILY REPORT/09 SEPTEMBER/020926/Public MEPAC 020926.pdf"),
    3: Path("/Volumes/DATA SHARING ENG/2026/DAILY REPORT/09 SEPTEMBER/030926/Public MEPAC 030926.pdf"),
    4: Path("/Volumes/DATA SHARING ENG/2026/DAILY REPORT/09 SEPTEMBER/040926/Public Mep Dan AC 040926.pdf"),
    5: Path("/Volumes/DATA SHARING ENG/2026/DAILY REPORT/09 SEPTEMBER/050926/Public Area MEP.pdf"),
}

GROUPS = {
    2: [
        ("16:36", "Tower C Lt. B3", "Perbaikan pompa SWP 09 dan jalur pipa", "Perbaikan kebocoran serta relokasi jalur pipa existing SWP 09; pekerjaan dilanjutkan ke tahap koneksi.", "berlanjut", 23),
        ("16:43", "Roof Garden dan Central Garden", "Perbaikan lampu cabana dan bollard jogging track", "Perbaikan lampu LED strip cabana roof garden lantai 3 serta perapihan tiang lampu bollard jogging track.", "done", 14),
        ("16:44", "Tower A dan B", "Preventive panel serta perbaikan lampu koridor dan exit", "Pendampingan preventive panel rooftop sampai shaft lantai 26 Tower A dan supervisi lampu koridor serta exit Tower A dan B.", "done", 23),
        ("16:45", "Seluruh Tower", "Pengecekan AC dan checklist suhu", "Pengecekan AC bocor STD 53 D, checklist suhu koridor Tower A-B lantai 3-57, lobby lift, dan AC private B1-B3. Unit kotor dan drain mampet diarahkan untuk servis vendor.", "berlanjut", 13),
    ],
    3: [
        ("16:26", "Tower A", "Perbaikan booster pump nomor 1", "Bearing dan mechanical seal diganti serta karet dudukan pompa ditambah untuk mengurangi getaran.", "done", 10),
        ("16:28", "Tower A Lt. 55 dan 5", "Perbaikan trash chute", "Handel yang lepas dilas kembali dan housing dibersihkan.", "done", 15),
        ("16:39", "Taman Tower C, Roof Garden, dan Kidspool", "Perbaikan pintu dan penerangan area publik", "Perbaikan engsel pintu stainless arah taman Tower C, penggantian LED strip cabana, serta perapihan kabel lampu underwater kidspool.", "done", 12),
        ("16:41", "B3 Seluruh Tower dan Tower B", "Supervisi lampu exit dan preventive panel", "Supervisi take out lampu exit seluruh tower area B3 dan pendampingan preventive panel refuge-shaft B3 Tower B.", "done", 27),
        ("16:42", "Seluruh Tower", "Pengecekan AC bocor", "Pengecekan unit CTB 35 E dan CTB 11 B. Unit CTB 35 E diarahkan untuk servis vendor; CTB 11 B sudah tidak bocor setelah servis.", "berlanjut", 9),
    ],
    4: [
        ("16:42", "Booster Pump", "Perbaikan motor booster pump nomor 1", "Bearing 6307 dan 6206 diganti; ampere normal dan pompa kembali bekerja otomatis.", "done", 8),
        ("16:44", "Jogging Track Waterfall", "Perbaikan lampu LED strip", "Perbaikan lampu LED strip jogging track waterfall.", "done", 8),
        ("16:45", "B3 Seluruh Tower dan Tower B", "Supervisi lampu exit dan preventive panel", "Supervisi reposisi lampu exit seluruh tower area B3 dan pendampingan preventive panel rooftop sampai shaft lantai 26 Tower B.", "done", 16),
        ("16:46", "Seluruh Tower", "Pengecekan AC dan checklist suhu", "Pengecekan AC berbau unit STF 36 T serta checklist suhu lobby utama, lobby lift, dan AC private B1-B3 seluruh tower. Unit kotor diarahkan untuk servis vendor.", "berlanjut", 14),
    ],
    5: [
        ("13:32", "Seluruh Area", "Pengecekan AC dan checklist suhu", "Pengecekan AC tidak dingin STC 09 I dan CTA 23 K serta checklist suhu AC seluruh area. Unit terkait diarahkan untuk servis vendor.", "berlanjut", 9),
        ("13:32", "Tower B, C, dan E", "Supervisi lampu koridor dan preventive panel", "Supervisi pengecekan dan perbaikan lampu koridor Tower B, C, dan E serta pendampingan preventive panel refuge-shaft B3 Tower C.", "done", 19),
        ("13:32", "STP 1", "Pengecekan pompa siram taman", "Pengecekan pompa siram taman STP 1 menemukan impeller patah dan memerlukan tindak lanjut.", "berlanjut", 4),
        ("13:33", "TPS B1", "Pemasangan head sprinkler", "Pemasangan tiga head sprinkler TPS B1 selesai; valve BCP dinormalkan dan jaringan kembali terisi air pada tekanan 5 bar.", "done", 17),
    ],
}


def uid(value):
    return str(uuid.uuid5(uuid.NAMESPACE_URL, value))


def main():
    PHOTOS.mkdir(parents=True, exist_ok=True)
    reports = []
    for day, source in SOURCES.items():
        images = []
        for page in PdfReader(str(source)).pages:
            for obj in page.images:
                image = obj.image
                if image.size != (150, 150):
                    images.append(image.copy())
        expected = sum(group[-1] for group in GROUPS[day])
        assert len(images) == expected, (day, len(images), expected)
        names = []
        for index, image in enumerate(images, 1):
            name = f"mep_hvac_{day:02d}_{index:03d}.jpg"
            image.convert("RGB").save(PHOTOS / name, "JPEG", quality=95)
            names.append(name)
        items, cursor = [], 0
        for index, (time, location, job, description, status, count) in enumerate(GROUPS[day], 1):
            selected = names[cursor:cursor + count]
            cursor += count
            items.append({
                "id": uid(f"report-eng:public-area-mep-hvac:{day}:{index}:{location}:{job}"),
                "date": f"2026-09-{day:02d}T{time}:00+07:00",
                "location": location,
                "job": job,
                "description": description,
                "imageFiles": selected,
                "status": status,
            })
        reports.append({
            "id": uid(f"report-eng:public-area-mep-hvac:{day}"),
            "created_date": f"2026-09-{day:02d}T12:00:00+07:00",
            "area_kerja": AREA,
            "pic": PIC,
            "report_items": items,
            "source_pdf": source.name,
        })
    manifest = {"schema": "report_eng_import_v1", "reports": reports}
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    refs = [n for r in reports for item in r["report_items"] for n in item["imageFiles"]]
    assert len(refs) == len(set(refs)) == 241
    for name in refs:
        with Image.open(PHOTOS / name) as image:
            image.verify()
    print(json.dumps({"reports": len(reports), "items": sum(len(r["report_items"]) for r in reports), "photos": len(refs), "output": str(OUT)}))


if __name__ == "__main__":
    main()
