"""design.py → DAYCUT.swiftpm/Services/Story/SportStickerArt.swift
Run: python3 -I tools/sport-stickers/generate_swift.py <output.swift>"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from design import DESIGNS, LINE as W

def num(v):
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s

def mark(e):
    if e[0] == "fill":
        return f'.fill("{e[1]}")'
    _, d, w, dash = e
    width = "" if w == W else f", {num(w)}"
    extra = f", dash: [{', '.join(num(x) for x in dash)}]" if dash else ""
    return f'.line("{d}"{width}{extra})'

out = []
w = out.append
w("// 자동 생성 파일 — 직접 고치지 말고 tools/sport-stickers/design.py 를 고친 뒤")
w("// `python3 -I tools/sport-stickers/generate_swift.py DAYCUT.swiftpm/Services/Story/SportStickerArt.swift` 로 다시 만든다.")
w("import UIKit")
w("")
w("/// 종목 스티커 그림: 글자 · 배경판 없이 한 가지 색 파인라인 (대표 = 동작하는 인물, 나머지 = 장비 · 소품).")
w("/// 좌표는 100×100 단위(위가 y = 0, 여백 균일)의 SVG 경로 문자열. 선 두께는 하나. 색은 그릴 때 정한다.")
w("enum SportStickerShapes {")
w("    /// 선 하나 (width 0 이면 채움)")
w("    struct Mark {")
w("        let d: String")
w("        let width: CGFloat")
w("        let dash: [CGFloat]?")
w("")
w(f"        static func line(_ d: String, _ width: CGFloat = {num(W)}, dash: [CGFloat]? = nil) -> Mark {{ Mark(d: d, width: width, dash: dash) }}")
w("        static func fill(_ d: String) -> Mark { Mark(d: d, width: 0, dash: nil) }")
w("    }")
w("")
w("    /// 기본 선 두께 (단위)")
w(f"    static let lineWidth: CGFloat = {num(W)}")
w("")
w("    static func elements(_ doodle: SportDoodle, color: UIColor) -> [StickerArt.Element] {")
w("        marks(doodle).map { mark in")
w("            let path = SVGPathData.path(mark.d)")
w("            return mark.width > 0")
w("                ? .shape(path, fill: nil, stroke: color, lineWidth: mark.width, dash: mark.dash)")
w("                : .shape(path, fill: color, stroke: nil, lineWidth: 0, dash: nil)")
w("        }")
w("    }")
w("")
w("    static func marks(_ doodle: SportDoodle) -> [Mark] {")
w("        switch doodle {")
for name, fn in DESIGNS:
    w(f"        case .{name}:")
    w("            return [")
    for e in fn():
        w(f"                {mark(e)},")
    w("            ]")
w("        }")
w("    }")
w("}")
open(sys.argv[1], "w").write("\n".join(out) + "\n")
print("wrote", sys.argv[1], len(DESIGNS), "doodles", sum(len(l) for l in out), "chars")
