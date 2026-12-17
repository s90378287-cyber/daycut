import UIKit

#if DEBUG
/// 자체 점검 (DEBUG 전용) — 그림 스티커 · 날짜 스티커 · 텍스트 스탬프 그림, 앱 테마 계산.
///
/// 픽셀을 직접 읽어 확인한다: 모든 그래픽 · 종목 스티커가 고른 모서리에 그려지고 인스타 위 · 아래 자리를 비우는지,
/// 색이 살아 있는지, 다이컷 테두리가 그림 바깥으로 둘러지고 고른 색(화이트/블랙)인지.
/// 점검 결과 그림(스티커 모음 · 9:16 카드 모음)은 임시 폴더에 PNG 로 남겨 CI 가 screenshots 브랜치에 올린다.
extension DebugSelfTest {
    static func stickerRenderChecks() -> String? {
        let canvas = StampRenderer.referenceSize
        let context = StampContext(day: CutDay(year: 2026, month: 12, day: 18), countInMonth: 7, category: .boxing)
        let topBand = CGRect(x: 0, y: 0, width: 1080, height: 700)
        let bottomBand = CGRect(x: 0, y: 1920 - 700, width: 1080, height: 700)
        let storyTop = CGRect(x: 0, y: 0, width: 1080, height: 150)
        let storyBottom = CGRect(x: 0, y: 1920 - 180, width: 1080, height: 180)

        // 1) 모든 그림 스티커: 고른 모서리 · 위아래 여백 · 색
        let positions = StampSelection.Position.allCases
        for (index, preset) in (StampPreset.graphic + StampPreset.sport).enumerated() {
            let position = positions[index % positions.count]
            let tone: StampSelection.Tone = index.isMultiple(of: 2) ? .white : .black
            let image = StampRenderer.overlayImage(
                StampSelection(presetID: preset.id, tone: tone, position: position), context: context, canvasSize: canvas
            )
            guard let px = SelfTestPixels(image) else { return "\(preset.id): bitmap" }
            let isTop = position == .topLeading || position == .topTrailing
            let isLeading = position == .topLeading || position == .bottomLeading
            let band = isTop ? topBand : bottomBand
            let half = CGRect(x: isLeading ? 0 : 540, y: band.minY, width: 540, height: band.height)
            guard px.maxAlpha(in: half) > 200 else { return "\(preset.id): nothing at \(position.rawValue)" }
            guard px.maxAlpha(in: isTop ? bottomBand : topBand) == 0 else { return "\(preset.id): drawn in the other band" }
            guard px.maxAlpha(in: storyTop) == 0, px.maxAlpha(in: storyBottom) == 0 else { return "\(preset.id): story inset not kept" }
            guard px.containsSaturated(in: half) else { return "\(preset.id): no color" }
        }

        // 2) 다이컷 테두리: 그림보다 넓고, 그 띠가 고른 색이다
        guard let source = StickerArt.source(for: StampPreset.graphic[0]) else { return "battery source" }
        for tone in StampSelection.Tone.allCases {
            let bare = stickerProbe(source, tone: tone, outline: false)
            let cut = stickerProbe(source, tone: tone, outline: true)
            guard let b = SelfTestPixels(bare), let c = SelfTestPixels(cut) else { return "die-cut bitmap" }
            let all = CGRect(x: 0, y: 0, width: 600, height: 400)
            guard let bareRight = b.rightmostOpaqueX(in: all), let cutRight = c.rightmostOpaqueX(in: all),
                  let bareLeft = b.leftmostOpaqueX(in: all), let cutLeft = c.leftmostOpaqueX(in: all)
            else { return "die-cut: nothing drawn" }
            guard cutRight >= bareRight + 6, cutLeft <= bareLeft - 6 else {
                return "die-cut (\(tone.rawValue)) not wider: \(bareLeft)…\(bareRight) vs \(cutLeft)…\(cutRight)"
            }
            let column = (bareRight + cutRight) / 2
            guard let ring = c.firstOpaque(inColumn: column) else { return "die-cut (\(tone.rawValue)) ring missing" }
            let ok = tone == .white
                ? ring.r > 225 && ring.g > 225 && ring.b > 225
                : ring.r < 40 && ring.g < 40 && ring.b < 40
            guard ok else { return "die-cut (\(tone.rawValue)) ring color \(ring.r),\(ring.g),\(ring.b)" }
        }

        // 3) 번들에 없는 이미지 스티커는 그리지 않고 넘어간다 (추후 PNG 스티커 자리)
        guard StickerSource.image(name: "daycut-missing-sticker").aspect == nil,
              StampRenderer.stickerSize(.image(name: "daycut-missing-sticker"), scale: 1) == nil
        else { return "missing image sticker" }

        // 4) 날짜 스티커 · 텍스트 스탬프: 고른 모서리에 있고 캔버스 밖으로 넘치지 않는다
        for preset in StampPreset.dateSport + StampPreset.korean + StampPreset.english {
            for position in [StampSelection.Position.topLeading, .bottomTrailing] {
                let image = StampRenderer.overlayImage(
                    StampSelection(presetID: preset.id, tone: .white, position: position), context: context, canvasSize: canvas
                )
                guard let px = SelfTestPixels(image) else { return "\(preset.id): bitmap" }
                let isTop = position == .topLeading
                guard px.maxAlpha(in: isTop ? topBand : bottomBand) > 200 else { return "\(preset.id): not drawn at \(position.rawValue)" }
                guard px.maxAlpha(in: isTop ? bottomBand : topBand) == 0 else { return "\(preset.id): wrong band" }
                guard px.maxAlpha(in: storyTop) == 0, px.maxAlpha(in: storyBottom) == 0 else { return "\(preset.id): story inset" }
                let all = CGRect(x: 0, y: 0, width: 1080, height: 1920)
                if isTop {
                    guard let right = px.rightmostOpaqueX(in: all), right < 1080 - 30 else { return "\(preset.id): too wide (right edge)" }
                } else {
                    guard let left = px.leftmostOpaqueX(in: all), left > 30 else { return "\(preset.id): too wide (left edge)" }
                }
            }
        }

        // 5) 편집 화면 타일 그림
        for preset in StampPreset.graphic + StampPreset.sport {
            guard let thumb = StampRenderer.stickerThumbnail(preset, tone: .white, side: 64), thumb.size.width == 64 else {
                return "\(preset.id): thumbnail"
            }
        }

        exportStickerSheets(context: context)
        return nil
    }

