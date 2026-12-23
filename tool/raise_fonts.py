"""Raises the letters of the app's Latin fonts by 0.05 em inside their line.

A browser rounds a font's ascent and descent to whole pixels and floors the
space above a line, so the same text sits about 0.7 px higher in the web app
than in Flutter. The web app is the model: the app's own copies carry an
ascent 0.05 em smaller and a descent 0.05 em larger, their sum unchanged (no
line grows). Run once on fresh copies: python3 tool/raise_fonts.py FILES
"""
import sys

from fontTools.ttLib import TTFont

for path in sys.argv[1:]:
    font = TTFont(path)
    up = round(font["head"].unitsPerEm * 0.05)
    font["hhea"].ascent -= up
    font["hhea"].descent -= up
    font["OS/2"].sTypoAscender -= up
    font["OS/2"].sTypoDescender -= up
    font.save(path)
    print(path, font["hhea"].ascent, font["hhea"].descent)
