import UIKit

/// 스티커 한 장의 벡터 그림.
///
/// 단위 좌표(위가 y = 0)로 정의하고 그릴 때 키운다 → 1080×1920 영상 · 카드에서도 계단 없이 선명하다.
/// 그릴 때 모든 도형 바깥에 `outline` 두께의 테두리(다이컷 스티커 느낌)와 그림자를 먼저 깔고 그 위에 그림을 그린다.
struct StickerArt {
    enum FontStyle {
        case regular
        case condensed
        case rounded
        case mono
    }

    enum Element {
        /// 도형. fill · stroke 중 있는 것만 그린다 (dash 가 있으면 점선)
        case shape(CGPath, fill: UIColor?, stroke: UIColor?, lineWidth: CGFloat, dash: [CGFloat]?)
        /// 글자 (center 에 가운데 맞춤, size 는 단위 좌표 크기)
        case text(String, size: CGFloat, weight: UIFont.Weight, style: FontStyle, color: UIColor, center: CGPoint, kern: CGFloat)
    }

    /// 그림 영역 (단위)
    var size: CGSize
    var elements: [Element]
    /// 다이컷 테두리 두께 (단위). 0 이면 테두리 없음
    var outline: CGFloat = 5
    /// 1080 폭 캔버스에서 그릴 높이 (px, 테두리 포함)
    var displayHeight: CGFloat
    /// 그림자 (기본: 아래로 떨어지는 그림자 · 선화: 선 둘레의 옅은 번짐)
    var shadow: Shadow = .drop

    enum Shadow {
        /// 스티커 아래로 떨어지는 그림자
        case drop
        /// 선 둘레에 옅게 번지는 그림자 (화이트 선 → 검은 번짐, 블랙 선 → 흰 번짐)
        case glow(UIColor)
    }

    /// 테두리까지 포함한 단위 크기
    var paddedSize: CGSize { CGSize(width: size.width + outline * 2, height: size.height + outline * 2) }
}

/// 스티커 그림: 벡터 또는 (추후) 앱 번들의 투명 PNG 이미지
enum StickerArtwork {
    case vector(StickerArt)
    /// 투명 배경 PNG 에셋 스티커 (이미지 이름 · 1080 폭 캔버스에서 그릴 높이 px)
    case image(name: String, displayHeight: CGFloat)

    /// 1080 폭 기준 크기에 scale(캔버스 폭 / 1080) 을 곱한 그릴 크기. 이미지가 없으면 nil
    func displaySize(scale: CGFloat) -> CGSize? {
        switch self {
        case .vector(let art):
            let height = art.displayHeight * scale
            return CGSize(width: height * art.paddedSize.width / art.paddedSize.height, height: height)
        case .image(let name, let displayHeight):
            guard let image = UIImage(named: name), image.size.height > 0 else { return nil }
            let height = displayHeight * scale
            return CGSize(width: height * image.size.width / image.size.height, height: height)
        }
    }

    /// 스탬프 종류 · 색(테두리) 에 맞는 그림. 글자 스탬프면 nil
    static func artwork(for preset: StampPreset, context: StampContext, tone: StampSelection.Tone) -> StickerArtwork? {
        switch preset.content {
        case .graphic(let sticker):
            return .vector(StickerLibrary.graphic(sticker))
        case .sport(let doodle):
            return .vector(StickerLibrary.sport(doodle, tone: tone))
        case .dateKorean:
            return .vector(StickerLibrary.koreanDate(preset.text(for: context), tone: tone))
        case .dateEnglishShort:
            return .vector(StickerLibrary.calendarTile(month: StampFormat.englishShortDate(context.day), day: context.day.day, tone: tone))
        case .dateEnglishLong:
            return .vector(StickerLibrary.englishLongDate(preset.text(for: context), tone: tone))
        default:
            return nil
        }
    }
}

// MARK: - 그림 모음

