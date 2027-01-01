import UIKit

/// DAYCUT 워터마크 (무료 버전, `FeatureFlags.exportWatermark`).
///
/// 내보내기 결과물(9:16 사진 카드 · 9:16 영상 카드 · 월간 결산 컷)과 편집 캔버스 · 컷 상세 미리보기에
/// 똑같이 보이도록 모두 이 `drawWatermark` 한 함수로 그린다. 원본 파일 · 앱 안 보관 파일에는 그리지 않는다.
///
/// 오른쪽 아래 구석, [미니 필름 아이콘] + 간격 + "DAYCUT" 글자. 배지 배경 없이 CoreGraphics 벡터로 그린다.
/// 배치는 늘 1080×1920 기준(`watermarkLayout`)으로 한 번 정하고, 캔버스에는 오른쪽 아래 구석을 기준으로
/// 가로 비율만큼 통째로 줄이거나 늘려 얹는다 (`watermarkTransform`). 그래서 미리보기(작은 캔버스)에서도
/// 글꼴 크기별 모양 차이 없이 내보내기와 같은 비율 · 자리로 보인다.
extension StampRenderer {
    enum Watermark {
        /// 미니 필름 아이콘 크기 (1080 기준). 높이를 "DAYCUT" 글자 높이에 맞추고 가로를 조금 넓힌 비율
        static let iconSize = CGSize(width: 36, height: 25)
        /// 아이콘과 글자 사이
        static let gap: CGFloat = 12
        /// 오른쪽 여백
        static let right: CGFloat = 56
        /// 아래 여백. 스탬프 모서리 여백(`Insets.bottom` 250)과 따로, 구석에 붙도록 낮춘다
        static let bottom: CGFloat = 60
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

    /// 1080×1920 기준 배치를 캔버스로 옮기는 변환: 오른쪽 아래 구석을 맞추고 가로 비율만큼 줄이거나 늘린다.
    static func watermarkTransform(canvasSize: CGSize) -> CGAffineTransform {
        let scale = canvasSize.width / referenceSize.width
        return CGAffineTransform(
            translationX: canvasSize.width - referenceSize.width * scale,
            y: canvasSize.height - referenceSize.height * scale
        ).scaledBy(x: scale, y: scale)
    }

    /// 워터마크(아이콘 + 글자 대문자 높이)가 차지하는 사각형 (캔버스 좌표)
    static func watermarkRect(canvasSize: CGSize) -> CGRect {
        watermarkLayout().bounds.applying(watermarkTransform(canvasSize: canvasSize))
    }

    /// 지금 열려 있는 UIKit 그래픽 컨텍스트(캔버스 크기, 위가 y = 0)의 오른쪽 아래에 워터마크를 그린다.
    static func drawWatermark(canvasSize: CGSize) {
        guard let cg = UIGraphicsGetCurrentContext(), canvasSize.width > 0, canvasSize.height > 0 else { return }
        let layout = watermarkLayout()
        let scale = canvasSize.width / referenceSize.width
        // 그림자는 변환(CTM)을 따르지 않고 기기 픽셀 단위라, 지금 컨텍스트의 픽셀 배율 × 캔버스 비율을 직접 곱한다
        let device = cg.userSpaceToDeviceSpaceTransform
        let pixels = sqrt(abs(device.a * device.d - device.b * device.c))
        let shadowScale = scale * (pixels > 0 ? pixels : 1)

        cg.saveGState()
        cg.concatenate(watermarkTransform(canvasSize: canvasSize))
        // 밝은 사진에서도 읽히는 옅은 그림자. 투명 레이어로 묶어 아이콘 안쪽 겹친 도형끼리 그림자가 지지 않게 한다.
        cg.setShadow(
            offset: CGSize(width: 0, height: 1 * shadowScale),
            blur: 4 * shadowScale,
            color: UIColor.black.withAlphaComponent(0.32).cgColor
        )
        // 워터마크 자리만 레이어로 잡는다 (그림자 번짐 여유 포함, 캔버스 전체 크기 버퍼를 만들지 않게)
        cg.beginTransparencyLayer(in: layout.bounds.insetBy(dx: -12, dy: -12), auxiliaryInfo: nil)
        drawFilmIcon(in: layout.icon)
        layout.text.draw(at: layout.textOrigin)
        cg.endTransparencyLayer()
        cg.restoreGState()
    }

    // MARK: - 배치 (1080×1920 기준)

