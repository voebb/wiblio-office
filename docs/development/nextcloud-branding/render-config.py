#!/usr/bin/env python3
"""Render the Nextcloud Custom CSS setting while preserving other rules."""

from base64 import b64encode
from hashlib import sha256
import json
from pathlib import Path
import re
import sys

assets = Path(__file__).resolve().parent
stylesheet = (assets / "share-password.css").read_text()
for placeholder, filename in (
    ("__WIBLIO_BOOK__", "book.svg"),
    ("__WIBLIO_OFFICE_LOGO__", "wiblio-office.svg"),
):
    encoded = b64encode((assets / filename).read_bytes()).decode("ascii")
    stylesheet = stylesheet.replace(placeholder, "data:image/svg+xml;base64," + encoded)

start = "/* BEGIN WIBLIO OFFICE SHARE PASSWORD */"
end = "/* END WIBLIO OFFICE SHARE PASSWORD */"
existing = sys.stdin.read()
if existing.count(start) != existing.count(end) or existing.count(start) > 1:
    raise SystemExit("Expected at most one complete Wiblio Office CSS block")
if start in existing:
    if existing.index(start) >= existing.index(end):
        raise SystemExit("The Wiblio Office CSS block markers are out of order")
    block = re.escape(start) + r".*?" + re.escape(end)
    stylesheet = re.sub(block, lambda _: stylesheet.rstrip(), existing, count=1, flags=re.S)
elif existing.strip():
    stylesheet = existing.rstrip() + "\n\n" + stylesheet

version = sha256(stylesheet.rstrip("\n").encode()).hexdigest()[:16]
json.dump(
    {"apps": {"theming_customcss": {"customcss": stylesheet, "cachebuster": version}}},
    sys.stdout,
)