/// 그래픽 · 종목 · 날짜 스티커 그림 (모두 코드로 그린 벡터, 외부 이미지 없음)
enum StickerLibrary {
    // 색
    private static let ink = UIColor(white: 0.07, alpha: 1)
    private static let lime = UIColor(red: 0.74, green: 1.0, blue: 0.22, alpha: 1)
    private static let neonGreen = UIColor(red: 0.35, green: 1.0, blue: 0.58, alpha: 1)
    private static let hotPink = UIColor(red: 1.0, green: 0.24, blue: 0.48, alpha: 1)
    private static let deepPink = UIColor(red: 0.76, green: 0.08, blue: 0.3, alpha: 1)
    private static let pink = UIColor(red: 1.0, green: 0.45, blue: 0.7, alpha: 1)
    private static let red = UIColor(red: 1.0, green: 0.24, blue: 0.3, alpha: 1)
    private static let coral = UIColor(red: 1.0, green: 0.3, blue: 0.4, alpha: 1)
    private static let orange = UIColor(red: 1.0, green: 0.55, blue: 0.15, alpha: 1)
    private static let flameRed = UIColor(red: 1.0, green: 0.33, blue: 0.12, alpha: 1)
    private static let yellow = UIColor(red: 1.0, green: 0.88, blue: 0.28, alpha: 1)
    private static let sky = UIColor(red: 0.22, green: 0.62, blue: 1.0, alpha: 1)
    private static let cyan = UIColor(red: 0.35, green: 0.9, blue: 1.0, alpha: 1)

    static func graphic(_ sticker: GraphicSticker) -> StickerArt {
        switch sticker {
        case .battery: return battery
        case .pixelHeart: return pixelHeart
        case .pixelFire: return pixelFire
        case .sparkle: return sparkles
        case .sparkleHeart: return sparkleHeart
        case .complete: return complete
        case .soundOn: return soundOn
        case .sweatBolt: return sweatBolt
        case .heartRate: return heartRate
        }
    }

    // MARK: 그래픽 스티커

    /// 방전 배터리 1% — 라임 픽셀 테두리
    private static var battery: StickerArt {
        let border = CGMutablePath()
        for r in [
            CGRect(x: 18, y: 14, width: 126, height: 8), CGRect(x: 18, y: 74, width: 126, height: 8),
            CGRect(x: 10, y: 22, width: 8, height: 52), CGRect(x: 144, y: 22, width: 8, height: 52),
            CGRect(x: 152, y: 36, width: 10, height: 24),
        ] { border.addRect(r) }
        return StickerArt(
            size: CGSize(width: 172, height: 96),
            elements: [
                fill(rect(18, 22, 126, 52), ink),
                .shape(border, fill: lime, stroke: nil, lineWidth: 0, dash: nil),
                fill(rect(24, 28, 12, 40), red),
                text("1%", size: 38, weight: .heavy, style: .mono, color: lime, center: CGPoint(x: 92, y: 48), kern: 1),
            ],
            displayHeight: 210
        )
    }

    private static var pixelHeart: StickerArt {
        pixelArt([
            ".XXX...XXX.",
            "XXHXX.XXXXX",
            "XHXXXXXXXXX",
            "XXXXXXXXXXX",
            "XXXXXXXXXXD",
            ".XXXXXXXXD.",
            "..XXXXXXD..",
            "...XXXXD...",
            "....XXD....",
            ".....D.....",
        ], cell: 10, colors: ["X": hotPink, "H": .white, "D": deepPink], displayHeight: 230)
    }

    private static var pixelFire: StickerArt {
        pixelArt([
            "....R.....",
            "...RR.....",
            "...RRR..R.",
            "..RRRR.RR.",
            ".RRORRRRR.",
            ".RROORRRR.",
            "RRROOORRRR",
            "RROOYOORRR",
            "RROYYYOORR",
            "RROYYYYORR",
            ".RROYYORR.",
            "..RRRRRR..",
        ], cell: 9, colors: ["R": flameRed, "O": orange, "Y": yellow], displayHeight: 240)
    }

    private static var sparkles: StickerArt {
        StickerArt(
            size: CGSize(width: 120, height: 120),
            elements: [
                fill(sparkle(60, 62, 50), yellow),
                fill(sparkle(60, 62, 18), .white),
                fill(sparkle(102, 20, 15), pink),
                fill(sparkle(20, 100, 12), cyan),
                fill(circle(100, 94, 4), .white),
                fill(circle(22, 26, 4), lime),
            ],
            displayHeight: 240
        )
    }

    private static var sparkleHeart: StickerArt {
        StickerArt(
            size: CGSize(width: 122, height: 112),
            elements: [
                .shape(heart(CGRect(x: 10, y: 18, width: 100, height: 88)), fill: pink, stroke: yellow, lineWidth: 5, dash: [0.1, 9]),
                fill(ellipse(28, 36, 18, 10), UIColor.white.withAlphaComponent(0.55)),
                fill(sparkle(106, 18, 14), yellow),
                fill(sparkle(16, 20, 8), .white),
            ],
            displayHeight: 230
        )
    }