    struct WatermarkLayout {
        /// 미니 필름 아이콘 자리
        var icon: CGRect
        var text: NSAttributedString
        /// 글자를 그리는 왼쪽 위 (`NSAttributedString.draw(at:)`)
        var textOrigin: CGPoint
        /// 글자 대문자 높이 상자 (끝 자간을 뺀 폭)
        var capBox: CGRect

        var bounds: CGRect { icon.union(capBox) }
    }

    /// 아이콘은 글자 대문자 높이 가운데에 맞추고, 아이콘 · 글자 중 아래로 더 내려간 쪽이
    /// 아래 여백(`Watermark.bottom`) 줄에 닿게 놓는다. 오른쪽 끝은 오른쪽 여백(`Watermark.right`).
    static func watermarkLayout() -> WatermarkLayout {
        // 1.4: 굵기를 한 단계 낮춘 미니멀 산세리프 (결과물 사진을 덜 방해하게)
        let font = UIFont.systemFont(ofSize: Watermark.fontSize, weight: .semibold)
        let text = NSAttributedString(string: Watermark.text, attributes: [
            .font: font,
            .foregroundColor: Watermark.textColor,
            .kern: Watermark.kern,
        ])
        // 마지막 글자 뒤에도 자간이 붙으므로 오른쪽 여백을 맞출 때는 뺀다
        let textWidth = max(0, text.size().width - Watermark.kern)
        let capHeight = font.capHeight
        let iconSize = Watermark.iconSize
        let bottomLine = referenceSize.height - Watermark.bottom
        let iconBelowBaseline = max(0, iconSize.height / 2 - capHeight / 2)
        let baseline = bottomLine - iconBelowBaseline
        let textX = referenceSize.width - Watermark.right - textWidth
        let capMidY = baseline - capHeight / 2
        return WatermarkLayout(
            icon: CGRect(
                x: textX - Watermark.gap - iconSize.width,
                y: capMidY - iconSize.height / 2,
                width: iconSize.width,
                height: iconSize.height
            ),
            text: text,
            textOrigin: CGPoint(x: textX, y: baseline - font.ascender),
            capBox: CGRect(x: textX, y: baseline - capHeight, width: textWidth, height: capHeight)
        )
    }

    // MARK: - 미니 필름 아이콘

    /// 가로로 살짝 넓은 필름 한 칸 (36×25 단위): 오프화이트 몸통 + 좌우 스프로킷 구멍 3개씩
    /// + 가운데 라임 프레임 + 재생 삼각형. 단위는 가로 · 세로 같은 비율이라 찌그러지지 않는다.
    private static func drawFilmIcon(in rect: CGRect) {
        let unit = rect.width / Watermark.iconSize.width
        func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
            CGRect(x: rect.minX + x * unit, y: rect.minY + y * unit, width: w * unit, height: h * unit)
        }
        let width = Watermark.iconSize.width
        let height = Watermark.iconSize.height

        Watermark.body.setFill()
        UIBezierPath(roundedRect: rect, cornerRadius: 4 * unit).fill()

        // 스프로킷 구멍: 좌우 세로로 3개씩 고르게
        Watermark.sprocket.setFill()
        let holeSize = CGSize(width: 3.6, height: 3.4)
        let edge: CGFloat = 2.4
        for index in 0..<3 {
            let centerY = height * (CGFloat(index) + 0.5) / 3
            for x in [edge, width - edge - holeSize.width] {
                UIBezierPath(
                    roundedRect: box(x, centerY - holeSize.height / 2, holeSize.width, holeSize.height),
                    cornerRadius: 0.9 * unit
                ).fill()
            }
        }

        // 가운데 라임 프레임 (구멍 줄 안쪽)
        let frame = box(9, 4, width - 18, height - 8)
        Watermark.frame.setFill()
        UIBezierPath(roundedRect: frame, cornerRadius: 2.5 * unit).fill()

        // 재생 삼각형 (프레임 가운데, 시각 중심을 맞추려 살짝 오른쪽)
        let play = UIBezierPath()
        play.move(to: CGPoint(x: frame.midX - 3 * unit, y: frame.midY - 4.25 * unit))
        play.addLine(to: CGPoint(x: frame.midX - 3 * unit, y: frame.midY + 4.25 * unit))
        play.addLine(to: CGPoint(x: frame.midX + 4.5 * unit, y: frame.midY))
        play.close()
        Watermark.play.setFill()
        play.fill()
    }
}
