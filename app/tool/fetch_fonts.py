#!/usr/bin/env python3
"""تنزيل خطوط Cairo و Tajawal من مستودع google/fonts إلى assets/fonts.

بيشتغل تلقائياً في GitHub Actions قبل flutter pub get، وممكن تشغّله محلياً:
    python3 tool/fetch_fonts.py
"""
from __future__ import annotations

import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "fonts"
BASE = "https://raw.githubusercontent.com/google/fonts/main"

FILES = {
    "Cairo-Variable.ttf": f"{BASE}/ofl/cairo/Cairo%5Bslnt%2Cwght%5D.ttf",
    "Tajawal-Regular.ttf": f"{BASE}/ofl/tajawal/Tajawal-Regular.ttf",
    "Tajawal-Medium.ttf": f"{BASE}/ofl/tajawal/Tajawal-Medium.ttf",
    "Tajawal-Bold.ttf": f"{BASE}/ofl/tajawal/Tajawal-Bold.ttf",
    "Tajawal-ExtraBold.ttf": f"{BASE}/ofl/tajawal/Tajawal-ExtraBold.ttf",
    "Tajawal-Black.ttf": f"{BASE}/ofl/tajawal/Tajawal-Black.ttf",
}

MIN_SIZE = 20_000


def fetch(name: str, url: str) -> None:
    dest = OUT / name
    if dest.exists() and dest.stat().st_size > MIN_SIZE:
        return
    req = urllib.request.Request(url, headers={"User-Agent": "kalimat-build/1.0"})
    with urllib.request.urlopen(req, timeout=90) as resp:
        data = resp.read()
    if len(data) < MIN_SIZE:
        raise RuntimeError(f"downloaded {name} is too small ({len(data)} bytes)")
    dest.write_bytes(data)
    print(f"{name}: {len(data)} bytes")


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, url in FILES.items():
        fetch(name, url)
    return 0


if __name__ == "__main__":
    sys.exit(main())
