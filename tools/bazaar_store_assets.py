"""Builds the Cafe Bazaar store assets from existing project files.

Run: python tools/bazaar_store_assets.py
Output: docs/store-files/ (icon, Persian screenshots) for manual upload.
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs" / "store-files"
OUT.mkdir(parents=True, exist_ok=True)

# 1) 512x512 icon full-bleed (Bazaar requirement: PNG, no transparency is safer).
# `logo.png` is the complete artwork on the navy background, so the logo fills
# the whole icon edge to edge without a white frame.
icon = Image.open(ROOT / "assets" / "logo" / "logo.png").convert("RGB")
icon = icon.resize((512, 512), Image.LANCZOS)
icon.save(OUT / "icon-512.png", optimize=True)

# 2) Persian screenshots: 780x1688 from docs/screenshots/fa-light-*.webp -> PNG.
shots = sorted((ROOT / "docs" / "screenshots").glob("fa-light-*.webp"))
for i, p in enumerate(shots, start=1):
    name = p.stem.replace("fa-light-", "")
    im = Image.open(p).convert("RGB")
    out = OUT / f"{i:02d}-{name}.png"
    im.save(out, optimize=True)

print("icon:", (OUT / "icon-512.png").stat().st_size)
for f in sorted(OUT.glob("*.png")):
    print(f.name, Image.open(f).size)
