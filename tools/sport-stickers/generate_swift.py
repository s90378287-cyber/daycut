"""design.py → DAYCUT.swiftpm/Services/Story/SportStickerArt.swift
Run: python3 -I tools/sport-stickers/generate_swift.py <output.swift>"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from design import DESIGNS

CASE = {"tableTennis": "tableTennis"}
NOTES = {
    "tennis": "딥 그린 라켓 + 라임 공",
    "running": "오프화이트 · 스톤 러닝화 + 테라코타 포인트 · 바람 선 3줄",
    "gym": "차콜 케틀벨 + 라임 불꽃",
    "pilates": "로즈 링 + 세이지 매트 롤",
    "swimming": "아쿠아 고글 + 네이비 물결",
    "yoga": "모브 명상 실루엣 + 샌드 연꽃",
    "hiking": "포레스트 · 미스트 블루 산 + 작은 깃발",
    "cycling": "앰버 프레임 로드 바이크",
    "soccer": "오프화이트 · 차콜 축구공 + 민트 모션 선",
    "badminton": "네이비 · 라일락 라켓 + 셔틀콕",
    "tableTennis": "테라코타 패들 + 크림 공 궤적",
    "boxing": "버건디 레드 글러브 + 골드 스파크",
    "other": "판 없이 라임 번개 + 스파클",
}

def num(v):
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s

def element(d, fillc, strokec, w, dash):
    if fillc and not strokec:
        return f'fill("{d}", 0x{fillc})'
    if strokec and not fillc:
        extra = f", dash: [{', '.join(num(x) for x in dash)}]" if dash else ""
        return f'line("{d}", 0x{strokec}, {num(w)}{extra})'
    return f'shape("{d}", fill: 0x{fillc}, stroke: 0x{strokec}, {num(w)})'

out = []
w = out.append
w("// 자동 생성 파일 — 직접 고치지 말고 tools/sport-stickers/design.py 를 고친 뒤")
w("// `python3 -I tools/sport-stickers/generate_swift.py DAYCUT.swiftpm/Services/Story/SportStickerArt.swift` 로 다시 만든다.")
w("import UIKit")
w("")
w("/// 종목 스티커: 글자 · 원형 배지 없이 오브젝트 모양 그대로 오려 낸 다이컷 스티커.")
w("/// 모든 좌표는 140×140 단위(위가 y = 0)의 SVG 경로 문자열이다.")
w("enum SportStickerShapes {")
w("    /// 다이컷 테두리 오프화이트 (#FAF9F6)")
w("    static var offWhite: UIColor { color(0xFAF9F6) }")
w("")
w("    static func elements(_ category: WorkoutCategory) -> [StickerArt.Element] {")
w("        switch category {")
for name, _ in DESIGNS:
    w(f"        case .{name}: return {name}")
w("        }")
w("    }")
for name, fn in DESIGNS:
    w("")
    w(f"    /// {NOTES[name]}")
    w(f"    private static var {name}: [StickerArt.Element] {{")
    w("        [")
    for e in fn():
        w(f"            {element(*e)},")
    w("        ]")
    w("    }")
w("""
    private static func color(_ hex: UInt32) -> UIColor {
        UIColor(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }

    private static func fill(_ d: String, _ hex: UInt32) -> StickerArt.Element {
        .shape(SVGPathData.path(d), fill: color(hex), stroke: nil, lineWidth: 0, dash: nil)
    }

    private static func line(_ d: String, _ hex: UInt32, _ width: CGFloat, dash: [CGFloat]? = nil) -> StickerArt.Element {
        .shape(SVGPathData.path(d), fill: nil, stroke: color(hex), lineWidth: width, dash: dash)
    }

    private static func shape(_ d: String, fill: UInt32, stroke: UInt32, _ width: CGFloat) -> StickerArt.Element {
        .shape(SVGPathData.path(d), fill: color(fill), stroke: color(stroke), lineWidth: width, dash: nil)
    }
}""")
open(sys.argv[1], "w").write("\n".join(out) + "\n")
print("wrote", sys.argv[1], sum(len(l) for l in out), "chars")
