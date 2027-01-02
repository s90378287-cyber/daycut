import CoreImage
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
    static func titleCard(month: CutMonth, cutCount: Int, cover: UIImage? = nil, summary: String? = nil, canvasSize: CGSize = canvasSize) -> UIImage {
        titleCard(title: month.title, cutCount: cutCount, cover: cover, summary: summary, canvasSize: canvasSize)
    }

    /// 리캡 인트로 카드 (1.4 에디토리얼): 제목("2026.12" · "12.21 – 12.27") / 포인트 색 "N CUTS" / (있으면) 요약 한 줄 / 아래 작은 "DAYCUT."
    ///
    /// - `cover`: 그 기간 대표 컷(가장 최근 컷 썸네일). 있으면 화면 가득 흐리게 깔고 어둡게(딤 약 50%) 덮는다. 없으면 예전처럼 어두운 바탕.
    /// - `summary`: "GYM · TOTAL 8H 20M" 처럼 가장 많이 한 종목 · 불러온 운동 시간 합 (고정 영어, 값이 있을 때만 — 가짜 숫자 없음)
    /// - 제목 자리(왼쪽 96px · 높이 42%)와 긴 제목 줄이기는 예전 그대로다 (주간 · 2주 제목도 오른쪽 여백 안).
    static func titleCard(
        title titleText: String, cutCount: Int, cover: UIImage? = nil, summary: String? = nil,
        canvasSize: CGSize = canvasSize
    ) -> UIImage {
        let blurred = cover.flatMap { blurredCover($0) }
        return render(canvasSize) {
            let scale = canvasSize.width / StampRenderer.referenceSize.width
            let canvasRect = CGRect(origin: .zero, size: canvasSize)
            UIColor(white: 0.055, alpha: 1).setFill()
            UIBezierPath(rect: canvasRect).fill()
            if let blurred {
                drawFilled(blurred, canvasSize: canvasSize)
                UIColor.black.withAlphaComponent(introDim).setFill()
                UIBezierPath(rect: canvasRect).fill()
                // 아래쪽을 조금 더 어둡게 (워드마크 · 글자가 사진 위에서도 또렷하게)
                if let cg = UIGraphicsGetCurrentContext(),
                   let gradient = CGGradient(
                       colorsSpace: CGColorSpaceCreateDeviceRGB(),
                       colors: [UIColor.black.withAlphaComponent(0).cgColor, UIColor.black.withAlphaComponent(0.35).cgColor] as CFArray,
                       locations: [0, 1]
                   ) {
                    cg.drawLinearGradient(
                        gradient,
                        start: CGPoint(x: 0, y: canvasSize.height * 0.55),
                        end: CGPoint(x: 0, y: canvasSize.height),
                        options: [.drawsAfterEndLocation]
                    )
                }
            }

            let accent = UIColor(red: 0.86, green: 1.0, blue: 0.24, alpha: 1)
            func titleString(size: CGFloat) -> NSAttributedString {
                NSAttributedString(string: titleText, attributes: [
                    .font: UIFont.monospacedDigitSystemFont(ofSize: size * scale, weight: .heavy),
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
                .font: UIFont.monospacedDigitSystemFont(ofSize: 50 * scale, weight: .semibold),
                .foregroundColor: accent,
                .kern: 8 * scale,
            ])
            let mark = NSAttributedString(string: "DAYCUT.", attributes: [
                .font: UIFont.systemFont(ofSize: 32 * scale, weight: .heavy, width: .condensed),
                .foregroundColor: UIColor.white.withAlphaComponent(0.6),
                .kern: 6 * scale,
            ])
            let left = 96 * scale
            let titleSize = title.size()
            let titleY = canvasSize.height * 0.42
            // 제목 위 얇은 선 (에디토리얼 구분선)
            UIColor.white.withAlphaComponent(0.55).setFill()
            UIBezierPath(rect: CGRect(x: left + 6 * scale, y: titleY - 36 * scale, width: 88 * scale, height: max(1, 3 * scale))).fill()
            title.draw(at: CGPoint(x: left, y: titleY))
            let countY = titleY + titleSize.height + 16 * scale
            count.draw(at: CGPoint(x: left + 6 * scale, y: countY))
            if let summary, !summary.isEmpty {
                let line = NSAttributedString(string: summary, attributes: [
                    .font: UIFont.systemFont(ofSize: 30 * scale, weight: .medium),
                    .foregroundColor: UIColor.white.withAlphaComponent(0.72),
                    .kern: 5 * scale,
                ])
                line.draw(with: CGRect(x: left + 6 * scale, y: countY + count.size().height + 18 * scale, width: maxTitleWidth, height: 60 * scale),
                          options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], context: nil)
            }
            let markSize = mark.size()
            mark.draw(at: CGPoint(x: left + 6 * scale, y: canvasSize.height - StampRenderer.Insets.bottom * scale - markSize.height))
        }
    }

    /// 인트로 사진 위 딤 (검정 투명도)
    static let introDim: CGFloat = 0.5

    /// 인트로 배경: 대표 컷을 크게 흐린다 (썸네일 크기 그대로 흐린 뒤 캔버스에 꽉 채워 그린다 — 늘어나도 흐린 그림이라 괜찮다)
    static func blurredCover(_ image: UIImage) -> UIImage? {
        guard let cgImage = image.cgImage else { return nil }
        let input = CIImage(cgImage: cgImage)
        let extent = input.extent
        guard extent.width > 0, extent.height > 0 else { return nil }
        let radius = max(extent.width, extent.height) * 0.035
        guard let filter = CIFilter(name: "CIGaussianBlur") else { return nil }
        filter.setValue(input.clampedToExtent(), forKey: kCIInputImageKey)
        filter.setValue(radius, forKey: kCIInputRadiusKey)
        guard let output = filter.outputImage?.cropped(to: extent),
              let blurred = CIContext(options: [.cacheIntermediates: false]).createCGImage(output, from: extent)
        else { return nil }
        return UIImage(cgImage: blurred, scale: 1, orientation: image.imageOrientation)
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
