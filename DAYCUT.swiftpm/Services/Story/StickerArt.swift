import UIKit

/// 그림 스티커의 원본. `StampRenderer` 가 이 두 종류를 같은 방법(다이컷 테두리 + 그림자)으로 얹는다.
///
/// - `vector`: 코드로 그리는 벡터 그림. 1080×1920 카드 · 영상 크기에서 그려도 계단 없이 선명하다.
/// - `image`: 앱 번들의 투명 배경 PNG (추후 이미지 스티커용). 번들에 없으면 그리지 않는다.
enum StickerSource {
    /// aspect = 가로 / 세로. 그림은 세로 100 단위 격자(`StickerPen`)로 그린다.
    case vector(aspect: CGFloat, draw: (StickerPen) -> Void)
    case image(name: String)

    /// 가로 / 세로 비율 (이미지가 없으면 nil)
    var aspect: CGFloat? {
        switch self {
        case .vector(let aspect, _):
            return aspect
        case .image(let name):
            guard let image = UIImage(named: name), image.size.height > 0 else { return nil }
            return image.size.width / image.size.height
        }
    }
}

/// 벡터 스티커를 그리는 펜. 그림 칸의 세로를 100 단위로 보고 좌표를 정한다 (가로 = 100 × 비율).
struct StickerPen {
    let cg: CGContext
    /// 그림 칸 (캔버스 픽셀)
    let rect: CGRect

    /// 1 단위의 픽셀 크기
    var unit: CGFloat { rect.height / 100 }
    /// 가로 단위 수
    var width: CGFloat { rect.width / unit }

