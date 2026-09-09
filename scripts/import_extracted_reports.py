#!/usr/bin/env python3
"""Upload extracted report photos to ImageKit and upsert reports to Supabase."""

from __future__ import annotations

import base64
import argparse
import json
import os
import re
import sys
from pathlib import Path

import requests


ROOT = Path(__file__).resolve().parents[1]
def dart_default(path: Path, field: str) -> str:
    text = path.read_text(encoding="utf-8")
    pattern = rf"static const {re.escape(field)} = String\.fromEnvironment\([\s\S]*?defaultValue:\s*'([^']+)'"
    match = re.search(pattern, text)
    if not match:
        raise RuntimeError(f"Cannot find {field} in {path}")
    return match.group(1)


def check(response: requests.Response, action: str) -> requests.Response:
    if response.ok:
        return response
    detail = response.text[:1000]
    raise RuntimeError(f"{action} failed ({response.status_code}): {detail}")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--package", required=True)
    parser.add_argument("--email", required=True)
    parser.add_argument("--area", required=True)
    parser.add_argument("--imagekit-folder", required=True)
    args = parser.parse_args()

    package = (ROOT / args.package).resolve()
    manifest = package / "manifest.json"
    result = package / "imported_manifest.json"
    state_file = package / ".upload_state.json"
    password = os.environ.get("REPORT_ENG_OWNER_PASSWORD")
    if not password:
        raise RuntimeError("REPORT_ENG_OWNER_PASSWORD is required")

    supabase_config = ROOT / "lib/config/supabase_config.dart"
    imagekit_config = ROOT / "lib/config/imagekit_config.dart"
    supabase_url = dart_default(supabase_config, "url").rstrip("/")
    anon_key = dart_default(supabase_config, "anonKey")
    imagekit_private = dart_default(imagekit_config, "privateKey")

    auth = check(
        requests.post(
            f"{supabase_url}/auth/v1/token?grant_type=password",
            headers={"apikey": anon_key, "Content-Type": "application/json"},
            json={"email": args.email, "password": password},
            timeout=30,
        ),
        "Supabase login",
    ).json()
    token = auth["access_token"]
    user_id = auth["user"]["id"]
    sb_headers = {"apikey": anon_key, "Authorization": f"Bearer {token}"}

    profile_rows = check(
        requests.get(
            f"{supabase_url}/rest/v1/profiles",
            headers=sb_headers,
            params={"id": f"eq.{user_id}", "select": "id,display_name,area_kerja,role"},
            timeout=30,
        ),
        "Read owner profile",
    ).json()
    if len(profile_rows) != 1:
        raise RuntimeError("Owner profile was not found")
    profile = profile_rows[0]
    if profile.get("area_kerja") != args.area:
        raise RuntimeError(
            f"Owner area is {profile.get('area_kerja')!r}, expected {args.area!r}"
        )

    data = json.loads(manifest.read_text(encoding="utf-8"))
    state = json.loads(state_file.read_text(encoding="utf-8")) if state_file.exists() else {}
    upload_auth = base64.b64encode(f"{imagekit_private}:".encode()).decode()

    upload_count = 0
    reused_count = 0
    for report in data["reports"]:
        day = report["created_date"][:10]
        for item in report["report_items"]:
            # ImageKit folder names reject some punctuation (including dots),
            # while report locations should retain their original display text.
            location_folder = re.sub(
                r"[^A-Za-z0-9_-]+", "_", item["location"].strip()
            ).strip("_") or "general"
            urls = []
            for filename in item.pop("imageFiles"):
                state_key = f"{day}/{item['location']}/{filename}"
                if state_key in state:
                    urls.append(state[state_key])
                    reused_count += 1
                    continue
                photo = package / "photos" / filename
                with photo.open("rb") as stream:
                    response = requests.post(
                        "https://upload.imagekit.io/api/v1/files/upload",
                        headers={"Authorization": f"Basic {upload_auth}"},
                        files={"file": (filename, stream, "image/jpeg")},
                        data={
                            "fileName": filename,
                            "folder": f"/{args.imagekit_folder.strip('/')}/{day}/{location_folder}",
                            "useUniqueFileName": "false",
                            "overwriteFile": "true",
                        },
                        timeout=60,
                    )
                body = check(response, f"Upload {filename}").json()
                url = body["url"]
                state[state_key] = url
                state_file.write_text(
                    json.dumps(state, ensure_ascii=False, indent=2), encoding="utf-8"
                )
                urls.append(url)
                upload_count += 1
            item["imagePaths"] = urls
            item["status"] = f"ProgressStatus.{item['status']}"
        report.pop("source_pdf", None)
        report["user_id"] = user_id

    rows = data["reports"]
    inserted = check(
        requests.post(
            f"{supabase_url}/rest/v1/report_eng?on_conflict=id",
            headers={
                **sb_headers,
                "Content-Type": "application/json",
                "Prefer": "resolution=merge-duplicates,return=representation",
            },
            json=rows,
            timeout=60,
        ),
        "Upsert report_eng",
    ).json()

    result.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps({
        "profile": profile,
        "uploaded": upload_count,
        "reused": reused_count,
        "reports_upserted": len(inserted),
        "items": sum(len(row["report_items"]) for row in inserted),
        "result": str(result),
    }, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        raise SystemExit(1)
