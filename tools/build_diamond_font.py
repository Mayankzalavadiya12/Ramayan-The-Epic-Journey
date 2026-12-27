#!/usr/bin/env python3
"""The diamond of the game, drawn here as a tiny colour font (COLR), so that it
sits inside any line of text, at any size. It is the character U+E000.
Run: python3 tools/build_diamond_font.py"""
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

L, R, TOP, GIRDLE, POINT = 40, 1000, 790, 540, -70
# The crown: corners of the table above, and the points along the girdle below.
T = [(250, TOP), (400, TOP), (640, TOP), (790, TOP)]
G = [(L, GIRDLE), (250, GIRDLE - 20), (520, GIRDLE - 40), (790, GIRDLE - 20), (R, GIRDLE)]
P = (520, POINT)

LAYERS = [
    # A dark rim, so that the stone stands out on a light button.
    ("#04182e", [(225, TOP + 35), (815, TOP + 35), (R + 35, GIRDLE), (520, POINT - 50), (L - 35, GIRDLE)]),
    # Crown, left to right.
    ("#8fe6ff", [G[0], T[0], G[1]]),
    ("#d9f8ff", [T[0], T[1], G[1]]),
    ("#4cc4f0", [T[1], G[2], G[1]]),
    ("#aeeeff", [T[1], T[2], G[2]]),
    ("#2f9fd8", [T[2], G[3], G[2]]),
    ("#e8fcff", [T[2], T[3], G[3]]),
    ("#5fd0f5", [T[3], G[4], G[3]]),
    # Pavilion: long facets down to the point.
    ("#2b9bd6", [G[0], G[1], P]),
    ("#8ae4ff", [G[1], (390, GIRDLE - 30), P]),
    ("#155e96", [(390, GIRDLE - 30), G[2], P]),
    ("#c6f5ff", [G[2], (650, GIRDLE - 30), P]),
    ("#3ab4e8", [(650, GIRDLE - 30), G[3], P]),
    ("#10507f", [G[3], G[4], P]),
    # The glint.
    ("#ffffff", [(720, 930), (748, 750), (900, 700), (748, 668), (720, 510), (692, 668), (560, 705), (692, 750)]),
]

def shape(points):
    pen = TTGlyphPen(None)
    # Contours run clockwise.
    area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(points, points[1:] + points[:1]))
    if area > 0:
        points = points[::-1]
    pen.moveTo(points[0])
    for point in points[1:]:
        pen.lineTo(point)
    pen.closePath()
    return pen.glyph()

names = [".notdef", "diamond"] + ["layer%d" % i for i in range(len(LAYERS))]
glyphs = {".notdef": TTGlyphPen(None).glyph(), "diamond": shape(LAYERS[0][1])}
glyphs.update({"layer%d" % i: shape(points) for i, (_, points) in enumerate(LAYERS)})
builder = FontBuilder(1000, isTTF=True)
builder.setupGlyphOrder(names)
builder.setupCharacterMap({0xE000: "diamond"})
builder.setupGlyf(glyphs)
builder.setupHorizontalMetrics({name: (1080, getattr(glyphs[name], "xMin", 0)) for name in names})
builder.setupHorizontalHeader(ascent=930, descent=-200)
builder.setupNameTable({"familyName": "RamayanDiamond", "styleName": "Regular"})
builder.setupOS2(sTypoAscender=930, sTypoDescender=-200, usWinAscent=930, usWinDescent=200)
builder.setupPost()
colours = [c for c, _ in LAYERS]
builder.setupCPAL([[tuple(int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)) + (1.0,) for c in colours]])
builder.setupCOLR({"diamond": [("layer%d" % i, i) for i in range(len(LAYERS))]}, version=0)
builder.save("assets/fonts/Diamond.ttf")
print("assets/fonts/Diamond.ttf written")
