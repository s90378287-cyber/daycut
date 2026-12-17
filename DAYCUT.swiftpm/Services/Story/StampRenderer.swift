import UIKit

/// 스탬프 그리기. 편집 화면 미리보기 · 9:16 사진 카드 · 9:16 영상(오버레이)이 모두 이 함수로 그려
/// 어디서 보든 같은 모양이 나온다.
///
/// 크기는 1080×1920 캔버스 기준 픽셀로 정하고, 다른 크기에서는 가로 비율로 줄이거나 늘린다.
/// 인스타 스토리 위 · 아래 UI(프로필 · 답장 칸)에 가리지 않도록 위 · 아래 여백을 넉넉히 둔다.
enum StampRenderer {
    static let referenceSize = CGSize(width: 1080, height: 1920)

    struct Insets {
        static let side: CGFloat = 72
        static let top: CGFloat = 170
        static let bottom: CGFloat = 250
    }

    // MARK: - 투명 오버레이 이미지

    /// 캔버스 크기의 투명 이미지에 스탬프만 그린다 (미리보기 · 영상 오버레이용)
    static func overlayImage(_ selection: StampSelection, context: StampContext, canvasSize: CGSize) -> UIImage {
        renderTransparent(canvasSize) { _ in
            drawStamp(selection, context: context, canvasSize: canvasSize)
        }
    }

    /// 월간 영상 컷 구석의 작은 날짜 스탬프 ("2026.12.17 THU")
    static func dateBadgeImage(_ day: CutDay, canvasSize: CGSize) -> UIImage {
        renderTransparent(canvasSize) { _ in
            drawDateBadge(day, canvasSize: canvasSize)
        }
    }

    private static func renderTransparent(_ size: CGSize, _ draw: (UIGraphicsImageRendererContext) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        // 넓은 색 영역 기기에서도 8비트로 그린다 (16비트면 한 장에 메모리가 두 배)
        format.preferredRange = .standard
        return UIGraphicsImageRenderer(size: size, format: format).image(actions: draw)
    }

    // MARK: - 현재 그래픽 컨텍스트에 그리기

    /// 지금 열려 있는 UIKit 그래픽 컨텍스트(캔버스 크기)에 스탬프를 그린다.
    static func drawStamp(_ selection: StampSelection, context: StampContext, canvasSize: CGSize) {
        guard let preset = StampPreset.preset(id: selection.presetID) else { return }
        let scale = canvasSize.width / referenceSize.width
        let color = textColor(selection.tone)
        let isLeading = selection.position == .topLeading || selection.position == .bottomLeading
        let isTop = selection.position == .topLeading || selection.position == .topTrailing

        let lines = layoutLines(preset: preset, context: context, color: color, scale: scale)
        let blockWidth = lines.map(\.size.width).max() ?? 0
        let blockHeight = lines.reduce(0) { $0 + $1.size.height + $1.gapAfter }

        let x = isLeading ? Insets.side * scale : canvasSize.width - Insets.side * scale - blockWidth
        var y = isTop ? Insets.top * scale : canvasSize.height - Insets.bottom * scale - blockHeight

        guard let cg = UIGraphicsGetCurrentContext() else { return }
        cg.saveGState()
        applyShadow(cg, tone: selection.tone, scale: scale)
        for line in lines {
            let lineX = isLeading ? x : x + blockWidth - line.size.width
            line.draw(CGRect(origin: CGPoint(x: lineX, y: y), size: line.size))
            y += line.size.height + line.gapAfter
        }
        cg.restoreGState()
    }

    static func drawDateBadge(_ day: CutDay, canvasSize: CGSize) {
        let scale = canvasSize.width / referenceSize.width
        let text = NSAttributedString(string: StampFormat.dateLine(day), attributes: [
            .font: UIFont.monospacedDigitSystemFont(ofSize: 34 * scale, weight: .semibold),
            .foregroundColor: UIColor.white,
            .kern: 1.5 * scale,
        ])
        let size = text.size()
        guard let cg = UIGraphicsGetCurrentContext() else { return }
        cg.saveGState()
        applyShadow(cg, tone: .white, scale: scale)
        text.draw(at: CGPoint(
            x: Insets.side * scale,
            y: canvasSize.height - Insets.bottom * scale - size.height
        ))
        cg.restoreGState()
    }

    // MARK: - 줄 구성

