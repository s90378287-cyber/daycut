import UIKit

/// 스탬프 그리기. 편집 화면 미리보기 · 9:16 사진 카드 · 9:16 영상(오버레이)이 모두 이 함수로 그려
/// 어디서 보든 같은 모양이 나온다.
///
/// 크기는 1080×1920 캔버스 기준 픽셀로 정하고, 다른 크기에서는 가로 비율로 줄이거나 늘린다.
/// 인스타 스토리 위 · 아래 UI(프로필 · 답장 칸)에 가리지 않도록 모서리 위치는 위 · 아래 여백을 넉넉히 둔다.
///
/// 여러 스탬프는 배열 순서대로 그린다 (앞이 아래 · 뒤가 위). 스탬프 하나는 먼저 투명한 조각 이미지
/// (`piece`, 그림자 여백 포함)로 그리고, 그 조각을 중심(x · y 비율) · 크기 · 회전대로 얹는다.
/// 편집 화면도 같은 조각 이미지를 같은 방식으로 얹어서, 보이는 그대로 저장된다.
enum StampRenderer {
    static let referenceSize = CGSize(width: 1080, height: 1920)

    struct Insets {
        static let side: CGFloat = 72
        static let top: CGFloat = 170
        static let bottom: CGFloat = 250
    }

    // MARK: - 투명 오버레이 이미지

    /// 캔버스 크기의 투명 이미지에 스탬프들만 그린다 (미리보기 · 영상 오버레이용)
    static func overlayImage(_ stamps: [StampSelection], context: StampContext, canvasSize: CGSize) -> UIImage {
        renderTransparent(canvasSize) { _ in
            drawStamps(stamps, context: context, canvasSize: canvasSize)
        }
    }

    /// 스탬프 1개짜리 오버레이
    static func overlayImage(_ selection: StampSelection, context: StampContext, canvasSize: CGSize) -> UIImage {
        overlayImage([selection], context: context, canvasSize: canvasSize)
    }

    /// 내보내기용 9:16 영상 카드 오버레이: 스탬프들 + (켜져 있으면) 워터마크. 그릴 것이 없으면 nil.
    /// 편집 화면 · 상세 미리보기는 워터마크 없는 `overlayImage` 를 쓴다.
    /// 프레임 스탬프에는 DAYCUT 표기가 들어 있어, 프레임을 붙인 컷에는 기본 워터마크를 얹지 않는다 (`showsDefaultWatermark`).
    static func exportOverlayImage(
        _ stamps: [StampSelection], context: StampContext, watermark: Bool, canvasSize: CGSize
    ) -> UIImage? {
        let watermark = watermark && showsDefaultWatermark(stamps)
        guard !stamps.isEmpty || watermark else { return nil }
        return renderTransparent(canvasSize) { _ in
            drawStamps(stamps, context: context, canvasSize: canvasSize)
            if watermark {
                drawWatermark(canvasSize: canvasSize)
            }
        }
    }

