#!/usr/bin/env python3
"""Import Tower B and Tower F daily reports for 12 September 2026."""

from __future__ import annotations

import json
import plistlib
import uuid
from io import BytesIO
from pathlib import Path

import requests
from PIL import Image
from pypdf import PdfReader

from import_extracted_reports import ROOT, check, dart_default

PREFS = Path("/Users/soleh/Library/Preferences/com.example.reportTares.plist")
OUT = ROOT / "output/import/towers_12_sep_2026"
DAY = "2026-09-12"

PDFS = {
    "Tower B": Path(
        "/Volumes/DATA SHARING ENG/2026/DAILY REPORT/09 SEPTEMBER/120926/Tower B 120926.pdf"
    ),
    "Tower F": Path(
        "/Volumes/DATA SHARING ENG/2026/DAILY REPORT/09 SEPTEMBER/120926/Tower F 120926.pdf"
    ),
}
PICS = {"Tower B": "Subaidi", "Tower F": "Ridwan Maulana"}
ITEMS = {
    "Tower B": [
        (
            "CTB-21I / CTB-08A",
            "Unit 21I perbaikan sealant afur washtafel yang bocor dan nat grouting FD area closed; Unit 08A pengecekan air washtafel yang agak bau",
            "done",
            None,
        )
    ],
    "Tower F": [
        (
            "STF-53O",
            "Perbaikan nat dan grouting FD shower yang membocori unit bawah",
            "done",
            4,
        ),
        (
            "STF-12I",
            "Pengecekan sumber bocor yang membocori unit bawah; sumber bocor sudah diperbaiki",
            "done",
            4,
        ),
    ],
}


def auth_headers():
    url = dart_default(ROOT / "lib/config/supabase_config.dart", "url").rstrip("/")
    key = dart_default(ROOT / "lib/config/supabase_config.dart", "anonKey")
    prefs = plistlib.loads(PREFS.read_bytes())
    session = json.loads(
        next(
            v
            for k, v in prefs.items()
            if k.startswith("flutter.sb-") and k.endswith("-auth-token")
        )
    )
    auth = check(
        requests.post(
            url + "/auth/v1/token?grant_type=refresh_token",
            headers={"apikey": key},
            json={"refresh_token": session["refresh_token"]},
            timeout=30,
        ),
        "Refresh session",
    ).json()
    headers = {
        "apikey": key,
        "Authorization": "Bearer " + auth["access_token"],
        "Content-Type": "application/json",
        "Prefer": "return=representation",
    }
    return url, headers, auth["user"]["id"]


def extract_photos(area: str, pdf: Path) -> list[str]:
    photos_dir = OUT / "photos"
    photos_dir.mkdir(parents=True, exist_ok=True)
    names = []
    for page in PdfReader(str(pdf)).pages:
        for image in page.images:
            with Image.open(BytesIO(image.data)) as decoded:
                width, height = decoded.size
            if min(width, height) < 160:
                continue
            name = f"{area.lower().replace(' ', '_')}_12_{len(names) + 1:03d}{Path(image.name).suffix.lower()}"
            (photos_dir / name).write_bytes(image.data)
            names.append(name)
    return names


def set_profile_area(url: str, headers: dict, user_id: str, area: str) -> None:
    row = check(
        requests.patch(
            url + "/rest/v1/profiles",
            headers=headers,
            params={"id": f"eq.{user_id}"},
            json={"area_kerja": area},
            timeout=30,
        ),
        "Set profile area " + area,
    ).json()
    if not row or row[0].get("area_kerja") != area:
        raise RuntimeError(f"Profile area was not set to {area}: {row}")


def existing_report(url: str, headers: dict, area: str):
    rows = check(
        requests.get(
            url + "/rest/v1/report_eng",
            headers=headers,
            params=[
                ("area_kerja", "eq." + area),
                ("created_date", "gte.2026-09-11T17:00:00Z"),
                ("created_date", "lt.2026-09-13T17:00:00Z"),
                ("select", "id,created_date,area_kerja,pic,user_id,report_items"),
            ],
            timeout=30,
        ),
        "Lookup " + area,
    ).json()
    return rows


