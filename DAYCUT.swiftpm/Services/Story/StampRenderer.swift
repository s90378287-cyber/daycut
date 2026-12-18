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
        let scale = canvasSize.width / referenceSize.width
        guard let stamp = block(for: selection, context: context, scale: scale) else { return }
        let isLeading = selection.position == .topLeading || selection.position == .bottomLeading
        let isTop = selection.position == .topLeading || selection.position == .topTrailing
        stamp.draw(CGPoint(
            x: isLeading ? Insets.side * scale : canvasSize.width - Insets.side * scale - stamp.size.width,
            y: isTop ? Insets.top * scale : canvasSize.height - Insets.bottom * scale - stamp.size.height
        ))
    }

    /// 스탬프 한 덩어리 (크기 + 왼쪽 위 기준으로 그리기). 글자 줄은 위치(왼쪽/오른쪽)에 맞춰 정렬한다.
    struct Block {
        var size: CGSize
        var draw: (CGPoint) -> Void
    }

    static func block(for selection: StampSelection, context: StampContext, scale: CGFloat) -> Block? {
        guard let preset = StampPreset.preset(id: selection.presetID) else { return nil }
        if let artwork = StickerArtwork.artwork(for: preset, context: context, tone: selection.tone) {
            guard let size = artwork.displaySize(scale: scale) else { return nil }
            return Block(size: size) { origin in
                drawArtwork(artwork, in: CGRect(origin: origin, size: size), tone: selection.tone, shadowScale: scale)
            }
        }

        let isLeading = selection.position == .topLeading || selection.position == .bottomLeading
        let lines = layoutLines(preset: preset, context: context, color: textColor(selection.tone), scale: scale)
        let blockWidth = lines.map(\.size.width).max() ?? 0
        let blockHeight = lines.reduce(0) { $0 + $1.size.height + $1.gapAfter }
        return Block(size: CGSize(width: blockWidth, height: blockHeight)) { origin in
            guard let cg = UIGraphicsGetCurrentContext() else { return }
            cg.saveGState()
            applyShadow(cg, tone: selection.tone, scale: scale)
            var y = origin.y
            for line in lines {
                let lineX = isLeading ? origin.x : origin.x + blockWidth - line.size.width
                line.draw(CGRect(origin: CGPoint(x: lineX, y: y), size: line.size))
                y += line.size.height + line.gapAfter
            }
            cg.restoreGState()
        }
    }

    // MARK: - 스티커 (벡터 · 이미지)

    /// 편집기 칩에 쓰는 스티커 작은 그림 (글자 스탬프면 nil). height 는 포인트.
    static func thumbnail(for preset: StampPreset, context: StampContext, tone: StampSelection.Tone, height: CGFloat) -> UIImage? {
        guard let artwork = StickerArtwork.artwork(for: preset, context: context, tone: tone),
              let full = artwork.displaySize(scale: 1), full.height > 0 else { return nil }
        let size = CGSize(width: ceil(full.width * height / full.height), height: height)
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = false
        format.preferredRange = .standard
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            drawArtwork(artwork, in: CGRect(origin: .zero, size: size), tone: tone, shadowScale: 0)
        }
    }

    /// 스티커를 rect 에 맞춰 그린다. 벡터는 다이컷 테두리 → 그림 순서로 한 겹(투명 레이어)에 그리고 그림자를 준다.
    /// shadowScale 이 0 이면 그림자를 주지 않는다 (칩 썸네일).
    static func drawArtwork(_ artwork: StickerArtwork, in rect: CGRect, tone: StampSelection.Tone, shadowScale: CGFloat) {
        guard let cg = UIGraphicsGetCurrentContext() else { return }
        cg.saveGState()
        if shadowScale > 0 {
            if case .vector(let art) = artwork, case .glow(let color) = art.shadow {
                cg.setShadow(offset: .zero, blur: 10 * shadowScale, color: color.cgColor)
            } else {
                cg.setShadow(
                    offset: CGSize(width: 0, height: 6 * shadowScale),
                    blur: 18 * shadowScale,
                    color: UIColor.black.withAlphaComponent(0.35).cgColor
                )
            }
        }
        switch artwork {
        case .image(let name, _):
            UIImage(named: name)?.draw(in: rect)
        case .vector(let art):
            cg.beginTransparencyLayer(auxiliaryInfo: nil)
            let unit = rect.height / art.paddedSize.height
            cg.translateBy(x: rect.minX, y: rect.minY)
            cg.scaleBy(x: unit, y: unit)
            cg.translateBy(x: art.outline, y: art.outline)
            cg.setLineCap(.round)
            cg.setLineJoin(.round)
            if art.outline > 0 {
                drawDieCut(art, color: tone == .white ? .white : UIColor(white: 0.07, alpha: 1), in: cg)
            }
            for element in art.elements {
                draw(element, in: cg)
            }
            cg.endTransparencyLayer()
        }
        cg.restoreGState()
    }

    /// 모든 도형을 테두리 두께만큼 부풀려 한 색으로 칠한다 (스티커를 오려 낸 흰 테두리)
    private static func drawDieCut(_ art: StickerArt, color: UIColor, in cg: CGContext) {
        cg.saveGState()
        color.setFill()
        color.setStroke()
        for element in art.elements {
            guard case .shape(let path, let fill, let stroke, let lineWidth, _) = element else { continue }
            if fill != nil {
                cg.addPath(path)
                cg.fillPath()
            }
            cg.addPath(path)
            cg.setLineWidth(art.outline * 2 + (stroke == nil ? 0 : lineWidth))
            cg.strokePath()
        }
        cg.restoreGState()
    }

    private static func draw(_ element: StickerArt.Element, in cg: CGContext) {
        switch element {
        case .shape(let path, let fill, let stroke, let lineWidth, let dash):
            if let fill {
                cg.setFillColor(fill.cgColor)
                cg.addPath(path)
                cg.fillPath()
            }
            if let stroke, lineWidth > 0 {
                cg.saveGState()
                cg.setStrokeColor(stroke.cgColor)
                cg.setLineWidth(lineWidth)
                if let dash { cg.setLineDash(phase: 0, lengths: dash) }
                cg.addPath(path)
                cg.strokePath()
                cg.restoreGState()
            }
        case .text(let string, let size, let weight, let style, let color, let center, let kern):
            let text = NSAttributedString(string: string, attributes: [
                .font: StickerLibrary.font(size: size, weight: weight, style: style),
                .foregroundColor: color,
                .kern: kern,
            ])
            let textSize = text.size()
            // 마지막 글자 뒤 자간은 빼고 가운데를 맞춘다
            text.draw(at: CGPoint(x: center.x - (textSize.width - kern) / 2, y: center.y - textSize.height / 2))
        }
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
        case .korean, .english, .sticker, .sport:
            return typographyLines(preset: preset, context: context, color: color, scale: scale)
        }
    }

    /// 글자 스탬프: 작은 캡션(`// 012` · `today's cut.`) → 얇은 본문(넓은 자간 · 이탤릭 · 모노) → 작은 날짜.
    /// 잡지 캡션 · 미니멀 룩북처럼 절제된 느낌.
    private static func typographyLines(preset: StampPreset, context: StampContext, color: UIColor, scale: CGFloat) -> [Line] {
        let mainText = preset.text(for: context)
        let isKorean = preset.group == .korean
        let mainSize: CGFloat = isKorean ? 66 : 70
        let mainFont: UIFont
        let mainKern: CGFloat
        switch preset.typeface {
        case .spaced:
            mainFont = UIFont.systemFont(ofSize: mainSize * scale, weight: .light)
            mainKern = (isKorean ? 0.22 : 0.34) * mainSize * scale
        case .italic:
            mainFont = italicFont(size: mainSize * scale, weight: isKorean ? .light : .regular)
            mainKern = (isKorean ? 0.12 : 0.04) * mainSize * scale
        case .mono:
            mainFont = UIFont.monospacedSystemFont(ofSize: mainSize * 0.82 * scale, weight: .light)
            mainKern = 0.08 * mainSize * scale
        }
        let caption = textLine(
            preset.captionText(for: context),
            font: UIFont.monospacedSystemFont(ofSize: 26 * scale, weight: .regular),
            kern: 3 * scale,
            color: color.withAlphaComponent(0.9),
            gapAfter: 14 * scale
        )
        let main = textLine(mainText, font: mainFont, kern: mainKern, color: color, gapAfter: 18 * scale)
        let rule = ruleLine(width: 44 * scale, thickness: 2 * scale, color: color.withAlphaComponent(0.85), gapAfter: 14 * scale)
        let footer = textLine(
            StampFormat.dotDate(context.day),
            font: UIFont.monospacedDigitSystemFont(ofSize: 24 * scale, weight: .light),
            kern: 4 * scale,
            color: color.withAlphaComponent(0.85),
            gapAfter: 0
        )
        return [caption, main, rule, footer]
    }

    private static func italicFont(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        guard let descriptor = base.fontDescriptor.withSymbolicTraits(.traitItalic) else { return base }
        return UIFont(descriptor: descriptor, size: size)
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