    /// 600×400 투명 칸 가운데에 스티커 하나 (테두리 있음/없음 비교용).
    /// 테두리가 있으면 칸을 테두리 두께만큼 넓혀 그림 자체는 같은 자리 · 같은 크기로 그린다.
    private static func stickerProbe(_ source: StickerSource, tone: StampSelection.Tone, outline: Bool) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let art = CGRect(x: 70, y: 70, width: 420, height: 260)
        let border = StampRenderer.stickerOutline
        return UIGraphicsImageRenderer(size: CGSize(width: 600, height: 400), format: format).image { _ in
            StampRenderer.drawSticker(
                source, tone: tone,
                in: outline ? art.insetBy(dx: -border, dy: -border) : art,
                scale: 1, outline: outline
            )
        }
    }

    // MARK: - 결과 그림 (CI 가 screenshots 브랜치에 올린다)

    /// 사진 대신 쓰는 단색 그라데이션 바탕 (기록이 아니라 점검용 배경)
    private static func drawProbeBackground(_ rect: CGRect, index: Int) {
        let palettes: [(UIColor, UIColor)] = [
            (UIColor(red: 0.16, green: 0.42, blue: 0.5, alpha: 1), UIColor(red: 0.85, green: 0.55, blue: 0.4, alpha: 1)),
            (UIColor(red: 0.82, green: 0.84, blue: 0.86, alpha: 1), UIColor(red: 0.55, green: 0.6, blue: 0.66, alpha: 1)),
        ]
        let (top, bottom) = palettes[index % palettes.count]
        guard let cg = UIGraphicsGetCurrentContext(),
              let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [top.cgColor, bottom.cgColor] as CFArray, locations: [0, 1])
        else { return }
        cg.saveGState()
        cg.clip(to: rect)
        cg.drawLinearGradient(gradient, start: CGPoint(x: rect.midX, y: rect.minY), end: CGPoint(x: rect.midX, y: rect.maxY), options: [])
        cg.restoreGState()
    }

    /// daycut-stickers.png: 그래픽 · 종목 스티커 모음 (위 화이트 테두리, 아래 블랙 테두리 일부)
    /// daycut-stamp-cards.png: 9:16 카드 위 실제 배치 (텍스트 · 날짜 · 스티커)
    private static func exportStickerSheets(context: StampContext) {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let stickers = StampPreset.graphic + StampPreset.sport
        let blackSamples = Array(StampPreset.graphic.prefix(2) + StampPreset.sport.prefix(2))
        let cell = CGSize(width: 300, height: 260)
        let columns = 4
        let whiteItems: [(StampPreset, StampSelection.Tone)] = stickers.map { ($0, StampSelection.Tone.white) }
        let blackItems: [(StampPreset, StampSelection.Tone)] = blackSamples.map { ($0, StampSelection.Tone.black) }
        let items = whiteItems + blackItems
        let rows = (items.count + columns - 1) / columns
        let sheet = UIGraphicsImageRenderer(size: CGSize(width: cell.width * CGFloat(columns), height: cell.height * CGFloat(rows)), format: format).image { _ in
            for (index, item) in items.enumerated() {
                let origin = CGPoint(x: CGFloat(index % columns) * cell.width, y: CGFloat(index / columns) * cell.height)
                let rect = CGRect(origin: origin, size: cell)
                drawProbeBackground(rect, index: item.1 == .white ? 0 : 1)
                guard let source = StickerArt.source(for: item.0), let aspect = source.aspect else { continue }
                let maxSize = CGSize(width: cell.width - 40, height: cell.height - 50)
                let height = min(maxSize.height, maxSize.width / aspect)
                let size = CGSize(width: height * aspect, height: height)
                StampRenderer.drawSticker(
                    source, tone: item.1,
                    in: CGRect(x: rect.midX - size.width / 2, y: rect.minY + 12, width: size.width, height: size.height),
                    scale: height / StampRenderer.stickerMaxSize.height
                )
                NSAttributedString(string: item.0.id, attributes: [
                    .font: UIFont.monospacedSystemFont(ofSize: 15, weight: .medium),
                    .foregroundColor: UIColor.white,
                ]).draw(at: CGPoint(x: rect.minX + 10, y: rect.maxY - 26))
            }
        }
        write(sheet, name: "daycut-stickers.png")

        let cards: [(String, StampSelection.Position)] = [
            ("en.stillMoving", .bottomLeading), ("ko.todayCut", .bottomLeading), ("date.ko", .topLeading), ("date.enShort", .topTrailing),
            ("date.enWeekday", .bottomTrailing), ("gfx.battery", .topLeading), ("sport.tennis", .bottomTrailing), ("gfx.complete", .bottomLeading),
        ]
        let cardSize = CGSize(width: 270, height: 480)
        let canvas = StampRenderer.referenceSize
        let cardSheet = UIGraphicsImageRenderer(size: CGSize(width: cardSize.width * 4, height: cardSize.height * 2), format: format).image { renderer in
            for (index, card) in cards.enumerated() {
                let origin = CGPoint(x: CGFloat(index % 4) * cardSize.width, y: CGFloat(index / 4) * cardSize.height)
                renderer.cgContext.saveGState()
                renderer.cgContext.translateBy(x: origin.x, y: origin.y)
                renderer.cgContext.scaleBy(x: cardSize.width / canvas.width, y: cardSize.height / canvas.height)
                drawProbeBackground(CGRect(origin: .zero, size: canvas), index: 0)
                StampRenderer.drawStamp(StampSelection(presetID: card.0, tone: .white, position: card.1), context: context, canvasSize: canvas)
                renderer.cgContext.restoreGState()
            }
        }
        write(cardSheet, name: "daycut-stamp-cards.png")
    }

    private static func write(_ image: UIImage, name: String) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try image.pngData()?.write(to: url)
            print("[selftest] wrote \(name)")
        } catch {
            print("[selftest] could not write \(name): \(error)")
        }
    }

    // MARK: - 앱 테마

    static func themeChecks() -> String? {
        guard DCRGB(hex: "#FF7385")?.hex == "#FF7385", DCRGB(hex: "ff7385") == DCRGB(hex: "#FF7385") else { return "hex round trip" }
        guard DCRGB(hex: "#12345") == nil, DCRGB(hex: "zzzzzz") == nil else { return "bad hex accepted" }
        guard AccentPreset.allCases.count >= 5 else { return "preset count" }

        for mode in ThemeMode.allCases {
            for preset in AccentPreset.allCases {
                let theme = AppTheme(mode: mode, accent: .preset(preset))
                let buttonText = theme.onAccent.contrast(with: theme.accentFill)
                guard buttonText >= 4.5 else { return "\(mode.rawValue)/\(preset.rawValue) button text contrast \(buttonText)" }
                let foreground = theme.accentForeground.contrast(with: theme.background)
                guard foreground >= 3 else { return "\(mode.rawValue)/\(preset.rawValue) accent on background \(foreground)" }
                guard theme.textPrimary.contrast(with: theme.background) >= 12 else { return "\(mode.rawValue) text contrast" }
            }
        }
        // 밝은 포인트 → 검은 글자, 어두운 포인트 → 흰 글자
        guard AppTheme.default.onAccent.relativeLuminance < 0.05 else { return "lime should get dark text" }
        let navy = AppTheme(mode: .dark, accent: .custom(DCRGB(0.1, 0.12, 0.38)))
        guard navy.onAccent == .white else { return "navy should get white text" }
        guard navy.accentForeground.contrast(with: navy.background) >= 3 else { return "navy on dark background not lifted" }
        // 라이트 바탕 위 라임은 글자로 쓸 때 진하게 바뀐다
        let lightLime = AppTheme(mode: .light, accent: .preset(.neonLime))
        guard lightLime.accentForeground != lightLime.accentFill else { return "light lime foreground not corrected" }
        guard AppTheme.default.accentForeground == AppTheme.default.accentFill else { return "dark lime foreground changed" }

        // 저장 · 다시 읽기 (점검용 UserDefaults 영역, 끝나면 지운다)
        let suite = "daycut.selftest.theme.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suite) else { return "defaults suite" }
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ThemeStore(defaults: defaults)
        guard store.theme == .default else { return "fresh theme not default" }
        store.setMode(.light)
        store.setAccent(.coralPink)
        guard ThemeStore(defaults: defaults).theme == AppTheme(mode: .light, accent: .preset(.coralPink)) else { return "preset not persisted" }
        let custom = DCRGB(hex: "#3A5BFF")!
        store.setCustomAccent(custom)
        let reopened = ThemeStore(defaults: defaults)
        guard reopened.theme.accent == .custom(custom), reopened.lastCustomAccent == custom else { return "custom accent not persisted" }
        reopened.setAccent(.skyBlue)
        guard ThemeStore(defaults: defaults).lastCustomAccent == custom else { return "last custom color forgotten" }
        reopened.reset()
        guard ThemeStore(defaults: defaults).theme == .default else { return "reset not persisted" }
        return nil
    }
}

