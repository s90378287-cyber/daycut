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

    /// 스탬프 종류 · 색에 맞는 그림. 글자 스탬프면 nil.
    /// 색은 종목 선 · 날짜 스티커 바탕/글자 · 다이컷 테두리에 쓰인다 (그래픽 스티커 그림은 제 색 그대로).
    static func artwork(for preset: StampPreset, context: StampContext, ink: StampInk) -> StickerArtwork? {
        switch preset.content {
        case .graphic(let sticker):
            return .vector(StickerLibrary.graphic(sticker))
        case .doodle(let sticker):
            return .vector(StickerLibrary.doodle(sticker, ink: ink))
        case .sport(let doodle):
            return .vector(StickerLibrary.sport(doodle, ink: ink))
        case .dateKorean:
            return .vector(StickerLibrary.koreanDate(preset.text(for: context), ink: ink))
        case .dateEnglishShort:
            return .vector(StickerLibrary.calendarTile(month: StampFormat.englishShortDate(context.day), day: context.day.day, ink: ink))
        case .dateEnglishLong:
            return .vector(StickerLibrary.englishLongDate(preset.text(for: context), ink: ink))
        default:
            return nil
        }
    }

    static func artwork(for preset: StampPreset, context: StampContext, tone: StampSelection.Tone) -> StickerArtwork? {
        artwork(for: preset, context: context, ink: StampInk(tone))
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
        case .shock, .thumbsUp, .love, .sad, .laugh, .burning, .proud: return moodArt(sticker)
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
    /// 고른 색(기본 화이트) 한 가지로 선을 그리고 선 둘레에 아주 옅은 그림자를 준다 (밝은 색 → 어두운 그림자).
    /// 그림은 `SportStickerShapes` (tools/sport-stickers 에서 자동 생성).
    static func sport(_ doodle: SportDoodle, tone: StampSelection.Tone) -> StickerArt {
        sport(doodle, ink: StampInk(tone))
    }

    static func sport(_ doodle: SportDoodle, ink color: StampInk) -> StickerArt {
        StickerArt(
            size: CGSize(width: 100, height: 100),
            elements: SportStickerShapes.elements(doodle, color: color.uiColor),
            outline: 0,
            // 가는 펜선이라 조금 크게 시작한다 (선 두께 2/100 → 약 5.6px @1080)
            displayHeight: 280,
            shadow: .glow(color.isLight ? UIColor.black.withAlphaComponent(0.3) : UIColor.white.withAlphaComponent(0.28))
        )
    }

    // MARK: 두들 스티커 (기분 · 효과 · 데코)

    /// 손그림 두들: 선 · 작은 채움은 고른 색(기본 화이트), 효과 스티커의 포인트 채움은 제 색 그대로.
    /// 다이컷 테두리 없이 선 둘레에 옅은 그림자 (밝은 색 → 어두운 그림자). 그림은 `DoodleStickerShapes`.
    static func doodle(_ sticker: DoodleSticker, ink color: StampInk) -> StickerArt {
        StickerArt(
            size: CGSize(width: 100, height: 100),
            elements: DoodleStickerShapes.elements(sticker, color: color.uiColor),
            outline: 0,
            displayHeight: 240,
            shadow: .glow(color.isLight ? UIColor.black.withAlphaComponent(0.3) : UIColor.white.withAlphaComponent(0.28))
        )
    }

    // MARK: 한글 날짜 스티커

    /// "12월 17일" 둥근 알약: 바탕 = 고른 색, 글자 = 밝은 색이면 검정 · 어두운 색이면 흰색
    /// (화이트: 흰 바탕 검은 글자 · 블랙: 검은 바탕 흰 글자)
    static func koreanDate(_ text: String, ink color: StampInk) -> StickerArt {
        let fontSize: CGFloat = 34
        let width = ceil(NSAttributedString(string: text, attributes: [
            .font: font(size: fontSize, weight: .heavy, style: .rounded),
            .kern: 0.5,
        ]).size().width) + 52
        let height: CGFloat = 64
        let pill = color.uiColor
        let letters = color.isLight ? ink : UIColor.white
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
    /// 종이 = 고른 색, 큰 날짜 = 밝은 색이면 검정 · 어두운 색이면 흰색
    static func calendarTile(month text: String, day: Int, ink color: StampInk) -> StickerArt {
        let monthName = text.split(separator: " ").first.map(String.init) ?? text
        let paper = color.uiColor
        let number = color.isLight ? ink : UIColor.white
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
    static func englishLongDate(_ text: String, ink color: StampInk) -> StickerArt {
        let fontSize: CGFloat = 28
        let kern: CGFloat = 4
        let width = ceil(NSAttributedString(string: text, attributes: [
            .font: font(size: fontSize, weight: .medium, style: .mono),
            .kern: kern,
        ]).size().width) + 56
        let height: CGFloat = 60
        let line = color.uiColor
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

// MARK: - 기분 스티커

extension StickerLibrary {
    /// 미니 이모티콘 느낌의 기분 스티커: 노란 얼굴(또는 손) + 검은 선 + 흰 다이컷 테두리.
    /// 120×120 단위(위가 y = 0)의 절대 좌표 SVG 경로로 그린다 (사진 위에서도 또렷하게).
    fileprivate static func moodArt(_ sticker: GraphicSticker) -> StickerArt {
        switch sticker {
        case .shock:
            return mood([
                shape("M 110 62 C 110 89.62 87.62 112 60 112 C 32.38 112 10 89.62 10 62 C 10 34.38 32.38 12 60 12 C 87.62 12 110 34.38 110 62 Z", fill: yellow, stroke: ink, width: 5),
                shape("M 55 54 C 55 61.18 49.18 67 42 67 C 34.82 67 29 61.18 29 54 C 29 46.82 34.82 41 42 41 C 49.18 41 55 46.82 55 54 Z", fill: .white, stroke: ink, width: 4),
                shape("M 91 54 C 91 61.18 85.18 67 78 67 C 70.82 67 65 61.18 65 54 C 65 46.82 70.82 41 78 41 C 85.18 41 91 46.82 91 54 Z", fill: .white, stroke: ink, width: 4),
                shape("M 47.5 56 C 47.5 59.04 45.04 61.5 42 61.5 C 38.96 61.5 36.5 59.04 36.5 56 C 36.5 52.96 38.96 50.5 42 50.5 C 45.04 50.5 47.5 52.96 47.5 56 Z", fill: ink, stroke: nil, width: 0),
                shape("M 83.5 56 C 83.5 59.04 81.04 61.5 78 61.5 C 74.96 61.5 72.5 59.04 72.5 56 C 72.5 52.96 74.96 50.5 78 50.5 C 81.04 50.5 83.5 52.96 83.5 56 Z", fill: ink, stroke: nil, width: 0),
                shape("M 28 34 Q 40 24 52 32", fill: nil, stroke: ink, width: 4.5),
                shape("M 68 32 Q 80 24 92 34", fill: nil, stroke: ink, width: 4.5),
                shape("M 70 90 C 70 97.18 65.52 103 60 103 C 54.48 103 50 97.18 50 90 C 50 82.82 54.48 77 60 77 C 65.52 77 70 82.82 70 90 Z", fill: ink, stroke: nil, width: 0),
                shape("M 104 10 C 112 22 114 32 106 36 C 98 38 94 30 98 22 Z", fill: sky, stroke: ink, width: 3),
            ])
        case .thumbsUp:
            return mood([
                shape("M 15 62 L 25 62 C 27.76 62 30 64.24 30 67 L 30 103 C 30 105.76 27.76 108 25 108 L 15 108 C 12.24 108 10 105.76 10 103 L 10 67 C 10 64.24 12.24 62 15 62 Z", fill: sky, stroke: ink, width: 4.5),
                shape("M 40 60 L 46 22 C 48 8 68 8 67 24 L 65 58 Z", fill: yellow, stroke: ink, width: 5),
                shape("M 43 56 L 75 56 C 83.28 56 90 62.72 90 71 L 90 95 C 90 103.28 83.28 110 75 110 L 43 110 C 34.72 110 28 103.28 28 95 L 28 71 C 28 62.72 34.72 56 43 56 Z", fill: yellow, stroke: ink, width: 5),
                shape("M 58 72 L 88 72", fill: nil, stroke: ink, width: 4),
                shape("M 58 86 L 88 86", fill: nil, stroke: ink, width: 4),
                shape("M 58 100 L 84 100", fill: nil, stroke: ink, width: 4),
                shape("M 104 12 Q 106.4 21.6 116 24 Q 106.4 26.4 104 36 Q 101.6 26.4 92 24 Q 101.6 21.6 104 12 Z", fill: hotPink, stroke: ink, width: 2.5),
                shape("M 110 44 Q 111.2 48.8 116 50 Q 111.2 51.2 110 56 Q 108.8 51.2 104 50 Q 108.8 48.8 110 44 Z", fill: lime, stroke: ink, width: 2),
            ])
        case .love:
            return mood([
                shape("M 110 62 C 110 89.62 87.62 112 60 112 C 32.38 112 10 89.62 10 62 C 10 34.38 32.38 12 60 12 C 87.62 12 110 34.38 110 62 Z", fill: yellow, stroke: ink, width: 5),
                shape("M 41 64 C 30.36 58.24 27 53.44 27 48.64 C 27 43.84 30.36 40.48 34.56 40.48 C 38.2 40.48 40.44 42.4 41 44.8 C 41.56 42.4 43.8 40.48 47.44 40.48 C 51.64 40.48 55 43.84 55 48.64 C 55 53.44 51.64 58.24 41 64 Z", fill: hotPink, stroke: ink, width: 3),
                shape("M 79 64 C 68.36 58.24 65 53.44 65 48.64 C 65 43.84 68.36 40.48 72.56 40.48 C 76.2 40.48 78.44 42.4 79 44.8 C 79.56 42.4 81.8 40.48 85.44 40.48 C 89.64 40.48 93 43.84 93 48.64 C 93 53.44 89.64 58.24 79 64 Z", fill: hotPink, stroke: ink, width: 3),
                shape("M 38 78 Q 60 108 82 78 Z", fill: ink, stroke: nil, width: 0),
                shape("M 105 22 C 96.64 17.2 94 13.2 94 9.2 C 94 5.2 96.64 2.4 99.94 2.4 C 102.8 2.4 104.56 4 105 6 C 105.44 4 107.2 2.4 110.06 2.4 C 113.36 2.4 116 5.2 116 9.2 C 116 13.2 113.36 17.2 105 22 Z", fill: hotPink, stroke: ink, width: 3),
                shape("M 12 24 C 5.92 20.64 4 17.84 4 15.04 C 4 12.24 5.92 10.28 8.32 10.28 C 10.4 10.28 11.68 11.4 12 12.8 C 12.32 11.4 13.6 10.28 15.68 10.28 C 18.08 10.28 20 12.24 20 15.04 C 20 17.84 18.08 20.64 12 24 Z", fill: pink, stroke: ink, width: 2.5),
            ])
        case .sad:
            return mood([
                shape("M 110 62 C 110 89.62 87.62 112 60 112 C 32.38 112 10 89.62 10 62 C 10 34.38 32.38 12 60 12 C 87.62 12 110 34.38 110 62 Z", fill: yellow, stroke: ink, width: 5),
                shape("M 30 46 L 50 38", fill: nil, stroke: ink, width: 4.5),
                shape("M 70 38 L 90 46", fill: nil, stroke: ink, width: 4.5),
                shape("M 47 60 C 47 63.87 44.76 67 42 67 C 39.24 67 37 63.87 37 60 C 37 56.13 39.24 53 42 53 C 44.76 53 47 56.13 47 60 Z", fill: ink, stroke: nil, width: 0),
                shape("M 83 60 C 83 63.87 80.76 67 78 67 C 75.24 67 73 63.87 73 60 C 73 56.13 75.24 53 78 53 C 80.76 53 83 56.13 83 60 Z", fill: ink, stroke: nil, width: 0),
                shape("M 44 96 Q 60 80 76 96", fill: nil, stroke: ink, width: 5),
                shape("M 88 64 C 96 76 98 86 90 90 C 82 92 78 84 82 76 Z", fill: sky, stroke: ink, width: 3),
            ])
        case .laugh:
            return mood([
                shape("M 110 62 C 110 89.62 87.62 112 60 112 C 32.38 112 10 89.62 10 62 C 10 34.38 32.38 12 60 12 C 87.62 12 110 34.38 110 62 Z", fill: yellow, stroke: ink, width: 5),
                shape("M 32 56 Q 42 40 52 56", fill: nil, stroke: ink, width: 5),
                shape("M 68 56 Q 78 40 88 56", fill: nil, stroke: ink, width: 5),
                shape("M 34 70 L 86 70 Q 84 104 60 104 Q 36 104 34 70 Z", fill: ink, stroke: ink, width: 3),
                shape("M 46 95 Q 60 84 74 95 Q 67 102 60 102 Q 53 102 46 95 Z", fill: coral, stroke: nil, width: 0),
                shape("M 33 72 C 33 74.21 29.87 76 26 76 C 22.13 76 19 74.21 19 72 C 19 69.79 22.13 68 26 68 C 29.87 68 33 69.79 33 72 Z", fill: pink, stroke: nil, width: 0),
                shape("M 101 72 C 101 74.21 97.87 76 94 76 C 90.13 76 87 74.21 87 72 C 87 69.79 90.13 68 94 68 C 97.87 68 101 69.79 101 72 Z", fill: pink, stroke: nil, width: 0),
            ])
        case .burning:
            return mood([
                shape("M 20 74 C 10 50 24 34 30 18 C 36 30 40 32 44 28 C 46 16 54 8 62 2 C 66 16 74 22 78 30 C 84 26 90 20 92 12 C 102 30 112 48 100 74 Z", fill: flameRed, stroke: ink, width: 4.5),
                shape("M 34 66 C 30 52 38 44 42 38 C 46 46 52 42 56 32 C 60 42 68 44 72 40 C 76 46 86 54 84 66 Z", fill: orange, stroke: nil, width: 0),
                shape("M 102 76 C 102 99.2 83.2 118 60 118 C 36.8 118 18 99.2 18 76 C 18 52.8 36.8 34 60 34 C 83.2 34 102 52.8 102 76 Z", fill: yellow, stroke: ink, width: 5),
                shape("M 34 62 L 52 69", fill: nil, stroke: ink, width: 5),
                shape("M 86 62 L 68 69", fill: nil, stroke: ink, width: 5),
                shape("M 49 78 C 49 81.31 46.76 84 44 84 C 41.24 84 39 81.31 39 78 C 39 74.69 41.24 72 44 72 C 46.76 72 49 74.69 49 78 Z", fill: ink, stroke: nil, width: 0),
                shape("M 81 78 C 81 81.31 78.76 84 76 84 C 73.24 84 71 81.31 71 78 C 71 74.69 73.24 72 76 72 C 78.76 72 81 74.69 81 78 Z", fill: ink, stroke: nil, width: 0),
                shape("M 44 96 Q 60 108 76 96", fill: nil, stroke: ink, width: 5),
            ])
        case .proud:
            return mood([
                shape("M 110 62 C 110 89.62 87.62 112 60 112 C 32.38 112 10 89.62 10 62 C 10 34.38 32.38 12 60 12 C 87.62 12 110 34.38 110 62 Z", fill: yellow, stroke: ink, width: 5),
                shape("M 32 58 Q 42 66 52 58", fill: nil, stroke: ink, width: 5),
                shape("M 68 58 Q 78 66 88 58", fill: nil, stroke: ink, width: 5),
                shape("M 42 84 Q 60 98 78 84", fill: nil, stroke: ink, width: 5),
                shape("M 35 72 C 35 74.21 31.87 76 28 76 C 24.13 76 21 74.21 21 72 C 21 69.79 24.13 68 28 68 C 31.87 68 35 69.79 35 72 Z", fill: pink, stroke: nil, width: 0),
                shape("M 99 72 C 99 74.21 95.87 76 92 76 C 88.13 76 85 74.21 85 72 C 85 69.79 88.13 68 92 68 C 95.87 68 99 69.79 99 72 Z", fill: pink, stroke: nil, width: 0),
                shape("M 106 6 Q 108.4 15.6 118 18 Q 108.4 20.4 106 30 Q 103.6 20.4 94 18 Q 103.6 15.6 106 6 Z", fill: yellow, stroke: ink, width: 2.5),
                shape("M 12 18 Q 13.6 24.4 20 26 Q 13.6 27.6 12 34 Q 10.4 27.6 4 26 Q 10.4 24.4 12 18 Z", fill: lime, stroke: ink, width: 2),
                shape("M 112 91 Q 113.4 96.6 119 98 Q 113.4 99.4 112 105 Q 110.6 99.4 105 98 Q 110.6 96.6 112 91 Z", fill: .white, stroke: ink, width: 2),
            ])
        default:
            return mood([])
        }
    }

    private static func mood(_ elements: [StickerArt.Element]) -> StickerArt {
        StickerArt(size: CGSize(width: 120, height: 120), elements: elements, outline: 5, displayHeight: 200)
    }

    private static func shape(_ d: String, fill: UIColor?, stroke: UIColor?, width: CGFloat) -> StickerArt.Element {
        .shape(SVGPathData.path(d), fill: fill, stroke: stroke, lineWidth: stroke == nil ? 0 : width, dash: nil)
    }
}
