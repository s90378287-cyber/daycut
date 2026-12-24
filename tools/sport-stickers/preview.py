"""design.py → 콘택트 시트 SVG: 위 절반은 어두운 바탕 + 화이트 선, 아래 절반은 밝은 바탕 + 블랙 선.
Run: python3 -I tools/sport-stickers/preview.py <out.svg> [열 수]   (ONLY=tennis,yoga 로 일부만)
PNG 가 필요하면 브라우저로 열어 캡처한다 (예: Playwright chromium 으로 스크린샷)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from design import DESIGNS as ALL

only = os.environ.get("ONLY")
DESIGNS = [d for d in ALL if not only or d[0] in only.split(",")]
COLS = int(sys.argv[2]) if len(sys.argv) > 2 else 8
CELL = 180          # 칸 크기 (px)
UNIT = 100.0        # 그림 좌표 단위
HALVES = [("#141518", "#ffffff", "#8a8d94"), ("#f2efe9", "#121212", "#8c8579")]

rows = (len(DESIGNS) + COLS - 1) // COLS
width, half = CELL * COLS, CELL * rows
parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{half * 2}">']
for h, (bg, ink, label) in enumerate(HALVES):
    parts.append(f'<rect x="0" y="{h * half}" width="{width}" height="{half}" fill="{bg}"/>')
    for n, (name, fn) in enumerate(DESIGNS):
        r, c = divmod(n, COLS)
        x, y = c * CELL, h * half + r * CELL
        k = (CELL - 44) / UNIT
        parts.append(f'<g transform="translate({x + 22},{y + 10}) scale({k})" stroke-linecap="round" stroke-linejoin="round">')
        for e in fn():
            if e[0] == "fill":
                parts.append(f'<path d="{e[1]}" fill="{ink}"/>')
            else:
                _, d, w, dash = e
                da = f' stroke-dasharray="{",".join(f"{v:.2f}" for v in dash)}"' if dash else ""
                parts.append(f'<path d="{d}" fill="none" stroke="{ink}" stroke-width="{w}"{da}/>')
        parts.append("</g>")
        parts.append(f'<text x="{x + CELL / 2}" y="{y + CELL - 10}" text-anchor="middle" font-family="Helvetica, Arial" '
                     f'font-size="12" fill="{label}">{name}</text>')
parts.append("</svg>")
open(sys.argv[1], "w").write("\n".join(parts))
print(width, half * 2)
