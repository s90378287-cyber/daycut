"""design.py → 선화 미리보기 SVG (화이트 선: 어두운 사진 · 잔디 · 클레이 · 실내 / 블랙 선: 밝은 · 실내).
Run: python3 -I tools/sport-stickers/preview.py <out.svg> [열 수]   (ONLY=tennis,yoga 로 일부만)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from design import DESIGNS as ALL

only = os.environ.get("ONLY")
DESIGNS = [d for d in ALL if not only or d[0] in only.split(",")]
BGS = [("#16181d", "#3b404a", "W"), ("#3c7a37", "#6aa552", "W"), ("#b8603d", "#d98b5f", "W"), ("#caa982", "#8c6d4f", "W"),
       ("#f4f1ec", "#dcd6cc", "B"), ("#caa982", "#8c6d4f", "B")]
GROUP = int(sys.argv[2]) if len(sys.argv) > 2 else 1   # 한 줄에 디자인 몇 개

def doodle(elements, x, y, size, color):
    s = size / 140.0
    g = [f'<g transform="translate({x},{y}) scale({s})" filter="url(#{"sw" if color == "#ffffff" else "sb"})" '
         f'stroke-linecap="round" stroke-linejoin="round">']
    for e in elements:
        if e[0] == "fill":
            g.append(f'<path d="{e[1]}" fill="{color}"/>')
        else:
            _, d, w, dash = e
            da = f' stroke-dasharray="{",".join(map(str, dash))}"' if dash else ""
            g.append(f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}"{da}/>')
    g.append("</g>")
    return "\n".join(g)

cell = 120
cols = len(BGS) * GROUP
rows = (len(DESIGNS) + GROUP - 1) // GROUP
parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{cell*cols}" height="{cell*rows}">', "<defs>",
         '<filter id="sw" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dx="0" dy="0" stdDeviation="3" flood-color="#000" flood-opacity="0.35"/></filter>',
         '<filter id="sb" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dx="0" dy="0" stdDeviation="3" flood-color="#fff" flood-opacity="0.3"/></filter>']
for i, (a, b, _) in enumerate(BGS):
    parts.append(f'<linearGradient id="bg{i}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>')
parts.append("</defs>")
for n, (name, fn) in enumerate(DESIGNS):
    els = fn(); r = n // GROUP; g = n % GROUP
    for c, (_, _, tone) in enumerate(BGS):
        x = (g*len(BGS) + c) * cell; y = r * cell
        parts.append(f'<rect x="{x}" y="{y}" width="{cell}" height="{cell}" fill="url(#bg{c})"/>')
        parts.append(doodle(els, x + 14, y + 10, 92, "#ffffff" if tone == "W" else "#121212"))
    parts.append(f'<text x="{g*len(BGS)*cell + 4}" y="{r*cell + 116}" font-family="monospace" font-size="10" fill="#fff">{name}</text>')
parts.append("</svg>")
open(sys.argv[1], "w").write("\n".join(parts))
print(cell*cols, cell*rows)