    /// 월간 영상 컷 오버레이: 그 컷에 붙였던 스탬프들 + (켜져 있으면) 워터마크. 9:16 영상 카드와 같은 그림이다.
    /// 날짜는 따로 얹지 않는다 — 편집 화면에서 붙인 날짜 스탬프(새 컷은 `date.only` 로 시작)가 그대로 나온다.
    static func recapOverlayImage(
        _ stamps: [StampSelection], context: StampContext, watermark: Bool = false, canvasSize: CGSize
    ) -> UIImage? {
        exportOverlayImage(stamps, context: context, watermark: watermark, canvasSize: canvasSize)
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

    /// 지금 열려 있는 UIKit 그래픽 컨텍스트(캔버스 크기)에 스탬프들을 배열 순서대로 그린다 (뒤가 위).
    /// 프레임 스탬프(화면 전체)는 순서와 상관없이 맨 아래에 먼저 그린다 (편집 캔버스와 같은 겹 순서).
    static func drawStamps(_ stamps: [StampSelection], context: StampContext, canvasSize: CGSize) {
        for stamp in stamps where isFrame(stamp) {
            drawStamp(stamp, context: context, canvasSize: canvasSize)
        }
        for stamp in stamps where !isFrame(stamp) {
            drawStamp(stamp, context: context, canvasSize: canvasSize)
        }
    }

    /// 지금 열려 있는 UIKit 그래픽 컨텍스트(캔버스 크기)에 스탬프 하나를 그린다 (중심 · 크기 · 회전 반영).
    /// 프레임 스탬프는 위치 · 크기 · 회전 없이 화면 전체에 그린다.
    static func drawStamp(_ selection: StampSelection, context: StampContext, canvasSize: CGSize) {
        if let frame = StampFrame(presetID: selection.presetID) {
            drawFrame(frame, ink: selection.ink, context: context, canvasSize: canvasSize)
            return
        }
        let canvasScale = canvasSize.width / referenceSize.width
        // 조각은 2배 이상 촘촘히 그린다 (자유 위치의 소수점 자리 · 회전 · 키운 스탬프도 글자가 흐리지 않게)
        let pixelScale = max(2, ceil(CGFloat(selection.scale) * 2))
        guard let rendered = piece(for: selection, context: context, canvasScale: canvasScale, pixelScale: pixelScale),
              let cg = UIGraphicsGetCurrentContext() else { return }
        let center = stampCenter(of: selection, blockSize: rendered.blockSize, canvasSize: canvasSize)
        cg.saveGState()
        cg.interpolationQuality = .high
        cg.translateBy(x: center.x, y: center.y)
        cg.rotate(by: CGFloat(selection.rotation))
        cg.scaleBy(x: CGFloat(selection.scale), y: CGFloat(selection.scale))
        rendered.image.draw(in: CGRect(
            x: -rendered.image.size.width / 2,
            y: -rendered.image.size.height / 2,
            width: rendered.image.size.width,
            height: rendered.image.size.height
        ))
        cg.restoreGState()
    }

    // MARK: - 조각 (스탬프 하나의 투명 이미지)

    /// 스탬프 하나를 그린 투명 이미지. 이미지 크기 = 스탬프(block) + 사방 그림자 여백 (같은 중심).
    struct Piece {
        var image: UIImage
        /// 그림자 여백을 뺀 스탬프 크기 (캔버스 좌표, 크기 배율 적용 전)
        var blockSize: CGSize
        var padding: CGFloat
    }

    /// 그림자가 잘리지 않게 조각 사방에 두는 여백 (1080 캔버스 기준)
    static let piecePadding: CGFloat = 48

    /// - Parameters:
    ///   - canvasScale: 캔버스 가로 / 1080
    ///   - pixelScale: 조각 이미지의 픽셀 배율 (화면 미리보기는 화면 배율, 저장은 크기 배율)
    static func piece(for selection: StampSelection, context: StampContext, canvasScale: CGFloat, pixelScale: CGFloat) -> Piece? {
        guard let stamp = block(for: selection, context: context, scale: canvasScale),
              stamp.size.width > 0, stamp.size.height > 0 else { return nil }
        let padding = ceil(piecePadding * canvasScale)
        let size = CGSize(width: stamp.size.width + padding * 2, height: stamp.size.height + padding * 2)
        let format = UIGraphicsImageRendererFormat()
        format.scale = pixelScale
        format.opaque = false
        format.preferredRange = .standard
        let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            stamp.draw(CGPoint(x: padding, y: padding))
        }
        return Piece(image: image, blockSize: stamp.size, padding: padding)
    }

    /// 스탬프 중심 (캔버스 좌표). 자유 위치(x · y 비율)가 있으면 그것, 없으면 예전 모서리 자리
    /// (모서리 여백 안쪽에 크기 배율을 반영한 스탬프가 붙는 자리 — 배율 1 이면 예전과 같다).
    static func stampCenter(of selection: StampSelection, blockSize: CGSize, canvasSize: CGSize) -> CGPoint {
        if let x = selection.x, let y = selection.y {
            return CGPoint(x: CGFloat(x) * canvasSize.width, y: CGFloat(y) * canvasSize.height)
        }
        return cornerCenter(selection.position, scaledSize: CGSize(
            width: blockSize.width * CGFloat(selection.scale),
            height: blockSize.height * CGFloat(selection.scale)
        ), canvasSize: canvasSize)
    }