    func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        CGPoint(x: rect.minX + x * unit, y: rect.minY + y * unit)
    }

    func u(_ value: CGFloat) -> CGFloat { value * unit }

    func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
        CGRect(origin: p(x, y), size: CGSize(width: u(w), height: u(h)))
    }

    // MARK: 모양

    func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> UIBezierPath {
        UIBezierPath(ovalIn: box(cx - r, cy - r, r * 2, r * 2))
    }

    func oval(_ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat, _ h: CGFloat) -> UIBezierPath {
        UIBezierPath(ovalIn: box(cx - w / 2, cy - h / 2, w, h))
    }

    func round(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> UIBezierPath {
        UIBezierPath(roundedRect: box(x, y, w, h), cornerRadius: u(r))
    }

    func poly(_ points: [(CGFloat, CGFloat)], closed: Bool = true) -> UIBezierPath {
        let path = UIBezierPath()
        guard let first = points.first else { return path }
        path.move(to: p(first.0, first.1))
        for point in points.dropFirst() {
            path.addLine(to: p(point.0, point.1))
        }
        if closed { path.close() }
        return path
    }

    /// 반짝이(네 갈래 별). 변이 오목하게 들어간다.
    func sparkle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, pinch: CGFloat = 0.16) -> UIBezierPath {
        let path = UIBezierPath()
        let c = r * pinch
        path.move(to: p(cx, cy - r))
        path.addQuadCurve(to: p(cx + r, cy), controlPoint: p(cx + c, cy - c))
        path.addQuadCurve(to: p(cx, cy + r), controlPoint: p(cx + c, cy + c))
        path.addQuadCurve(to: p(cx - r, cy), controlPoint: p(cx - c, cy + c))
        path.addQuadCurve(to: p(cx, cy - r), controlPoint: p(cx - c, cy - c))
        path.close()
        return path
    }

    /// 뾰족한 별 · 임팩트 모양 (points 개 꼭짓점)
    func burst(_ cx: CGFloat, _ cy: CGFloat, outer: CGFloat, inner: CGFloat, points: Int, rotation: CGFloat = 0) -> UIBezierPath {
        var list: [(CGFloat, CGFloat)] = []
        for i in 0..<(points * 2) {
            let angle = rotation - .pi / 2 + CGFloat(i) * .pi / CGFloat(points)
            let radius = i.isMultiple(of: 2) ? outer : inner
            list.append((cx + cos(angle) * radius, cy + sin(angle) * radius))
        }
        return poly(list)
    }

    /// 하트 (x, y, w, h 칸 안)
    func heart(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> UIBezierPath {
        func q(_ fx: CGFloat, _ fy: CGFloat) -> CGPoint { p(x + w * fx, y + h * fy) }
        let path = UIBezierPath()
        path.move(to: q(0.5, 0.97))
        path.addCurve(to: q(0.03, 0.36), controlPoint1: q(0.22, 0.78), controlPoint2: q(0.03, 0.6))
        path.addCurve(to: q(0.5, 0.2), controlPoint1: q(0.03, 0.04), controlPoint2: q(0.4, -0.02))
        path.addCurve(to: q(0.97, 0.36), controlPoint1: q(0.6, -0.02), controlPoint2: q(0.97, 0.04))
        path.addCurve(to: q(0.5, 0.97), controlPoint1: q(0.97, 0.6), controlPoint2: q(0.78, 0.78))
        path.close()
        return path
    }

    /// 물방울 (cx, 꼭대기 top, 아래 원 반지름 r)
    func drop(_ cx: CGFloat, top: CGFloat, r: CGFloat) -> UIBezierPath {
        let cy = top + r * 2.1
        let path = UIBezierPath()
        path.move(to: p(cx, top))
        path.addCurve(to: p(cx + r, cy), controlPoint1: p(cx + r * 0.35, top + r * 0.9), controlPoint2: p(cx + r, cy - r * 0.7))
        path.addArc(withCenter: p(cx, cy), radius: u(r), startAngle: 0, endAngle: .pi, clockwise: true)
        path.addCurve(to: p(cx, top), controlPoint1: p(cx - r, cy - r * 0.7), controlPoint2: p(cx - r * 0.35, top + r * 0.9))
        path.close()
        return path
    }

    /// 사인 물결 선
    func wave(x0: CGFloat, x1: CGFloat, y: CGFloat, amplitude: CGFloat, length: CGFloat, phase: CGFloat = 0) -> UIBezierPath {
        let path = UIBezierPath()
        let steps = max(Int((x1 - x0) * 2), 2)
        for i in 0...steps {
            let x = x0 + (x1 - x0) * CGFloat(i) / CGFloat(steps)
            let yy = y + sin((x - x0) / length * 2 * .pi + phase) * amplitude
            if i == 0 { path.move(to: p(x, yy)) } else { path.addLine(to: p(x, yy)) }
        }
        return path
    }

    // MARK: 칠하기

    func fill(_ path: UIBezierPath, _ color: UIColor) {
        color.setFill()
        path.fill()
    }

    func stroke(_ path: UIBezierPath, _ color: UIColor, _ width: CGFloat, cap: CGLineCap = .round, join: CGLineJoin = .round, dash: [CGFloat]? = nil) {
        color.setStroke()
        path.lineWidth = u(width)
        path.lineCapStyle = cap
        path.lineJoinStyle = join
        if let dash {
            path.setLineDash(dash.map { u($0) }, count: dash.count, phase: 0)
        }
        path.stroke()
    }

    /// 위 → 아래 그라데이션으로 칠한다
    func gradient(_ path: UIBezierPath, _ top: UIColor, _ bottom: UIColor) {
        cg.saveGState()
        path.addClip()
        let bounds = path.bounds
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [top.cgColor, bottom.cgColor] as CFArray, locations: [0, 1]) {
            cg.drawLinearGradient(gradient, start: CGPoint(x: bounds.midX, y: bounds.minY), end: CGPoint(x: bounds.midX, y: bounds.maxY), options: [])
        }
        cg.restoreGState()
    }

    /// 네온 빛 번짐 (그리는 동안 같은 색 그림자)
    func glow(_ color: UIColor, radius: CGFloat = 5, _ draw: () -> Void) {
        cg.saveGState()
        cg.setShadow(offset: .zero, blur: u(radius), color: color.withAlphaComponent(0.85).cgColor)
        draw()
        cg.restoreGState()
    }

    /// 그 모양 안쪽만 그린다
    func clipped(to path: UIBezierPath, _ draw: () -> Void) {
        cg.saveGState()
        path.addClip()
        draw()
        cg.restoreGState()
    }

    /// (cx, cy) 기준으로 돌려서 그린다 (각도: 도)
    func rotated(_ degrees: CGFloat, around cx: CGFloat, _ cy: CGFloat, _ draw: () -> Void) {
        cg.saveGState()
        let center = p(cx, cy)
        cg.translateBy(x: center.x, y: center.y)
        cg.rotate(by: degrees * .pi / 180)
        cg.translateBy(x: -center.x, y: -center.y)
        draw()
        cg.restoreGState()
    }

    /// 8비트 픽셀 그림. rows 의 글자마다 palette 색 칸 하나 ("." 는 빈칸).
    func pixels(_ rows: [String], palette: [Character: UIColor], in area: CGRect) {
        let cols = rows.map(\.count).max() ?? 1
        let cell = min(area.width / CGFloat(cols), area.height / CGFloat(rows.count))
        let originX = area.minX + (area.width - cell * CGFloat(cols)) / 2
        let originY = area.minY + (area.height - cell * CGFloat(rows.count)) / 2
        for (row, line) in rows.enumerated() {
            for (col, char) in line.enumerated() {
                guard let color = palette[char] else { continue }
                color.setFill()
                // 칸 사이 틈이 보이지 않게 아주 조금 겹친다
                UIBezierPath(rect: CGRect(
                    x: p(originX + CGFloat(col) * cell, 0).x - 0.25,
                    y: p(0, originY + CGFloat(row) * cell).y - 0.25,
                    width: u(cell) + 0.5,
                    height: u(cell) + 0.5
                )).fill()
            }
        }
    }

    // MARK: 글자

    enum FontStyle {
        case heavy, black, condensed, mono, rounded, italic
    }

    func font(_ size: CGFloat, _ style: FontStyle) -> UIFont {
        let points = u(size)
        switch style {
        case .heavy: return .systemFont(ofSize: points, weight: .heavy)
        case .black: return .systemFont(ofSize: points, weight: .black)
        case .condensed: return .systemFont(ofSize: points, weight: .black, width: .condensed)
        case .mono: return .monospacedSystemFont(ofSize: points, weight: .heavy)
        case .rounded:
            let base = UIFont.systemFont(ofSize: points, weight: .heavy)
            return base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: points) } ?? base
        case .italic:
            let base = UIFont.systemFont(ofSize: points, weight: .black)
            return base.fontDescriptor.withSymbolicTraits(.traitItalic).map { UIFont(descriptor: $0, size: points) } ?? base
        }
    }

    /// 가운데 (cx, cy) 에 글자를 쓴다. maxWidth 를 넘으면 글자 크기를 줄인다.
    func text(_ string: String, _ cx: CGFloat, _ cy: CGFloat, size: CGFloat, style: FontStyle, color: UIColor, kern: CGFloat = 0, maxWidth: CGFloat? = nil) {
        var fontSize = size
        var attributed = makeText(string, size: fontSize, style: style, color: color, kern: kern)
        if let maxWidth {
            while attributed.size().width > u(maxWidth), fontSize > 4 {
                fontSize *= 0.92
                attributed = makeText(string, size: fontSize, style: style, color: color, kern: kern * fontSize / size)
            }
        }
        let measured = attributed.size()
        // 자간은 마지막 글자 뒤에도 붙으므로 그만큼 빼고 가운데를 맞춘다
        let trailingKern = u(kern * fontSize / size)
        attributed.draw(at: CGPoint(
            x: p(cx, 0).x - (measured.width - trailingKern) / 2,
            y: p(0, cy).y - measured.height / 2
        ))
    }

    private func makeText(_ string: String, size: CGFloat, style: FontStyle, color: UIColor, kern: CGFloat) -> NSAttributedString {
        NSAttributedString(string: string, attributes: [
            .font: font(size, style),
            .foregroundColor: color,
            .kern: u(kern),
        ])
    }
}

