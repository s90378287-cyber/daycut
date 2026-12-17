"""design.py → 배경 5종(어두운 사진 · 밝은 · 잔디 · 클레이 코트 · 실내) 위 미리보기 SVG.
Run: python3 -I tools/sport-stickers/preview.py <out.svg>   (ONLY=tennis,yoga 로 일부만)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from design import DESIGNS as ALL, OFF
only = os.environ.get('ONLY')
DESIGNS=[d for d in ALL if not only or d[0] in only.split(',')]

OUT = 5  # die-cut outline (units), same as StickerArt.outline
BGS = [("dark photo", "#16181d", "#3b404a"), ("bright", "#f4f1ec", "#dcd6cc"), ("grass", "#3c7a37", "#6aa552"),
       ("clay court", "#b8603d", "#d98b5f"), ("indoor", "#caa982", "#8c6d4f")]

def sticker_svg(elements, x, y, size):
    s = size / 150.0
    g = [f'<g transform="translate({x},{y}) scale({s}) translate({OUT},{OUT})" filter="url(#sh)">']
    g.append(f'<g stroke-linecap="round" stroke-linejoin="round">')
    for d, fillc, strokec, w, dash in elements:   # die-cut pass
        fa = f'#{OFF}' if fillc else 'none'
        g.append(f'<path d="{d}" fill="{fa}" stroke="#{OFF}" stroke-width="{OUT*2 + (w if strokec else 0)}"/>')
    for d, fillc, strokec, w, dash in elements:
        fa = f'#{fillc}' if fillc else 'none'
        sa = f'stroke="#{strokec}" stroke-width="{w}"' if strokec and w > 0 else ''
        da = f'stroke-dasharray="{",".join(map(str, dash))}"' if dash else ''
        g.append(f'<path d="{d}" fill="{fa}" {sa} {da}/>')
    g.append('</g></g>')
    return "\n".join(g)

cell = 200; cols = len(BGS)
rows = len(DESIGNS)
W, H = cell * cols, cell * rows
parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}">',
         '<defs><filter id="sh" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dx="0" dy="3" stdDeviation="5" flood-color="#000" flood-opacity="0.3"/></filter>']
for i, (_, a, b) in enumerate(BGS):
    parts.append(f'<linearGradient id="bg{i}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>')
parts.append('</defs>')
for r, (name, fn) in enumerate(DESIGNS):
    els = fn()
    for c in range(cols):
        parts.append(f'<rect x="{c*cell}" y="{r*cell}" width="{cell}" height="{cell}" fill="url(#bg{c})"/>')
        parts.append(sticker_svg(els, c*cell + 20, r*cell + 14, 160))
    parts.append(f'<text x="6" y="{r*cell+194}" font-family="monospace" font-size="12" fill="#fff">{name}</text>')
parts.append('</svg>')
open(sys.argv[1], "w").write("\n".join(parts))
print(W, H)
