import UIKit

/// 9:16(1080×1920) 정지 화면 그리기: 사진 꽉 채우기, 스탬프를 얹은 사진 카드, 월간 영상 인트로 카드.
enum StoryRenderer {
    static let canvasSize = StampRenderer.referenceSize

    /// 사진을 9:16 캔버스에 꽉 채워(aspect fill, 가운데 기준 자르기) 그린 이미지
    static func filledImage(_ image: UIImage, canvasSize: CGSize = canvasSize) -> UIImage {
        render(canvasSize) {
            drawFilled(image, canvasSize: canvasSize)
        }
    }

    /// 9:16 사진 카드: 꽉 채운 사진 + 스탬프들 (배열 순서대로, 없으면 사진만) + (켜져 있으면) 맨 위에 워터마크
    static func photoCard(
        _ image: UIImage, stamps: [StampSelection], context: StampContext,
        watermark: Bool = false, canvasSize: CGSize = canvasSize
    ) -> UIImage {
        render(canvasSize) {
            drawFilled(image, canvasSize: canvasSize)
            StampRenderer.drawStamps(stamps, context: context, canvasSize: canvasSize)
            if watermark && StampRenderer.showsDefaultWatermark(stamps) {
                StampRenderer.drawWatermark(canvasSize: canvasSize)
            }
        }
    }

    /// 월간 영상 인트로 카드: "2026.12" / "14 CUTS" / "DAYCUT."
    static func titleCard(month: CutMonth, cutCount: Int, canvasSize: CGSize = canvasSize) -> UIImage {
        titleCard(title: month.title, cutCount: cutCount, canvasSize: canvasSize)
    }

    /// 리캡 인트로 카드: 제목("2026.12" · "12.21 – 12.27") / "N CUTS" / "DAYCUT."
    /// 긴 제목(주간 · 2주)은 왼쪽 여백 안에 들어오도록 글자를 줄인다 (월간 제목은 예전 크기 그대로).
    static func titleCard(title titleText: String, cutCount: Int, canvasSize: CGSize = canvasSize) -> UIImage {
        render(canvasSize) {
            let scale = canvasSize.width / StampRenderer.referenceSize.width
            UIColor(white: 0.055, alpha: 1).setFill()
            UIBezierPath(rect: CGRect(origin: .zero, size: canvasSize)).fill()

            let accent = UIColor(red: 0.86, green: 1.0, blue: 0.24, alpha: 1)
            func titleString(size: CGFloat) -> NSAttributedString {
                NSAttributedString(string: titleText, attributes: [
                    .font: UIFont.monospacedDigitSystemFont(ofSize: size * scale, weight: .black),
                    .foregroundColor: UIColor.white,
                    .kern: -2 * scale,
                ])
            }
            let maxTitleWidth = canvasSize.width - 2 * 96 * scale
            var title = titleString(size: 150)
            let fullWidth = title.size().width
            if fullWidth > maxTitleWidth, fullWidth > 0 {
                title = titleString(size: max(60, (150 * maxTitleWidth / fullWidth).rounded(.down)))
            }
            let count = NSAttributedString(string: cutCount == 1 ? "1 CUT" : "\(cutCount) CUTS", attributes: [
                .font: UIFont.monospacedDigitSystemFont(ofSize: 56 * scale, weight: .heavy),
                .foregroundColor: accent,
                .kern: 4 * scale,
            ])
            let mark = NSAttributedString(string: "DAYCUT.", attributes: [
                .font: UIFont.systemFont(ofSize: 40 * scale, weight: .black, width: .condensed),
                .foregroundColor: UIColor.white.withAlphaComponent(0.7),
                .kern: 4 * scale,
            ])
            let left = 96 * scale
            let titleSize = title.size()
            let titleY = canvasSize.height * 0.42
            title.draw(at: CGPoint(x: left, y: titleY))
            count.draw(at: CGPoint(x: left + 6 * scale, y: titleY + titleSize.height + 12 * scale))
            let markSize = mark.size()
            mark.draw(at: CGPoint(x: left + 6 * scale, y: canvasSize.height - StampRenderer.Insets.bottom * scale - markSize.height))
        }
    }

    // MARK: - 도우미

    static func drawFilled(_ image: UIImage, canvasSize: CGSize) {
        UIColor.black.setFill()
        UIBezierPath(rect: CGRect(origin: .zero, size: canvasSize)).fill()
        let imageSize = image.size
        guard imageSize.width > 0, imageSize.height > 0 else { return }
        let scale = max(canvasSize.width / imageSize.width, canvasSize.height / imageSize.height)
        let drawSize = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        image.draw(in: CGRect(
            x: (canvasSize.width - drawSize.width) / 2,
            y: (canvasSize.height - drawSize.height) / 2,
            width: drawSize.width,
            height: drawSize.height
        ))
    }

    private static func render(_ size: CGSize, _ draw: () -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        // 넓은 색 영역 기기에서도 8비트로 그린다 (16비트면 한 장에 메모리가 두 배)
        format.preferredRange = .standard
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in draw() }
    }
}