extension SelfTestPixels {
    /// 알파가 200 넘는 가장 왼쪽 x (없으면 nil)
    func leftmostOpaqueX(in rect: CGRect) -> Int? {
        let x0 = max(0, Int(rect.minX)), x1 = min(width, Int(rect.maxX))
        let y0 = max(0, Int(rect.minY)), y1 = min(height, Int(rect.maxY))
        guard x0 < x1, y0 < y1 else { return nil }
        for x in x0..<x1 {
            for y in stride(from: y0, to: y1, by: 2) where pixel(x, y).a > 200 {
                return x
            }
        }
        return nil
    }

    /// 위에서부터 그 세로줄의 첫 불투명 픽셀
    func firstOpaque(inColumn x: Int) -> Pixel? {
        for y in 0..<height {
            let p = pixel(x, y)
            if p.a > 200 { return p }
        }
        return nil
    }

    /// 채도가 있는 불투명 픽셀이 있는지 (흰 · 검정 · 회색만 있으면 false)
    func containsSaturated(in rect: CGRect) -> Bool {
        let x0 = max(0, Int(rect.minX)), x1 = min(width, Int(rect.maxX))
        let y0 = max(0, Int(rect.minY)), y1 = min(height, Int(rect.maxY))
        guard x0 < x1, y0 < y1 else { return false }
        for y in stride(from: y0, to: y1, by: 3) {
            for x in stride(from: x0, to: x1, by: 3) {
                let p = pixel(x, y)
                if p.a > 200 && max(p.r, p.g, p.b) - min(p.r, p.g, p.b) > 90 { return true }
            }
        }
        return false
    }
}
#endif