    static func cornerCenter(_ position: StampSelection.Position, scaledSize: CGSize, canvasSize: CGSize) -> CGPoint {
        let canvasScale = canvasSize.width / referenceSize.width
        return CGPoint(
            x: position.isLeading
                ? Insets.side * canvasScale + scaledSize.width / 2
                : canvasSize.width - Insets.side * canvasScale - scaledSize.width / 2,
            y: position.isTop
                ? Insets.top * canvasScale + scaledSize.height / 2
                : canvasSize.height - Insets.bottom * canvasScale - scaledSize.height / 2
        )
    }

    /// 스탬프 중심을 0~1 비율로 (모서리 위치 스탬프를 편집기에서 자유 위치로 바꿀 때 쓴다)
    static func normalizedCenter(of selection: StampSelection, context: StampContext) -> CGPoint? {
        if let x = selection.x, let y = selection.y { return CGPoint(x: x, y: y) }
        guard let stamp = block(for: selection, context: context, scale: 1) else { return nil }
        let center = stampCenter(of: selection, blockSize: stamp.size, canvasSize: referenceSize)
        return CGPoint(x: center.x / referenceSize.width, y: center.y / referenceSize.height)
    }

    /// 모서리 빠른 위치의 중심 비율 (지금 크기 배율 반영)
    static func normalizedCornerCenter(_ position: StampSelection.Position, for selection: StampSelection, context: StampContext) -> CGPoint? {
        var corner = selection
        corner.position = position
        corner.x = nil
        corner.y = nil
        return normalizedCenter(of: corner, context: context)
    }

    /// 스탬프 한 덩어리 (크기 + 왼쪽 위 기준으로 그리기). 글자 줄은 위치(왼쪽/오른쪽)에 맞춰 정렬한다.
    struct Block {
        var size: CGSize
        var draw: (CGPoint) -> Void
    }

    static func block(for selection: StampSelection, context: StampContext, scale: CGFloat) -> Block? {
        // 프레임 스탬프는 조각이 아니라 화면 전체 그림 (`drawFrame`)
        guard let preset = StampPreset.preset(id: selection.presetID), preset.frame == nil else { return nil }
        let ink = selection.ink
        if let artwork = StickerArtwork.artwork(for: preset, context: context, ink: ink) {
            guard let size = artwork.displaySize(scale: scale) else { return nil }
            return Block(size: size) { origin in
                drawArtwork(artwork, in: CGRect(origin: origin, size: size), ink: ink, shadowScale: scale)
            }
        }

        let isLeading = selection.position.isLeading
        // 한글 · ENGLISH 스탬프는 직접 쓴 문구가 있으면 그 문구로 (캔버스 · 내보내기 모두 이 함수)
        let mainText = preset.text(for: context, custom: selection.customText)
        let lines = layoutLines(preset: preset, mainText: mainText, context: context, color: ink.uiColor, scale: scale)
        // 그릴 줄이 없으면(운동 기록 스탬프에 값이 없을 때) 조각도 없다 — 0×0 조각을 돌려주지 않는다
        guard !lines.isEmpty else { return nil }
        let blockWidth = lines.map(\.size.width).max() ?? 0
        let blockHeight = lines.reduce(0) { $0 + $1.size.height + $1.gapAfter }
        return Block(size: CGSize(width: blockWidth, height: blockHeight)) { origin in
            guard let cg = UIGraphicsGetCurrentContext() else { return }
            cg.saveGState()
            applyShadow(cg, ink: ink, scale: scale)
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
        thumbnail(for: preset, context: context, ink: StampInk(tone), height: height)
    }

    static func thumbnail(for preset: StampPreset, context: StampContext, ink: StampInk, height: CGFloat) -> UIImage? {
        guard let artwork = StickerArtwork.artwork(for: preset, context: context, ink: ink),
              let full = artwork.displaySize(scale: 1), full.height > 0 else { return nil }
        let size = CGSize(width: ceil(full.width * height / full.height), height: height)
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = false
        format.preferredRange = .standard
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            drawArtwork(artwork, in: CGRect(origin: .zero, size: size), ink: ink, shadowScale: 0)
        }
    }

