import UIKit

/// 내보내기 결과물(9:16 사진 카드 · 9:16 영상 카드 · 월간 결산 컷)에만 얹는 DAYCUT 워터마크.
/// 원본 파일 · 앱 안 보관 파일 · 편집 캔버스 미리보기에는 그리지 않는다.
///
/// 오른쪽 아래, [미니 필름 아이콘] + 간격 + "DAYCUT" 글자. 배지 배경 없이 CoreGraphics 벡터로 그린다.
/// 크기는 1080×1920 기준 픽셀이고, 다른 캔버스에서는 가로 비율로 줄이거나 늘린다.
extension StampRenderer {
    enum Watermark {
        /// 미니 필름 아이콘 크기 (1080 기준)
        static let iconSize = CGSize(width: 32, height: 38)
        /// 아이콘과 글자 사이
        static let gap: CGFloat = 12
        /// 오른쪽 여백
        static let right: CGFloat = 60
        static let fontSize: CGFloat = 30
        static let kern: CGFloat = 4
        static let text = "DAYCUT"

        /// 필름 몸통 (오프화이트 #F8F8F2)
        static let body = UIColor(red: 0xF8 / 255, green: 0xF8 / 255, blue: 0xF2 / 255, alpha: 0.9)
        /// 스프로킷 구멍 (#141416)
        static let sprocket = UIColor(red: 0x14 / 255, green: 0x14 / 255, blue: 0x16 / 255, alpha: 0.82)
        /// 가운데 프레임 (DAYCUT 라임 #D6FF00)
        static let frame = UIColor(red: 0xD6 / 255, green: 0xFF / 255, blue: 0x00 / 255, alpha: 0.92)
        /// 재생 삼각형 (#121214)
        static let play = UIColor(red: 0x12 / 255, green: 0x12 / 255, blue: 0x14 / 255, alpha: 1)
        /// 글자 (흰색 90%)
        static let textColor = UIColor.white.withAlphaComponent(0.9)
    }

    /// 워터마크 전체(아이콘 + 글자)가 차지하는 사각형. 아래 끝은 구석 날짜와 같은 줄(`Insets.bottom`)에 맞춘다.
    static func watermarkRect(canvasSize: CGSize) -> CGRect {
        let layout = watermarkLayout(canvasSize: canvasSize)
        return layout.icon.union(layout.textFrame)
    }

    /// 지금 열려 있는 UIKit 그래픽 컨텍스트(캔버스 크기)의 오른쪽 아래에 워터마크를 그린다.
    static func drawWatermark(canvasSize: CGSize) {
        guard let cg = UIGraphicsGetCurrentContext() else { return }
        let scale = canvasSize.width / referenceSize.width
        let layout = watermarkLayout(canvasSize: canvasSize)

        cg.saveGState()
        // 밝은 사진에서도 읽히는 옅은 그림자. 투명 레이어로 묶어 아이콘 안쪽 겹친 도형끼리 그림자가 지지 않게 한다.
        cg.setShadow(
            offset: CGSize(width: 0, height: 1 * scale),
            blur: 4 * scale,
            color: UIColor.black.withAlphaComponent(0.32).cgColor
        )
        // 워터마크 자리만 레이어로 잡는다 (그림자 번짐 여유 포함, 캔버스 전체 크기 버퍼를 만들지 않게)
        let layer = layout.icon.union(layout.textFrame).insetBy(dx: -12 * scale, dy: -12 * scale)
        cg.beginTransparencyLayer(in: layer, auxiliaryInfo: nil)
        drawFilmIcon(in: layout.icon)
        layout.text.draw(at: layout.textFrame.origin)
        cg.endTransparencyLayer()
        cg.restoreGState()
    }

    // MARK: - 배치

    private struct WatermarkLayout {
        var icon: CGRect
        var text: NSAttributedString
        /// 글자 그리는 자리 (끝 자간을 뺀 실제 글자 폭)
        var textFrame: CGRect
    }

    private static func watermarkLayout(canvasSize: CGSize) -> WatermarkLayout {
        let scale = canvasSize.width / referenceSize.width
        let text = NSAttributedString(string: Watermark.text, attributes: [
            .font: UIFont.systemFont(ofSize: Watermark.fontSize * scale, weight: .bold),
            .foregroundColor: Watermark.textColor,
            .kern: Watermark.kern * scale,
        ])
        let measured = text.size()
        // 마지막 글자 뒤에도 자간이 붙으므로 오른쪽 여백을 맞출 때는 뺀다
        let textWidth = max(0, measured.width - Watermark.kern * scale)
        let iconSize = CGSize(width: Watermark.iconSize.width * scale, height: Watermark.iconSize.height * scale)
        let rowHeight = max(iconSize.height, measured.height)
        let bottom = canvasSize.height - Insets.bottom * scale
        let right = canvasSize.width - Watermark.right * scale
        let textX = right - textWidth
        let iconX = textX - Watermark.gap * scale - iconSize.width
        let rowY = bottom - rowHeight
        return WatermarkLayout(
            icon: CGRect(x: iconX, y: rowY + (rowHeight - iconSize.height) / 2, width: iconSize.width, height: iconSize.height),
            text: text,
            textFrame: CGRect(x: textX, y: rowY + (rowHeight - measured.height) / 2, width: textWidth, height: measured.height)
        )
    }

    // MARK: - 미니 필름 아이콘

    /// 세로 필름 한 칸: 오프화이트 몸통 + 좌우 스프로킷 구멍 4개씩 + 가운데 라임 프레임 + 재생 삼각형
    private static func drawFilmIcon(in rect: CGRect) {
        let unit = rect.width / Watermark.iconSize.width
        func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
            CGRect(x: rect.minX + x * unit, y: rect.minY + y * unit, width: w * unit, height: h * unit)
        }

        Watermark.body.setFill()
        UIBezierPath(roundedRect: rect, cornerRadius: 5 * unit).fill()

        // 스프로킷 구멍: 좌우 세로로 4개씩 고르게
        Watermark.sprocket.setFill()
        let holeSize = CGSize(width: 4, height: 4.5)
        let height = Watermark.iconSize.height
        for index in 0..<4 {
            let centerY = height * (CGFloat(index) + 0.5) / 4
            for x in [CGFloat(3), Watermark.iconSize.width - 3 - holeSize.width] {
                UIBezierPath(
                    roundedRect: box(x, centerY - holeSize.height / 2, holeSize.width, holeSize.height),
                    cornerRadius: 1 * unit
                ).fill()
            }
        }

        // 가운데 라임 프레임
        let frame = box(10, 6, 12, 26)
        Watermark.frame.setFill()
        UIBezierPath(roundedRect: frame, cornerRadius: 2 * unit).fill()

        // 재생 삼각형 (프레임 가운데, 시각 중심을 맞추려 살짝 오른쪽)
        let play = UIBezierPath()
        play.move(to: CGPoint(x: frame.midX - 2.5 * unit, y: frame.midY - 4 * unit))
        play.addLine(to: CGPoint(x: frame.midX - 2.5 * unit, y: frame.midY + 4 * unit))
        play.addLine(to: CGPoint(x: frame.midX + 3.5 * unit, y: frame.midY))
        play.close()
        Watermark.play.setFill()
        play.fill()
    }
}
