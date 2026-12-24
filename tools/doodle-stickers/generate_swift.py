"""design.py → DAYCUT.swiftpm/Services/Story/DoodleStickerArt.swift
Run: python3 -I tools/doodle-stickers/generate_swift.py <output.swift>"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from design import DESIGNS, LINE as W, DETAIL

def num(v):
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s

def mark(e):
    if e[0] == "fill":
        return f'.fill("{e[1]}")'
    if e[0] == "dfill":
        return f'.detailFill("{e[1]}")'
    if e[0] == "accent":
        return f'.accent("{e[1]}", 0x{e[2][1:].upper()})'
    kind, d, w, dash = e
    width = "" if abs(w - W) < 1e-9 else f", {num(w)}"
    extra = f", dash: [{', '.join(num(x) for x in dash)}]" if dash else ""
    return f'.{"line" if kind == "line" else "detail"}("{d}"{width}{extra})'

out = []
w = out.append
w("// 자동 생성 파일 — 직접 고치지 말고 tools/doodle-stickers/design.py 를 고친 뒤")
w("// `python3 -I tools/doodle-stickers/generate_swift.py DAYCUT.swiftpm/Services/Story/DoodleStickerArt.swift` 로 다시 만든다.")
w("import UIKit")
w("")
w("/// 스티커 탭 두들 그림 (기분 · 효과 · 데코). 좌표는 100×100 단위(위가 y = 0, 여백 균일)의 SVG 경로 문자열.")
w("/// 테두리 선 · 채움 밖 선과 작은 채움은 스탬프 색, `accent` 는 고정 포인트 색 채움,")
w("/// `detail` · `detailFill` 은 채움 위 안쪽 디테일(눈 · 입 · 주름)의 고정 진한 색 (흰 잉크여도 밝은 채움 위에서 보이게).")
w("enum DoodleStickerShapes {")
w("    struct Mark {")
w("        let d: String")
w("        /// 0 이면 채움")
w("        let width: CGFloat")
w("        let dash: [CGFloat]?")
w("        /// 고정 색 (0xRRGGBB). nil 이면 스탬프 색. 채움(width 0)이면 포인트 색, 선이면 안쪽 디테일 색")
w("        let accent: UInt32?")
w("")
w(f"        static func line(_ d: String, _ width: CGFloat = {num(W)}, dash: [CGFloat]? = nil) -> Mark {{ Mark(d: d, width: width, dash: dash, accent: nil) }}")
w("        static func fill(_ d: String) -> Mark { Mark(d: d, width: 0, dash: nil, accent: nil) }")
w("        static func accent(_ d: String, _ rgb: UInt32) -> Mark { Mark(d: d, width: 0, dash: nil, accent: rgb) }")
w(f"        static func detail(_ d: String, _ width: CGFloat = {num(W)}, dash: [CGFloat]? = nil) -> Mark {{ Mark(d: d, width: width, dash: dash, accent: detailColor) }}")
w("        static func detailFill(_ d: String) -> Mark { Mark(d: d, width: 0, dash: nil, accent: detailColor) }")
w("    }")
w("")
w("    /// 채움 위 안쪽 디테일 색 (스탬프 색과 상관없이 고정)")
w(f"    static let detailColor: UInt32 = 0x{DETAIL[1:].upper()}")
w("")
w("    static func uiColor(_ rgb: UInt32) -> UIColor {")
w("        UIColor(red: CGFloat((rgb >> 16) & 0xFF) / 255, green: CGFloat((rgb >> 8) & 0xFF) / 255, blue: CGFloat(rgb & 0xFF) / 255, alpha: 1)")
w("    }")
w("")
w("    /// 기분 · 데코 선 두께 (단위). 효과 스티커 테두리는 조금 더 굵다.")
w(f"    static let lineWidth: CGFloat = {num(W)}")
w("")
w("    static func elements(_ sticker: DoodleSticker, color: UIColor) -> [StickerArt.Element] {")
w("        marks(sticker).map { mark in")
w("            let path = SVGPathData.path(mark.d)")
w("            let paint = mark.accent.map(uiColor) ?? color")
w("            return mark.width > 0")
w("                ? .shape(path, fill: nil, stroke: paint, lineWidth: mark.width, dash: mark.dash)")
w("                : .shape(path, fill: paint, stroke: nil, lineWidth: 0, dash: nil)")
w("        }")
w("    }")
w("")
w("    static func marks(_ sticker: DoodleSticker) -> [Mark] {")
w("        switch sticker {")
for name, shelf, fn in DESIGNS:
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