    private static var complete: StickerArt {
        var elements: [StickerArt.Element] = [
            .shape(rect(6, 6, 178, 74, r: 16), fill: ink, stroke: lime, lineWidth: 4, dash: nil),
            text("100%", size: 28, weight: .black, style: .condensed, color: .white, center: CGPoint(x: 50, y: 30), kern: 1),
            text("COMPLETE", size: 12, weight: .heavy, style: .regular, color: lime, center: CGPoint(x: 136, y: 31), kern: 1.2),
        ]
        for index in 0..<10 {
            elements.append(fill(rect(18 + CGFloat(index) * 15.4, 50, 12.6, 18, r: 2), lime))
        }
        return StickerArt(size: CGSize(width: 190, height: 86), elements: elements, displayHeight: 190)
    }

    private static var soundOn: StickerArt {
        let waves = CGMutablePath()
        waves.move(to: CGPoint(x: 58, y: 30))
        waves.addQuadCurve(to: CGPoint(x: 58, y: 46), control: CGPoint(x: 64, y: 38))
        waves.move(to: CGPoint(x: 64, y: 23))
        waves.addQuadCurve(to: CGPoint(x: 64, y: 53), control: CGPoint(x: 76, y: 38))
        return StickerArt(
            size: CGSize(width: 210, height: 76),
            elements: [
                fill(rect(6, 6, 198, 64, r: 32), coral),
                fill(rect(26, 30, 10, 16, r: 2), .white),
                fill(polygon([(36, 30), (50, 20), (50, 56), (36, 46)]), .white),
                .shape(waves, fill: nil, stroke: .white, lineWidth: 4, dash: nil),
                text("SOUND ON", size: 25, weight: .black, style: .condensed, color: .white, center: CGPoint(x: 138, y: 38), kern: 1.2),
            ],
            displayHeight: 160
        )
    }

    private static var sweatBolt: StickerArt {
        let drop = CGMutablePath()
        drop.move(to: CGPoint(x: 42, y: 24))
        drop.addCurve(to: CGPoint(x: 59, y: 68), control1: CGPoint(x: 46, y: 36), control2: CGPoint(x: 59, y: 52))
        drop.addCurve(to: CGPoint(x: 42, y: 85), control1: CGPoint(x: 59, y: 78), control2: CGPoint(x: 51, y: 85))
        drop.addCurve(to: CGPoint(x: 25, y: 68), control1: CGPoint(x: 33, y: 85), control2: CGPoint(x: 25, y: 78))
        drop.addCurve(to: CGPoint(x: 42, y: 24), control1: CGPoint(x: 25, y: 52), control2: CGPoint(x: 38, y: 36))
        drop.closeSubpath()
        return StickerArt(
            size: CGSize(width: 120, height: 120),
            elements: [
                fill(circle(60, 60, 54), sky),
                fill(drop, .white),
                fill(ellipse(36, 66, 4, 8), sky.withAlphaComponent(0.45)),
                .shape(
                    polygon([(86, 16), (64, 62), (80, 62), (68, 104), (102, 48), (86, 48), (98, 16)]),
                    fill: yellow, stroke: ink, lineWidth: 3, dash: nil
                ),
            ],
            displayHeight: 220
        )
    }

    private static var heartRate: StickerArt {
        StickerArt(
            size: CGSize(width: 224, height: 92),
            elements: [
                .shape(rect(6, 6, 212, 80, r: 18), fill: ink, stroke: hotPink, lineWidth: 3, dash: nil),
                .shape(
                    polyline([(18, 52), (44, 52), (54, 30), (64, 72), (76, 18), (88, 64), (96, 46), (102, 52), (122, 52)]),
                    fill: nil, stroke: neonGreen, lineWidth: 5, dash: nil
                ),
                text("BPM", size: 32, weight: .black, style: .condensed, color: .white, center: CGPoint(x: 168, y: 40), kern: 1.5),
                text("HEART RATE UP", size: 10, weight: .heavy, style: .regular, color: hotPink, center: CGPoint(x: 168, y: 66), kern: 1),
            ],
            displayHeight: 170
        )
    }

    // MARK: 종목 스티커

