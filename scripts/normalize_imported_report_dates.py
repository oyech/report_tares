#!/usr/bin/env python3
"""Normalize imported date-only reports to noon WIB to avoid UTC day shifts."""

from __future__ import annotations

import json
import os
import re
from pathlib import Path

import requests


ROOT = Path(__file__).resolve().parents[1]


def dart_default(path: Path, field: str) -> str:
    text = path.read_text(encoding="utf-8")
    match = re.search(
        rf"static const {re.escape(field)} = String\.fromEnvironment\([\s\S]*?defaultValue:\s*'([^']+)'",
        text,
    )
    if not match:
        raise RuntimeError(f"Cannot find {field} in {path}")
    return match.group(1)


def main() -> None:
    config = ROOT / "lib/config/supabase_config.dart"
    url = dart_default(config, "url").rstrip("/")
    key = dart_default(config, "anonKey")
    owners = [
        (
            "baban.subandi@report-tares.app",
            os.environ["REPORT_ENG_BABAN_PASSWORD"],
            ROOT / "output/import/tower_a_02-05_sep_2026/imported_manifest.json",
        ),
        (
            "tri.sumantri@report-tares.app",
            os.environ["REPORT_ENG_TRI_PASSWORD"],
            ROOT / "output/import/tower_b_02-05_sep_2026/imported_manifest.json",
        ),
    ]
    updated = []
    for email, password, manifest_path in owners:
        auth = requests.post(
            f"{url}/auth/v1/token?grant_type=password",
            headers={"apikey": key},
            json={"email": email, "password": password},
            timeout=30,
        )
        auth.raise_for_status()
        token = auth.json()["access_token"]
        headers = {
            "apikey": key,
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/json",
            "Prefer": "return=representation",
        }
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        for report in manifest["reports"]:
            day = report["created_date"][:10]
            response = requests.patch(
                f"{url}/rest/v1/report_eng",
                headers=headers,
                params={"id": f"eq.{report['id']}"},
                json={"created_date": f"{day}T12:00:00+07:00"},
                timeout=30,
            )
            response.raise_for_status()
            rows = response.json()
            if len(rows) != 1:
                raise RuntimeError(f"Report {report['id']} was not updated")
            updated.append((rows[0]["id"], rows[0]["created_date"]))
    print(json.dumps({"updated": len(updated), "dates": [date for _, date in updated]}))


if __name__ == "__main__":
    main()