    /// 편집기 칩에 쓰는 글자 스탬프 작은 그림 (실제 캔버스와 같은 양식을 height 포인트 높이로)
    static func blockThumbnail(for preset: StampPreset, context: StampContext, tone: StampSelection.Tone, height: CGFloat) -> UIImage? {
        blockThumbnail(for: preset, context: context, ink: StampInk(tone), height: height)
    }

    static func blockThumbnail(for preset: StampPreset, context: StampContext, ink: StampInk, height: CGFloat) -> UIImage? {
        var selection = StampSelection(presetID: preset.id, tone: .white, position: .topLeading)
        selection.ink = ink
        guard height > 0, let base = block(for: selection, context: context, scale: 1), base.size.height > 0,
              let fitted = block(for: selection, context: context, scale: height / base.size.height),
              fitted.size.width > 0, fitted.size.height > 0 else { return nil }
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = false
        format.preferredRange = .standard
        let size = CGSize(width: ceil(fitted.size.width), height: ceil(fitted.size.height))
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            fitted.draw(.zero)
        }
    }

    /// 스티커를 rect 에 맞춰 그린다. 벡터는 다이컷 테두리 → 그림 순서로 한 겹(투명 레이어)에 그리고 그림자를 준다.
    /// shadowScale 이 0 이면 그림자를 주지 않는다 (칩 썸네일).
    static func drawArtwork(_ artwork: StickerArtwork, in rect: CGRect, ink: StampInk, shadowScale: CGFloat) {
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
                // 다이컷 테두리 = 고른 색 (화이트 → 흰 테두리, 블랙 → 거의 검은 테두리)
                drawDieCut(art, color: ink == StampInk(.black) ? UIColor(white: 0.07, alpha: 1) : ink.uiColor, in: cg)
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

    // MARK: - 줄 구성

    /// 스탬프 한 줄 (글자, 구분선, 아이콘+글자). 운동 기록 스탬프(`StampRenderer+Metrics.swift`)도 쓴다.
    struct Line {
        var size: CGSize
        var gapAfter: CGFloat
        var draw: (CGRect) -> Void
    }

    private static func layoutLines(preset: StampPreset, mainText: String, context: StampContext, color: UIColor, scale: CGFloat) -> [Line] {
        switch preset.group {
        case .dateSport:
            // 날짜 + 종목은 큰 종목 아이콘 배지 + 두 줄(종목 이름 · 날짜)로, 날짜만은 한 줄로 그려
            // 같은 날짜 글자라도 한눈에 다른 양식으로 보이게 한다
            if preset.showsSportIcon {
                return [sportDateBadgeLine(dateText: mainText, category: context.category, color: color, scale: scale)]
            }
            return [iconTextLine(
                text: mainText,
                symbolName: nil,
                font: UIFont.monospacedDigitSystemFont(ofSize: 46 * scale, weight: .semibold),
                kern: 2 * scale,
                color: color,
                scale: scale
            )]
        case .frame:
            return []
        case .metrics:
            guard let style = preset.metricsStyle else { return [] }
            return metricsLines(style: style, context: context, color: color, scale: scale)
        case .memo:
            guard let style = preset.memoStyle else { return [] }
            return memoLines(style: style, context: context, color: color, scale: scale)
        case .korean, .english, .sticker, .sport:
            return typographyLines(preset: preset, mainText: mainText, context: context, color: color, scale: scale)
        }
    }

    /// 글자 스탬프: 작은 캡션(`// 012` · `today's cut`) → 얇은 본문(넓은 자간 · 이탤릭 · 모노) → 작은 날짜.
    /// 잡지 캡션 · 미니멀 룩북처럼 절제된 느낌.
    private static func typographyLines(preset: StampPreset, mainText: String, context: StampContext, color: UIColor, scale: CGFloat) -> [Line] {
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

    static func textLine(_ string: String, font: UIFont, kern: CGFloat, color: UIColor, gapAfter: CGFloat) -> Line {
        let text = NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color, .kern: kern])
        let size = text.size()
        return Line(size: CGSize(width: ceil(size.width), height: ceil(size.height)), gapAfter: gapAfter) { rect in
            text.draw(at: rect.origin)
        }
    }

    static func ruleLine(width: CGFloat, thickness: CGFloat, color: UIColor, gapAfter: CGFloat) -> Line {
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

    /// 날짜 + 종목 스탬프: [둥근 사각 테두리 안 큰 종목 아이콘] + 오른쪽 두 줄 (`TENNIS` / `2026.12.17 THU`).
    /// 종목을 고르지 않은 기록은 기타(`MOVE`) 아이콘 · 이름으로 그린다.
    private static func sportDateBadgeLine(dateText: String, category: WorkoutCategory?, color: UIColor, scale: CGFloat) -> Line {
        let sport = category ?? .other
        let nameKern = 5 * scale
        let dateKern = 2 * scale
        let name = NSAttributedString(string: sport.englishTitle, attributes: [
            .font: UIFont.systemFont(ofSize: 44 * scale, weight: .heavy),
            .foregroundColor: color,
            .kern: nameKern,
        ])
        let date = NSAttributedString(string: dateText, attributes: [
            .font: UIFont.monospacedDigitSystemFont(ofSize: 30 * scale, weight: .medium),
            .foregroundColor: color.withAlphaComponent(0.9),
            .kern: dateKern,
        ])
        let nameSize = name.size()
        let dateSize = date.size()
        let lineGap = 4 * scale
        let box = ceil(nameSize.height + lineGap + dateSize.height)
        let stroke = 3 * scale
        let gap = 20 * scale
        let icon = UIImage(
            systemName: sport.symbolName,
            withConfiguration: UIImage.SymbolConfiguration(pointSize: box * 0.46, weight: .semibold)
        )?.withTintColor(color, renderingMode: .alwaysOriginal)
        // 마지막 글자 뒤 자간은 폭에서 뺀다
        let textWidth = max(nameSize.width - nameKern, dateSize.width - dateKern)
        let size = CGSize(width: ceil(box + gap + textWidth), height: box)
        return Line(size: size, gapAfter: 0) { rect in
            let badge = CGRect(x: rect.minX, y: rect.minY, width: box, height: box)
            color.setStroke()
            let outline = UIBezierPath(roundedRect: badge.insetBy(dx: stroke / 2, dy: stroke / 2), cornerRadius: box * 0.24)
            outline.lineWidth = stroke
            outline.stroke()
            if let icon, icon.size.width > 0, icon.size.height > 0 {
                let limit = box * 0.62
                let fit = min(limit / icon.size.width, limit / icon.size.height)
                let iconSize = CGSize(width: icon.size.width * fit, height: icon.size.height * fit)
                icon.draw(in: CGRect(
                    x: badge.midX - iconSize.width / 2,
                    y: badge.midY - iconSize.height / 2,
                    width: iconSize.width,
                    height: iconSize.height
                ))
            }
            let textX = badge.maxX + gap
            name.draw(at: CGPoint(x: textX, y: rect.minY))
            date.draw(at: CGPoint(x: textX, y: rect.minY + nameSize.height + lineGap))
        }
    }

    // MARK: - 색 · 그림자

    static func textColor(_ tone: StampSelection.Tone) -> UIColor {
        StampInk(tone).uiColor
    }

    /// 밝은 사진 위 밝은 글자 · 어두운 사진 위 어두운 글자도 읽히도록 옅은 그림자를 준다
    /// (밝은 색 → 어두운 그림자, 어두운 색 → 밝은 그림자)
    private static func applyShadow(_ cg: CGContext, ink: StampInk, scale: CGFloat) {
        if ink.isLight {
            cg.setShadow(offset: .zero, blur: 14 * scale, color: UIColor.black.withAlphaComponent(0.35).cgColor)
        } else {
            cg.setShadow(offset: .zero, blur: 12 * scale, color: UIColor.white.withAlphaComponent(0.3).cgColor)
        }
    }
}

extension StampInk {
    var uiColor: UIColor {
        UIColor(red: CGFloat(red) / 255, green: CGFloat(green) / 255, blue: CGFloat(blue) / 255, alpha: 1)
    }
}
