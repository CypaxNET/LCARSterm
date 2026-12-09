#!/usr/bin/env python3
"""
Creates the LCARS font of the application from the Google font "Antonio".

Antonio is drawn larger than the former font Helvetica UltraCompressed at the
same pixel size (cap height 86 % instead of 71 % of the font size). So that
all font sizes in the QML code stay as they are, the glyphs are scaled down
to the cap height of the former font. The family is renamed to "LCARS Antonio"
so that it can't be mixed up with an installed original Antonio.

Antonio is licensed under the SIL Open Font License 1.1 without Reserved Font
Name, so modified versions may be distributed under the same license.

Usage (needs fontTools: pip install fonttools):
    python tools/make_lcars_font.py
Reads   src/fonts/Antonio/static/Antonio-<Weight>.ttf
Writes  src/fonts/Antonio/lcars/LCARSAntonio-<Weight>.ttf
"""
from pathlib import Path

from fontTools.ttLib import TTFont
from fontTools.ttLib.scaleUpem import scale_upem

SCALE = 0.83                 # cap height Helvetica UltraCompressed / Antonio
FAMILY = "LCARS Antonio"
WEIGHTS = ["SemiBold", "Bold"]

ROOT = Path(__file__).resolve().parent.parent
SOURCE_DIR = ROOT / "src" / "fonts" / "Antonio" / "static"
TARGET_DIR = ROOT / "src" / "fonts" / "Antonio" / "lcars"


def make(weight: str) -> None:
    font = TTFont(SOURCE_DIR / f"Antonio-{weight}.ttf")
    upem = font["head"].unitsPerEm

    # scale all outlines and metrics down, then restore the em size
    scale_upem(font, round(upem * SCALE))
    font["head"].unitsPerEm = upem

    # Only two styles in the family: SemiBold as "Regular" (normal text) and
    # Bold for font.bold. The weight classes (600, 700) stay unchanged.
    name = font["name"]
    style = "Bold" if weight == "Bold" else "Regular"
    name.names = [rec for rec in name.names if rec.nameID not in (16, 17)]
    for rec in list(name.names):
        if rec.nameID == 1:              # family
            name.setName(FAMILY, 1, rec.platformID, rec.platEncID, rec.langID)
        elif rec.nameID == 2:            # style
            name.setName(style, 2, rec.platformID, rec.platEncID, rec.langID)
        elif rec.nameID == 4:            # full name
            name.setName(f"{FAMILY} {weight}", 4, rec.platformID, rec.platEncID, rec.langID)
        elif rec.nameID == 6:            # PostScript name
            name.setName(f"LCARSAntonio-{weight}", 6, rec.platformID, rec.platEncID, rec.langID)
        elif rec.nameID == 3:            # unique ID
            name.setName(f"LCARSAntonio-{weight};scaled {SCALE}", 3, rec.platformID, rec.platEncID, rec.langID)

    TARGET_DIR.mkdir(parents=True, exist_ok=True)
    target = TARGET_DIR / f"LCARSAntonio-{weight}.ttf"
    font["OS/2"].fsSelection = (font["OS/2"].fsSelection & ~0x61) | (0x20 if style == "Bold" else 0x40)
    font["head"].macStyle = 1 if style == "Bold" else 0
    font.save(target)
    print("written", target)


if __name__ == "__main__":
    for w in WEIGHTS:
        make(w)
