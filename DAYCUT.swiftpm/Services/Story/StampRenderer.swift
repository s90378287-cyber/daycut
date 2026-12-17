import UIKit

/// 스탬프 그리기. 편집 화면 미리보기 · 9:16 사진 카드 · 9:16 영상(오버레이)이 모두 이 함수로 그려
/// 어디서 보든 같은 모양이 나온다.
///
/// 글자 스탬프(한글 · ENGLISH · 날짜)와 그림 스티커(`StickerSource`: 벡터 · 투명 PNG)를 모두 여기서 그린다.
/// 그림 스티커는 다이컷 테두리(화이트/블랙) + 옅은 그림자를 둘러 사진 위에서도 또렷하게 보인다.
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

    private static func renderTransparent(_ size: CGSize, pointScale: CGFloat = 1, _ draw: (UIGraphicsImageRendererContext) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = pointScale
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

        if let source = StickerArt.source(for: preset) {
            guard let size = stickerSize(source, scale: scale) else { return }
            let origin = CGPoint(
                x: isLeading ? Insets.side * scale : canvasSize.width - Insets.side * scale - size.width,
                y: isTop ? Insets.top * scale : canvasSize.height - Insets.bottom * scale - size.height
            )
            drawSticker(source, tone: selection.tone, in: CGRect(origin: origin, size: size), scale: scale)
            return
        }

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
        switch preset.content {
        case .dateOnly, .dateWithSport:
            return [iconTextLine(
                text: mainText,
                symbolName: preset.showsSportIcon ? context.category?.symbolName : nil,
                font: UIFont.monospacedDigitSystemFont(ofSize: 46 * scale, weight: .semibold),
                kern: 2 * scale,
                color: color,
                scale: scale
            )]
        case .dateKorean:
            // "12월 18일" — 둥근 고딕 굵게 (인스타 날짜 스티커 느낌)
            return [textLine(mainText, font: styled(.systemFont(ofSize: 66 * scale, weight: .heavy), design: .rounded), kern: 0, color: color, gapAfter: 0)]
        case .dateEnglishShort:
            // "DEC 18" — 좁고 굵은 대문자
            return [textLine(mainText, font: UIFont.systemFont(ofSize: 92 * scale, weight: .black, width: .condensed), kern: 4 * scale, color: color, gapAfter: 0)]
        case .dateEnglishWeekday:
            // "FRI, DEC 18" — 넓은 자간
            return [textLine(mainText, font: UIFont.systemFont(ofSize: 46 * scale, weight: .semibold), kern: 9 * scale, color: color, gapAfter: 0)]
        case .graphic, .sport:
            return []
        case .fixed, .monthCountKorean, .dayCount, .progress:
            return editorialLines(mainText, isEnglish: preset.group == .english, context: context, color: color, scale: scale)
        }
    }

    /// 한글 · ENGLISH 텍스트 스탬프: 잡지 캡션 · 룩북 느낌.
    /// "// 012" 작은 번호 → 얇은 본문(영어는 이탤릭 · 넓은 자간) → 가는 선 → "2026.12.17 THU · today's cut."
    private static func editorialLines(_ text: String, isEnglish: Bool, context: StampContext, color: UIColor, scale: CGFloat) -> [Line] {
        let caption = textLine(
            StampFormat.caption(countInMonth: context.countInMonth),
            font: UIFont.monospacedSystemFont(ofSize: 24 * scale, weight: .regular),
            kern: 3 * scale,
            color: color.withAlphaComponent(0.8),
            gapAfter: 12 * scale
        )
        let main: Line
        if isEnglish {
            main = textLine(
                text,
                font: styled(.systemFont(ofSize: 74 * scale, weight: .light), italic: true),
                kern: 11 * scale,
                color: color,
                gapAfter: 18 * scale
            )
        } else {
            main = textLine(text, font: .systemFont(ofSize: 60 * scale, weight: .medium), kern: 5 * scale, color: color, gapAfter: 18 * scale)
        }
        let rule = ruleLine(width: 120 * scale, thickness: max(1, 2 * scale), color: color.withAlphaComponent(0.9), gapAfter: 14 * scale)
        let footer = textLine(
            StampFormat.dateLine(context.day) + "  ·  today's cut.",
            font: UIFont.monospacedDigitSystemFont(ofSize: 24 * scale, weight: .regular),
            kern: 2 * scale,
            color: color.withAlphaComponent(0.85),
            gapAfter: 0
        )
        return [caption, main, rule, footer]
    }

    private static func styled(_ font: UIFont, design: UIFontDescriptor.SystemDesign? = nil, italic: Bool = false) -> UIFont {
        var descriptor = font.fontDescriptor
        if let design, let changed = descriptor.withDesign(design) {
            descriptor = changed
        }
        if italic, let changed = descriptor.withSymbolicTraits(descriptor.symbolicTraits.union(.traitItalic)) {
            descriptor = changed
        }
        return UIFont(descriptor: descriptor, size: font.pointSize)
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

    // MARK: - 그림 스티커

    /// 그림 스티커가 들어갈 가장 큰 칸 (1080 기준 픽셀). 비율을 지켜 이 안에 맞춘다.
    static let stickerMaxSize = CGSize(width: 420, height: 300)
    /// 다이컷 테두리 두께 (1080 기준 픽셀)
    static let stickerOutline: CGFloat = 9

    /// 스티커 크기 (테두리 포함, 캔버스 픽셀). 이미지 스티커가 번들에 없으면 nil.
    static func stickerSize(_ source: StickerSource, scale: CGFloat) -> CGSize? {
        guard let aspect = source.aspect, aspect > 0 else { return nil }
        let maxSize = stickerMaxSize
        let height = min(maxSize.height, maxSize.width / aspect)
        return CGSize(width: ceil(height * aspect * scale), height: ceil(height * scale))
    }

    /// 지금 그래픽 컨텍스트의 rect 안에 스티커를 그린다: 그림자 → 다이컷 테두리(tone 색) → 그림.
    /// artScale: 그림을 몇 배 픽셀로 그릴지 (캔버스 1px = 1pt 이면 1, 화면용 미리보기는 기기 배율)
    static func drawSticker(_ source: StickerSource, tone: StampSelection.Tone, in rect: CGRect, scale: CGFloat, outline: Bool = true, artScale: CGFloat = 1) {
        guard let cg = UIGraphicsGetCurrentContext() else { return }
        let border = outline ? max(1, stickerOutline * scale) : 0
        let artRect = rect.insetBy(dx: border, dy: border)
        guard artRect.width > 1, artRect.height > 1, let art = stickerArtImage(source, size: artRect.size, pointScale: artScale) else { return }

        if outline, let mask = art.cgImage {
            let ink = tone == .white ? UIColor.white : UIColor(white: 0.04, alpha: 1)
            cg.saveGState()
            cg.setShadow(offset: CGSize(width: 0, height: 4 * scale), blur: 16 * scale, color: UIColor.black.withAlphaComponent(0.3).cgColor)
            cg.beginTransparencyLayer(auxiliaryInfo: nil)
            // 그림 모양을 둘레 16방향 + 가운데로 찍어 두께가 고른 테두리를 만든다 (벡터 · PNG 모두 같은 방법)
            for step in 0...16 {
                let offset: CGPoint
                if step == 16 {
                    offset = .zero
                } else {
                    let angle = CGFloat(step) * .pi / 8
                    offset = CGPoint(x: cos(angle) * border, y: sin(angle) * border)
                }
                fillSilhouette(mask, in: artRect.offsetBy(dx: offset.x, dy: offset.y), color: ink, cg: cg)
            }
            cg.endTransparencyLayer()
            cg.restoreGState()
        }
        art.draw(in: artRect)
    }

    /// 그림만 (테두리 · 그림자 없이) 투명 이미지로 그린다
    private static func stickerArtImage(_ source: StickerSource, size: CGSize, pointScale: CGFloat) -> UIImage? {
        switch source {
        case .vector(_, let draw):
            return renderTransparent(size, pointScale: pointScale) { context in
                draw(StickerPen(cg: context.cgContext, rect: CGRect(origin: .zero, size: size)))
            }
        case .image(let name):
            guard let image = UIImage(named: name) else { return nil }
            return renderTransparent(size, pointScale: pointScale) { _ in
                image.draw(in: CGRect(origin: .zero, size: size))
            }
        }
    }

    /// 이미지의 알파 모양대로 color 를 칠한다 (UIKit 좌표는 위아래가 뒤집혀 있어 맞춰 준다)
    private static func fillSilhouette(_ mask: CGImage, in rect: CGRect, color: UIColor, cg: CGContext) {
        cg.saveGState()
        cg.translateBy(x: rect.minX, y: rect.maxY)
        cg.scaleBy(x: 1, y: -1)
        let local = CGRect(origin: .zero, size: rect.size)
        cg.clip(to: local, mask: mask)
        cg.setFillColor(color.cgColor)
        cg.fill(local)
        cg.restoreGState()
    }

    /// 편집 화면 타일용 작은 미리보기 (정사각 투명 이미지, 스티커를 가운데에 맞춘다)
    static func stickerThumbnail(_ preset: StampPreset, tone: StampSelection.Tone, side: CGFloat) -> UIImage? {
        let key = "\(preset.id)-\(tone.rawValue)-\(Int(side))" as NSString
        if let cached = thumbnailCache.object(forKey: key) { return cached }
        guard let source = StickerArt.source(for: preset), let aspect = source.aspect else { return nil }
        let canvas = CGSize(width: side, height: side)
        let fit = aspect >= 1
            ? CGSize(width: side, height: side / aspect)
            : CGSize(width: side * aspect, height: side)
        let rect = CGRect(x: (side - fit.width) / 2, y: (side - fit.height) / 2, width: fit.width, height: fit.height)
        // 테두리 두께는 스티커 크기에 비례 (실제 카드에서 300px 높이일 때 9px)
        let scale = fit.height / stickerMaxSize.height
        let image = renderTransparent(canvas, pointScale: 3) { _ in
            drawSticker(source, tone: tone, in: rect, scale: scale, artScale: 3)
        }
        thumbnailCache.setObject(image, forKey: key)
        return image
    }

    private static let thumbnailCache = NSCache<NSString, UIImage>()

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