def upload_photos(names: list[str], folder: str, state: dict) -> list[str]:
    private_key = dart_default(ROOT / "lib/config/imagekit_config.dart", "privateKey")
    urls = []
    for name in names:
        if name in state:
            urls.append(state[name])
            continue
        with (OUT / "photos" / name).open("rb") as stream:
            result = check(
                requests.post(
                    "https://upload.imagekit.io/api/v1/files/upload",
                    auth=(private_key, ""),
                    files={"file": (name, stream, "image/jpeg")},
                    data={
                        "fileName": name,
                        "folder": folder,
                        "useUniqueFileName": "false",
                        "overwriteFile": "true",
                    },
                    timeout=60,
                ),
                "Upload " + name,
            ).json()
        state[name] = result["url"]
        (OUT / ".upload_state.json").write_text(
            json.dumps(state, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
        )
        urls.append(result["url"])
        print("Uploaded", name, flush=True)
    return urls


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    url, headers, user_id = auth_headers()
    profile = check(
        requests.get(
            url + "/rest/v1/profiles",
            headers=headers,
            params={"id": f"eq.{user_id}", "select": "id,display_name,area_kerja,role"},
            timeout=30,
        ),
        "Read profile",
    ).json()
    print("signed_in", profile)
    original_area = profile[0]["area_kerja"]

    state_file = OUT / ".upload_state.json"
    state = json.loads(state_file.read_text(encoding="utf-8")) if state_file.exists() else {}
    imported = []

    try:
        for area, pdf in PDFS.items():
            if not pdf.exists():
                raise FileNotFoundError(pdf)
            photos = extract_photos(area, pdf)
            specs = ITEMS[area]
            if area == "Tower B":
                if len(photos) != 8:
                    raise RuntimeError(f"Tower B expected 8 photos, got {len(photos)}")
                specs = [(*specs[0][:3], len(photos))]
            expected = sum(spec[3] for spec in specs)
            if len(photos) != expected:
                raise RuntimeError(f"{area} expected {expected} photos, got {len(photos)}")

            found = existing_report(url, headers, area)
            cursor = 0
            items = []
            for index, (location, job, status, count) in enumerate(specs):
                image_urls = upload_photos(
                    photos[cursor : cursor + count],
                    f"/report_eng/{area.lower().replace(' ', '_')}/{DAY}/{location.replace(' / ', '_')}",
                    state,
                )
                cursor += count
                items.append(
                    {
                        "id": str(
                            uuid.uuid5(
                                uuid.NAMESPACE_URL, f"report-eng:{area}:{DAY}:{index + 1}"
                            )
                        ),
                        "date": f"{DAY}T14:15:00+07:00"
                        if area == "Tower B"
                        else f"{DAY}T12:00:00+07:00",
                        "location": location,
                        "job": job,
                        "description": job,
                        "imagePaths": image_urls,
                        "status": "ProgressStatus." + status,
                        "notes": None,
                        "assignedTo": PICS[area],
                        "completedDate": f"{DAY}T14:15:00+07:00",
                        "category": None,
                        "estimatedHours": None,
                        "actualHours": None,
                        "priority": None,
                        "supervisor": None,
                        "weatherCondition": None,
                        "equipmentUsed": None,
                        "materialsUsed": None,
                        "issuesEncountered": None,
                        "resolution": None,
                        "nextSteps": None,
                    }
                )

            payload = {
                "created_date": f"{DAY}T12:00:00+07:00",
                "area_kerja": area,
                "pic": PICS[area],
                "report_items": items,
            }
            set_profile_area(url, headers, user_id, area)
            if found:
                if len(found) != 1:
                    raise RuntimeError(f"{area} has {len(found)} reports on {DAY}")
                row = check(
                    requests.patch(
                        url + "/rest/v1/report_eng",
                        headers=headers,
                        params={"id": "eq." + found[0]["id"]},
                        json=payload,
                        timeout=60,
                    ),
                    "Update " + area,
                ).json()
            else:
                payload["id"] = str(
                    uuid.uuid5(uuid.NAMESPACE_URL, f"report-eng:{area}:{DAY}")
                )
                payload["user_id"] = user_id
                row = check(
                    requests.post(
                        url + "/rest/v1/report_eng",
                        headers=headers,
                        json=payload,
                        timeout=60,
                    ),
                    "Insert " + area,
                ).json()
            if len(row) != 1:
                raise RuntimeError(f"{area} write returned {row}")
            imported.append(
                {
                    "area": area,
                    "id": row[0]["id"],
                    "pic": row[0]["pic"],
                    "items": len(row[0]["report_items"]),
                    "photos": sum(
                        len(item["imagePaths"]) for item in row[0]["report_items"]
                    ),
                }
            )
            print(area, imported[-1])
    finally:
        set_profile_area(url, headers, user_id, original_area)

    (OUT / "imported_manifest.json").write_text(
        json.dumps({"reports": imported}, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(json.dumps({"imported": imported}, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
