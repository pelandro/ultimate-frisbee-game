"""Genera assets/fonti/moneta.ttf, il carattere della moneta che compare al posto di «crediti»: i pixel sono quelli di legacy-pwa/src/10-css/08-moneta.css.
Serve un font a colori (tabelle COLR/CPAL): Godot non tinge i suoi segni con il colore della scritta. Uso: python3 tools/grafica/genera-moneta.py  (pip: fonttools)."""
import os
import re

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

RADICE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
CODICE = 0xE000
EM = 1100                       # 1100 unita' per quadratone: la moneta e' larga .95em (95 unita' a pixel) e scende di .14em sotto la riga
PIXEL = 95
SOTTO = 154

css = open(os.path.join(RADICE, "legacy-pwa", "src", "10-css", "08-moneta.css"), encoding="utf-8").read()
pixel = re.findall(r"x='(\d+)'%20y='(\d+)'%20width='1'%20height='1'%20fill='%23([0-9a-f]{6})'", css)
colori = sorted({c for _, _, c in pixel})


def contorno(punti):
    penna = TTGlyphPen(None)
    for x, y in punti:
        x0, y0 = x * PIXEL, (10 - y) * PIXEL - SOTTO
        penna.moveTo((x0, y0))
        penna.lineTo((x0, y0 + PIXEL))
        penna.lineTo((x0 + PIXEL, y0 + PIXEL))
        penna.lineTo((x0 + PIXEL, y0))
        penna.closePath()
    return penna.glyph()


tutti = [(int(x), int(y)) for x, y, _ in pixel]
strati = {"moneta.%d" % i: [(int(x), int(y)) for x, y, c in pixel if c == colore] for i, colore in enumerate(colori)}
ordine = [".notdef", "moneta"] + list(strati)
glifi = {".notdef": TTGlyphPen(None).glyph(), "moneta": contorno(tutti)}
for nome, punti in strati.items():
    glifi[nome] = contorno(punti)

fb = FontBuilder(EM, isTTF=True)
fb.setupGlyphOrder(ordine)
fb.setupCharacterMap({CODICE: "moneta"})
fb.setupGlyf(glifi)
larghezza = 11 * PIXEL
fb.setupHorizontalMetrics({n: (larghezza, min((x for x, _ in strati.get(n, tutti)), default=0) * PIXEL if n != ".notdef" else 0) for n in ordine})
fb.setupHorizontalHeader(ascent=900, descent=-SOTTO)
fb.setupNameTable({"familyName": "Moneta Pixel Ultimate", "styleName": "Regular"})
fb.setupOS2(sTypoAscender=900, sTypoDescender=-SOTTO, usWinAscent=900, usWinDescent=SOTTO)
fb.setupPost()
fb.setupCOLR({"moneta": [("moneta.%d" % i, i) for i in range(len(colori))]})
fb.setupCPAL([[tuple(int(c[j:j + 2], 16) / 255 for j in (0, 2, 4)) + (1.0,) for c in colori]])
fb.font["head"].created = fb.font["head"].modified = 0
fb.font.recalcTimestamp = False
fb.save(os.path.join(RADICE, "assets", "fonti", "moneta.ttf"))
print("assets/fonti/moneta.ttf: %d pixel, %d colori" % (len(pixel), len(colori)))