/// 스티커 그림에만 쓰는 색 (사진 위에 얹는 그림이라 앱 테마와 상관없이 고정)
enum StickerInk {
    static let plate = UIColor(red: 0.07, green: 0.07, blue: 0.08, alpha: 1)
    static let outline = UIColor(red: 0.08, green: 0.06, blue: 0.1, alpha: 1)
    static let lime = UIColor(red: 0.8, green: 1.0, blue: 0.2, alpha: 1)
    static let neonPink = UIColor(red: 1.0, green: 0.25, blue: 0.6, alpha: 1)
    static let hotRed = UIColor(red: 1.0, green: 0.22, blue: 0.36, alpha: 1)
    static let cyan = UIColor(red: 0.3, green: 0.95, blue: 1.0, alpha: 1)
    static let gold = UIColor(red: 1.0, green: 0.84, blue: 0.25, alpha: 1)
    static let orange = UIColor(red: 1.0, green: 0.48, blue: 0.12, alpha: 1)
    static let yellow = UIColor(red: 1.0, green: 0.86, blue: 0.15, alpha: 1)
    static let cream = UIColor(red: 1.0, green: 0.97, blue: 0.82, alpha: 1)
    static let white = UIColor.white
    static let silver = UIColor(red: 0.82, green: 0.84, blue: 0.88, alpha: 1)
    static let iron = UIColor(red: 0.2, green: 0.21, blue: 0.24, alpha: 1)

    static func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> UIColor {
        UIColor(red: r, green: g, blue: b, alpha: 1)
    }
}

/// 프리셋 → 그림 스티커 원본
enum StickerArt {
    static func source(for preset: StampPreset) -> StickerSource? {
        switch preset.content {
        case .graphic(let sticker): return source(for: sticker)
        case .sport(let category): return source(for: category)
        default: return nil
        }
    }
}