    /// 스탬프 한 줄 (글자, 구분선, 아이콘+글자)
    private struct Line {
        var size: CGSize
        var gapAfter: CGFloat
        var draw: (CGRect) -> Void
    }

    private static func layoutLines(preset: StampPreset, context: StampContext, color: UIColor, scale: CGFloat) -> [Line] {
        let mainText = preset.text(for: context)
        switch preset.group {
        case .dateSport:
            return [iconTextLine(
                text: mainText,
                symbolName: preset.showsSportIcon ? context.category?.symbolName : nil,
                font: UIFont.monospacedDigitSystemFont(ofSize: 46 * scale, weight: .semibold),
                kern: 2 * scale,
                color: color,
                scale: scale
            )]
        case .korean, .english:
            let mainFont: UIFont = preset.group == .english
                ? UIFont.systemFont(ofSize: 72 * scale, weight: .black, width: .condensed)
                : UIFont.systemFont(ofSize: 64 * scale, weight: .heavy)
            let main = textLine(mainText, font: mainFont, kern: (preset.group == .english ? 3 : 0) * scale, color: color, gapAfter: 16 * scale)
            let rule = ruleLine(width: 64 * scale, thickness: 4 * scale, color: color, gapAfter: 14 * scale)
            let sub = textLine(
                StampFormat.dateLine(context.day),
                font: UIFont.monospacedDigitSystemFont(ofSize: 28 * scale, weight: .medium),
                kern: 2 * scale,
                color: color.withAlphaComponent(0.85),
                gapAfter: 0
            )
            return [main, rule, sub]
        }
    }

    private static func textLine(_ string: String, font: UIFont, kern: CGFloat, color: UIColor, gapAfter: CGFloat) -> Line {
        let text = NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color, .kern: kern])
        let size = text.size()
        return Line(size: CGSize(width: ceil(size.width), height: ceil(size.height)), gapAfter: gapAfter) { rect in
            text.draw(at: rect.origin)
        }
    }

    private static func ruleLine(width: CGFloat, thickness: CGFloat, color: UIColor, gapAfter: CGFloat) -> Line {
        Line(size: CGSize(width: width, height: thickness), gapAfter: gapAfter) { rect in
            color.setFill()
            UIBezierPath(rect: rect).fill()
        }
    }

    private static func iconTextLine(text: String, symbolName: String?, font: UIFont, kern: CGFloat, color: UIColor, scale: CGFloat) -> Line {
        let attributed = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color, .kern: kern])
        let textSize = attributed.size()
        let icon: UIImage? = symbolName.flatMap { name in
            UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: font.pointSize * 0.95, weight: .semibold))?
                .withTintColor(color, renderingMode: .alwaysOriginal)
        }
        let spacing = icon == nil ? 0 : 18 * scale
        let iconSize = icon.map { image -> CGSize in
            let ratio = image.size.width / max(image.size.height, 1)
            let height = textSize.height * 0.9
            return CGSize(width: height * ratio, height: height)
        } ?? .zero
        let size = CGSize(width: ceil(iconSize.width + spacing + textSize.width), height: ceil(textSize.height))
        return Line(size: size, gapAfter: 0) { rect in
            if let icon {
                icon.draw(in: CGRect(
                    x: rect.minX,
                    y: rect.minY + (rect.height - iconSize.height) / 2,
                    width: iconSize.width,
                    height: iconSize.height
                ))
            }
            attributed.draw(at: CGPoint(x: rect.minX + iconSize.width + spacing, y: rect.minY))
        }
    }

    // MARK: - 색 · 그림자

    static func textColor(_ tone: StampSelection.Tone) -> UIColor {
        switch tone {
        case .white: return .white
        case .black: return UIColor(white: 0.04, alpha: 1)
        }
    }

    /// 밝은 사진 위 흰 글자 · 어두운 사진 위 검은 글자도 읽히도록 옅은 그림자를 준다
    private static func applyShadow(_ cg: CGContext, tone: StampSelection.Tone, scale: CGFloat) {
        switch tone {
        case .white:
            cg.setShadow(offset: .zero, blur: 14 * scale, color: UIColor.black.withAlphaComponent(0.35).cgColor)
        case .black:
            cg.setShadow(offset: .zero, blur: 12 * scale, color: UIColor.white.withAlphaComponent(0.3).cgColor)
        }
    }
}
