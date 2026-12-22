"""Writes src/ui/icons.ts: the app's own icons as SVG paths.

The glyphs come from lib/core/theme/app_icons.dart, so the web and the
Android app always show the same drawing. Run it again after a change there:

    python3 scripts/icons.py      (needs: pip install fonttools)
"""

import re
from pathlib import Path

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

web = Path(__file__).resolve().parent.parent
repo = web.parent
dart = (repo / "lib/core/theme/app_icons.dart").read_text()
source = "\n".join(p.read_text() for p in (web / "src").rglob("*.ts*") if p.name not in ("icons.ts", "glyph.tsx"))

# Names only the web uses: (outline, solid) in Cupertino Icons.
OWN = {
    "ArrowSquareOut": (0xF539, 0xF53A),
    "ArrowsInSimple": (0xF37D, None),
    "ArrowsLeftRight": (0xF50B, None),
    "ChatsCircle": (0xF5A4, 0xF8BD),
    "Circle": (0xF401, 0xF400),
    "Copy": (0xF634, 0xF635),
    "Desktop": (0xF625, None),
    "Flag": (0xF42C, 0xF66F),
    "HandArrowUp": (0xF6B1, 0xF6B2),
    "HandPalm": (0xF6B1, 0xF6B2),
    "LockKey": (0xF4C8, 0xF4C9),
    "LockSimple": (0xF4C8, 0xF4C9),
    "Password": (0xF806, None),
    "Pause": (0xF477, 0xF478),
    "PhoneDisconnect": (0xF75F, 0xF762),
    "PhoneSlash": (0xF75F, 0xF762),
    "Play": (0xF487, 0xF488),
    "Scroll": (0xF638, 0xF639),
    "Shield": (0xF7CF, 0xF7D0),
    "StarFour": (0xF7E8, None),
    "Stop": (0xF828, 0xF82B),
    "Tag": (0xF48C, 0xF48D),
    "User": (0xF47D, 0xF47E),
    "Users": (0xF740, 0xF741),
    "UserCirclePlus": (0xF74A, 0xF74B),
}

entry = re.compile(r"static const (\w+) = IconData\(\s*(0x\w+),\s*fontFamily: '(\w+)'")
outlines, solids = dart.split("abstract final class AppIconsFill")
known = {n: (int(c, 16), f) for n, c, f in entry.findall(outlines)}
filled = {n: (int(c, 16), f) for n, c, f in entry.findall(solids)}

font = TTFont(repo / "assets/fonts/cupertino/CupertinoIcons.ttf")
glyphs, names = font.getGlyphSet(), font.getBestCmap()
em = font["head"].unitsPerEm
middle = (font["hhea"].ascent + font["hhea"].descent) / 2


def path(code):
    glyph = glyphs[names[code]]
    pen = SVGPathPen(glyphs, ntos=lambda v: str(round(v)))
    k = 960 / em
    glyph.draw(TransformPen(pen, (k, 0, 0, -k, 480 - k * glyph.width / 2, 480 + k * middle)))
    return pen.getCommands()


used = sorted(set(re.findall(r"\b([A-Z][A-Za-z]*)Icon\b", source)) - {"Event"})
drawn, borrowed = [], []
for name in used:
    key = name[0].lower() + name[1:]
    if name in OWN:
        line, solid = OWN[name]
    else:
        code, family = known.get(key) or filled[key]
        if family.startswith("Phosphor"):
            borrowed.append(name)
            continue
        line = code
        solid = filled.get(key, (None,))[0]
    parts = [path(line)] + ([path(solid)] if solid and solid != line else [])
    args = ",\n  ".join(f"'{p}'" for p in parts)
    drawn.append(f"export const {name}Icon = glyph(\n  {args},\n);")

imports = ",\n".join(f"  {n}Icon as {n}" for n in borrowed)
(web / "src/ui/icons.ts").write_text(
    "// Written by scripts/icons.py from the app's own icons: do not edit.\n"
    f"import {{\n{imports},\n}} from '@phosphor-icons/react';\n"
    "import { glyph, line } from './glyph';\n\n"
    + "\n".join(f"export const {n}Icon = line({n});" for n in borrowed)
    + "\n"
    + "\n".join(drawn)
    + "\n"
)
print(len(drawn), "drawn,", len(borrowed), "from Phosphor:", *borrowed)