    /// 손으로 그린 듯한 한 가지 색 선화 (글자 · 배경판 · 다이컷 테두리 없음).
    /// 화이트 선(기본) · 블랙 선 중 고른 색으로 그리고 선 둘레에 아주 옅은 그림자를 준다.
    /// 그림은 `SportStickerShapes` (tools/sport-stickers 에서 자동 생성).
    static func sport(_ doodle: SportDoodle, tone: StampSelection.Tone) -> StickerArt {
        StickerArt(
            size: CGSize(width: 140, height: 140),
            elements: SportStickerShapes.elements(doodle, color: StampRenderer.textColor(tone)),
            outline: 0,
            displayHeight: 240,
            shadow: .glow(tone == .white ? UIColor.black.withAlphaComponent(0.3) : UIColor.white.withAlphaComponent(0.28))
        )
    }

    // MARK: 한글 날짜 스티커

    /// "12월 17일" 둥근 알약 (화이트: 흰 바탕 검은 글자 · 블랙: 검은 바탕 흰 글자)
    static func koreanDate(_ text: String, tone: StampSelection.Tone) -> StickerArt {
        let fontSize: CGFloat = 34
        let width = ceil(NSAttributedString(string: text, attributes: [
            .font: font(size: fontSize, weight: .heavy, style: .rounded),
            .kern: 0.5,
        ]).size().width) + 52
        let height: CGFloat = 64
        let pill = tone == .white ? UIColor.white : ink
        let letters = tone == .white ? ink : UIColor.white
        return StickerArt(
            size: CGSize(width: width + 14, height: height + 10),
            elements: [
                fill(rect(0, 10, width, height, r: height / 2), pill),
                self.text(text, size: fontSize, weight: .heavy, style: .rounded, color: letters, center: CGPoint(x: width / 2, y: 10 + height / 2), kern: 0.5),
                fill(sparkle(width + 2, 12, 12), yellow),
            ],
            outline: 0,
            displayHeight: 132
        )
    }

    // MARK: 영문 날짜 스티커

    /// "DEC 17" 달력 한 장 (위 코랄 띠에 월, 아래 큰 날짜)
    static func calendarTile(month text: String, day: Int, tone: StampSelection.Tone) -> StickerArt {
        let monthName = text.split(separator: " ").first.map(String.init) ?? text
        let paper = tone == .white ? UIColor.white : ink
        let number = tone == .white ? ink : UIColor.white
        return StickerArt(
            size: CGSize(width: 120, height: 132),
            elements: [
                fill(rect(0, 6, 120, 126, r: 20), paper),
                fill(rect(0, 6, 120, 40, r: 20), coral),
                fill(rect(0, 30, 120, 16), coral),
                fill(circle(30, 8, 5), ink),
                fill(circle(90, 8, 5), ink),
                self.text(monthName, size: 25, weight: .black, style: .condensed, color: .white, center: CGPoint(x: 60, y: 27), kern: 3),
                self.text("\(day)", size: 62, weight: .black, style: .condensed, color: number, center: CGPoint(x: 60, y: 90), kern: 0),
            ],
            outline: 4,
            displayHeight: 210
        )
    }

    /// "THU, DEC 17" 얇은 테두리 알약 + 모노 글자 (바탕은 비워 두어 사진이 비친다)
    static func englishLongDate(_ text: String, tone: StampSelection.Tone) -> StickerArt {
        let fontSize: CGFloat = 28
        let kern: CGFloat = 4
        let width = ceil(NSAttributedString(string: text, attributes: [
            .font: font(size: fontSize, weight: .medium, style: .mono),
            .kern: kern,
        ]).size().width) + 56
        let height: CGFloat = 60
        let line = tone == .white ? UIColor.white : ink
        return StickerArt(
            size: CGSize(width: width + 4, height: height + 4),
            elements: [
                .shape(rect(2, 2, width, height, r: height / 2), fill: line.withAlphaComponent(0.12), stroke: line, lineWidth: 2.5, dash: nil),
                self.text(text, size: fontSize, weight: .medium, style: .mono, color: line, center: CGPoint(x: 2 + width / 2 + kern / 2, y: 2 + height / 2), kern: kern),
            ],
            outline: 0,
            displayHeight: 112
        )
    }

    // MARK: - 도형 도우미

    static func font(size: CGFloat, weight: UIFont.Weight, style: StickerArt.FontStyle) -> UIFont {
        switch style {
        case .regular:
            return .systemFont(ofSize: size, weight: weight)
        case .condensed:
            return .systemFont(ofSize: size, weight: weight, width: .condensed)
        case .rounded:
            let base = UIFont.systemFont(ofSize: size, weight: weight)
            return base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? base
        case .mono:
            return .monospacedSystemFont(ofSize: size, weight: weight)
        }
    }

