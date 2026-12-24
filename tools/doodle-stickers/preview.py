"""design.py → 콘택트 시트 SVG: 위 절반은 어두운 바탕 + 화이트 선, 아래 절반은 밝은 바탕 + 블랙 선.
포인트 색(효과 스티커 · 알록달록 하트)은 두 바탕 모두 같은 색.
Run: python3 -I tools/doodle-stickers/preview.py <out.svg> [열 수]   (ONLY=smile,fxBoom 으로 일부만, SHELF=blob 으로 묶음만)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from design import DESIGNS as ALL, DETAIL

only = os.environ.get("ONLY")
shelves = os.environ.get("SHELF")
DESIGNS = [d for d in ALL if (not only or d[0] in only.split(",")) and (not shelves or d[1] in shelves.split(","))]
COLS = int(sys.argv[2]) if len(sys.argv) > 2 else 8
CELL = 180
HALVES = [("#141518", "#ffffff", "#8a8d94"), ("#f2efe9", "#121212", "#8c8579")]
TITLES = {"mood": "기분", "effect": "효과", "deco": "데코", "blob": "블롭"}

rows = (len(DESIGNS) + COLS - 1) // COLS
width, half = CELL * COLS, CELL * rows
parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{half * 2}">']
for h, (bg, ink, label) in enumerate(HALVES):
    parts.append(f'<rect x="0" y="{h * half}" width="{width}" height="{half}" fill="{bg}"/>')
    for n, (name, shelf, fn) in enumerate(DESIGNS):
        r, c = divmod(n, COLS)
        x, y = c * CELL, h * half + r * CELL
        k = (CELL - 44) / 100
        parts.append(f'<g transform="translate({x + 22},{y + 10}) scale({k})" stroke-linecap="round" stroke-linejoin="round">')
        for e in fn():
            if e[0] in ("fill", "dfill"):
                parts.append(f'<path d="{e[1]}" fill="{ink if e[0] == "fill" else DETAIL}"/>')
            elif e[0] == "accent":
                parts.append(f'<path d="{e[1]}" fill="{e[2]}"/>')
            else:
                kind, d, w, dash = e
                da = f' stroke-dasharray="{",".join(f"{v:.2f}" for v in dash)}"' if dash else ""
                parts.append(f'<path d="{d}" fill="none" stroke="{ink if kind == "line" else DETAIL}" stroke-width="{w}"{da}/>')
        parts.append("</g>")
        parts.append(f'<text x="{x + CELL / 2}" y="{y + CELL - 10}" text-anchor="middle" font-family="Helvetica, Arial" '
                     f'font-size="12" fill="{label}">{TITLES[shelf]} · {name}</text>')
parts.append("</svg>")
open(sys.argv[1], "w").write("\n".join(parts))
print(width, half * 2)