    private static func fill(_ path: CGPath, _ color: UIColor) -> StickerArt.Element {
        .shape(path, fill: color, stroke: nil, lineWidth: 0, dash: nil)
    }

    private static func text(
        _ string: String, size: CGFloat, weight: UIFont.Weight, style: StickerArt.FontStyle,
        color: UIColor, center: CGPoint, kern: CGFloat
    ) -> StickerArt.Element {
        .text(string, size: size, weight: weight, style: style, color: color, center: center, kern: kern)
    }

    private static func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, r: CGFloat = 0) -> CGPath {
        let box = CGRect(x: x, y: y, width: w, height: h)
        guard r > 0 else { return CGPath(rect: box, transform: nil) }
        let radius = min(r, w / 2, h / 2)
        return CGPath(roundedRect: box, cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    private static func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2), transform: nil)
    }

    private static func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2), transform: nil)
    }

    private static func polygon(_ points: [(CGFloat, CGFloat)]) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: points.map { CGPoint(x: $0.0, y: $0.1) })
        path.closeSubpath()
        return path
    }

    private static func polyline(_ points: [(CGFloat, CGFloat)]) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: points.map { CGPoint(x: $0.0, y: $0.1) })
        return path
    }

    /// 네 갈래 반짝이 별
    private static func sparkle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> CGPath {
        let k = r * 0.18
        let path = CGMutablePath()
        path.move(to: CGPoint(x: cx, y: cy - r))
        path.addQuadCurve(to: CGPoint(x: cx + r, y: cy), control: CGPoint(x: cx + k, y: cy - k))
        path.addQuadCurve(to: CGPoint(x: cx, y: cy + r), control: CGPoint(x: cx + k, y: cy + k))
        path.addQuadCurve(to: CGPoint(x: cx - r, y: cy), control: CGPoint(x: cx - k, y: cy + k))
        path.addQuadCurve(to: CGPoint(x: cx, y: cy - r), control: CGPoint(x: cx - k, y: cy - k))
        path.closeSubpath()
        return path
    }

    /// 하트 (box 안에 꽉)
    private static func heart(_ box: CGRect) -> CGPath {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: box.minX + box.width * x, y: box.minY + box.height * y)
        }
        let path = CGMutablePath()
        path.move(to: p(0.5, 1.0))
        path.addCurve(to: p(0.0, 0.36), control1: p(0.12, 0.76), control2: p(0.0, 0.56))
        path.addCurve(to: p(0.27, 0.02), control1: p(0.0, 0.16), control2: p(0.12, 0.02))
        path.addCurve(to: p(0.5, 0.2), control1: p(0.4, 0.02), control2: p(0.48, 0.1))
        path.addCurve(to: p(0.73, 0.02), control1: p(0.52, 0.1), control2: p(0.6, 0.02))
        path.addCurve(to: p(1.0, 0.36), control1: p(0.88, 0.02), control2: p(1.0, 0.16))
        path.addCurve(to: p(0.5, 1.0), control1: p(1.0, 0.56), control2: p(0.88, 0.76))
        path.closeSubpath()
        return path
    }

    /// 픽셀 그림: 글자 한 칸 = 색 한 칸 ("." 은 빈칸)
    private static func pixelArt(_ rows: [String], cell: CGFloat, colors: [Character: UIColor], displayHeight: CGFloat) -> StickerArt {
        var paths: [Character: CGMutablePath] = [:]
        for (rowIndex, row) in rows.enumerated() {
            for (columnIndex, character) in row.enumerated() where colors[character] != nil {
                let path = paths[character] ?? CGMutablePath()
                path.addRect(CGRect(x: CGFloat(columnIndex) * cell, y: CGFloat(rowIndex) * cell, width: cell, height: cell))
                paths[character] = path
            }
        }
        let columns = rows.map(\.count).max() ?? 0
        let elements: [StickerArt.Element] = colors.keys.sorted().compactMap { key in
            guard let path = paths[key], let color = colors[key] else { return nil }
            return .shape(path, fill: color, stroke: nil, lineWidth: 0, dash: nil)
        }
        return StickerArt(
            size: CGSize(width: CGFloat(columns) * cell, height: CGFloat(rows.count) * cell),
            elements: elements,
            outline: 6,
            displayHeight: displayHeight
        )
    }
}
