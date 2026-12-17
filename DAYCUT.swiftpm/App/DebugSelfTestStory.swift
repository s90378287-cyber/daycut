import AVFoundation
import UIKit

#if DEBUG
/// 자체 점검 (DEBUG 전용) — 스탬프 그림 · 9:16 카드 · 월간 결산 영상.
///
/// 픽셀을 직접 읽어 확인한다: 스탬프가 고른 모서리에 그려졌는지, 가로 사진 · 회전된 영상이
/// 9:16 캔버스를 검은 띠 없이 꽉 채우는지, 영상 위 오버레이가 뒤집히지 않고 아래쪽에 나오는지.
/// 점검용 그림 · 영상은 코드로 만든 단색이고 임시 폴더에서만 쓰고 지운다.
extension DebugSelfTest {
    /// 점검용 단색 (청록). 사진 · 영상 어디서든 '검정도 흰색도 아닌' 색으로 알아본다.
    private static let probeColor = UIColor(red: 0.1, green: 0.6, blue: 0.7, alpha: 1)
    private static let probeDay = CutDay(year: 2026, month: 12, day: 17)
    private static let canvas = StampRenderer.referenceSize

    private static func isProbeColor(_ p: SelfTestPixels.Pixel) -> Bool {
        p.r < 90 && p.g > 110 && p.b > 130
    }

    // MARK: - 스탬프 그림

    static func stampRenderChecks() -> String? {
        let context = StampContext(day: probeDay, countInMonth: 3, category: .tennis)
        let topBand = CGRect(x: 0, y: 0, width: 1080, height: 700)
        let bottomBand = CGRect(x: 0, y: 1920 - 700, width: 1080, height: 700)
        let leftHalf: (CGRect) -> CGRect = { CGRect(x: 0, y: $0.minY, width: 540, height: $0.height) }
        let rightHalf: (CGRect) -> CGRect = { CGRect(x: 540, y: $0.minY, width: 540, height: $0.height) }

        // 1) 왼쪽 아래 · 화이트
        let bottomLeading = StampRenderer.overlayImage(
            StampSelection(presetID: "en.noZeroDay", tone: .white, position: .bottomLeading), context: context, canvasSize: canvas
        )
        guard let p1 = SelfTestPixels(bottomLeading) else { return "bitmap" }
        guard p1.width == 1080, p1.height == 1920 else { return "overlay size \(p1.width)x\(p1.height)" }
        guard p1.maxAlpha(in: leftHalf(bottomBand)) > 200 else { return "bottomLeading: nothing at bottom-left" }
        guard p1.maxAlpha(in: topBand) == 0 else { return "bottomLeading: drawn in top band" }
        // 인스타 스토리 아래 UI 자리(아래 180px)는 비운다
        guard p1.maxAlpha(in: CGRect(x: 0, y: 1920 - 180, width: 1080, height: 180)) == 0 else { return "bottom inset not kept" }
        guard p1.containsNearWhite(in: leftHalf(bottomBand)) else { return "white stamp is not white" }

        // 2) 오른쪽 위 · 블랙 (한글)
        let topTrailing = StampRenderer.overlayImage(
            StampSelection(presetID: "ko.monthCount", tone: .black, position: .topTrailing), context: context, canvasSize: canvas
        )
        guard let p2 = SelfTestPixels(topTrailing) else { return "bitmap 2" }
        guard p2.maxAlpha(in: rightHalf(topBand)) > 200 else { return "topTrailing: nothing at top-right" }
        guard p2.maxAlpha(in: bottomBand) == 0 else { return "topTrailing: drawn in bottom band" }
        guard p2.containsOpaqueDark(in: rightHalf(topBand)) else { return "black stamp is not black" }

        // 3) 날짜 · 종목 (아이콘 포함) 왼쪽 위
        let dateSport = StampRenderer.overlayImage(
            StampSelection(presetID: "date.sport", tone: .white, position: .topLeading), context: context, canvasSize: canvas
        )
        guard let p3 = SelfTestPixels(dateSport), p3.maxAlpha(in: leftHalf(topBand)) > 200 else { return "date.sport not drawn" }

        // 3-1) 날짜만 (종목이 있어도 아이콘 없이) 왼쪽 위 — 같은 글자라 아이콘 폭만큼 짧아야 한다
        let dateOnly = StampRenderer.overlayImage(
            StampSelection(presetID: "date.only", tone: .white, position: .topLeading), context: context, canvasSize: canvas
        )
        guard let p3b = SelfTestPixels(dateOnly), p3b.maxAlpha(in: leftHalf(topBand)) > 200 else { return "date.only not drawn" }
        guard p3b.maxAlpha(in: bottomBand) == 0 else { return "date.only: drawn in bottom band" }
        guard let sportRight = p3.rightmostOpaqueX(in: topBand), let onlyRight = p3b.rightmostOpaqueX(in: topBand),
              onlyRight + 20 < sportRight else {
            return "date.only should be narrower than date.sport (no icon)"
        }

        // 4) 미리보기 크기(540×960)에서도 같은 자리에 그린다
        let small = StampRenderer.overlayImage(
            StampSelection(presetID: "en.done", tone: .white, position: .bottomTrailing), context: context,
            canvasSize: CGSize(width: 540, height: 960)
        )
        guard let p4 = SelfTestPixels(small), p4.width == 540 else { return "preview overlay size" }
        guard p4.maxAlpha(in: CGRect(x: 270, y: 960 - 350, width: 270, height: 350)) > 200 else { return "preview overlay not bottom-right" }
        guard p4.maxAlpha(in: CGRect(x: 0, y: 0, width: 540, height: 350)) == 0 else { return "preview overlay in top band" }
        return nil
    }

    // MARK: - 그래픽 · 종목 · 날짜 스티커

    static func stickerRenderChecks() -> String? {
        let context = StampContext(day: probeDay, countInMonth: 3, category: .tennis)
        let stickers = StampPreset.all.filter(\.isSticker)
        guard stickers.count >= 9 + 12 + 3 else { return "only \(stickers.count) stickers" }
        let positions = StampSelection.Position.allCases
        let saturated: (SelfTestPixels.Pixel) -> Bool = { p in
            p.a > 240 && max(p.r, p.g, p.b) - min(p.r, p.g, p.b) > 100
        }
        // 종목 스티커는 채도를 낮춘 팔레트(세이지 · 로즈 · 모브 …)라서 기준을 낮춘다 (회색 · 흑백만 걸러 낸다)
        let mutedAccent: (SelfTestPixels.Pixel) -> Bool = { p in
            p.a > 240 && max(p.r, p.g, p.b) - min(p.r, p.g, p.b) > 60
        }

        // 종목 스티커: 그림 안에 글자 없음 · 원형 배지 없이 오프화이트 다이컷 테두리
        for category in WorkoutCategory.allCases {
            let art = StickerLibrary.sport(category)
            for element in art.elements {
                if case .text = element { return "sp.\(category.rawValue): text inside the sticker" }
            }
            guard art.elements.count >= 4 else { return "sp.\(category.rawValue): too few shapes" }
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            art.whiteOutline.getRed(&r, green: &g, blue: &b, alpha: &a)
            guard art.outline > 0, abs(r - 250 / 255) < 0.01, abs(g - 249 / 255) < 0.01, abs(b - 246 / 255) < 0.01 else {
                return "sp.\(category.rawValue): outline is not off-white #FAF9F6"
            }
        }

        for (index, preset) in stickers.enumerated() {
            let position = positions[index % positions.count]
            let tone: StampSelection.Tone = index.isMultiple(of: 2) ? .white : .black
            let image = StampRenderer.overlayImage(
                StampSelection(presetID: preset.id, tone: tone, position: position), context: context, canvasSize: canvas
            )
            guard let p = SelfTestPixels(image) else { return "\(preset.id): bitmap" }
            let isTop = position == .topLeading || position == .topTrailing
            let isLeading = position == .topLeading || position == .bottomLeading
            let corner = CGRect(x: isLeading ? 0 : 540, y: isTop ? 0 : 1920 - 700, width: 540, height: 700)
            guard p.maxAlpha(in: corner) > 200 else { return "\(preset.id): nothing at \(position.rawValue)" }
            let otherBand = CGRect(x: 0, y: isTop ? 1920 - 700 : 0, width: 1080, height: 700)
            guard p.maxAlpha(in: otherBand) == 0 else { return "\(preset.id): drawn in the opposite band" }
            let otherSide = CGRect(x: isLeading ? 700 : 0, y: 0, width: 380, height: 1920)
            guard p.maxAlpha(in: otherSide) == 0 else { return "\(preset.id): drawn on the opposite side" }
            guard p.maxAlpha(in: CGRect(x: 0, y: 1920 - 180, width: 1080, height: 180)) == 0 else { return "\(preset.id): bottom inset" }
            // 다이컷 테두리 · 알약 바탕이 고른 색(화이트/블랙)으로 나온다
            if tone == .white {
                guard p.containsNearWhite(in: corner) else { return "\(preset.id): no white outline" }
            } else {
                guard p.containsOpaqueDark(in: corner) else { return "\(preset.id): no black outline" }
            }
            // 그래픽 · 종목 스티커는 단색 아이콘이 아니라 컬러 포인트가 있다
            if preset.group == .sticker {
                guard p.contains(in: corner, where: saturated) else { return "\(preset.id): no color accent" }
            } else if preset.group == .sport {
                guard p.contains(in: corner, where: mutedAccent) else { return "\(preset.id): no color accent" }
            }
        }

        // 대표 색 확인 (라임 배터리 · 핑크 하트 · 라임 테니스공 #D4EC47 · 아쿠아 고글 #78C6E7
        //              · 레드 글러브 #B83B3B · 테라코타 탁구 패들 #D95D4C · 세이지 필라테스 매트 #7FB3A8)
        let colorChecks: [(String, String, (SelfTestPixels.Pixel) -> Bool)] = [
            ("st.battery", "lime", { $0.a > 240 && $0.g > 220 && $0.r > 150 && $0.b < 120 }),
            ("st.pixelHeart", "pink", { $0.a > 240 && $0.r > 220 && $0.g < 120 && $0.b > 90 }),
            ("sp.tennis", "lime ball", { $0.a > 240 && $0.g > 220 && $0.r > 150 && $0.b < 120 }),
            ("sp.swimming", "aqua goggles", { $0.a > 240 && $0.r < 150 && $0.g > 170 && $0.b > 210 }),
            ("sp.boxing", "red glove", { $0.a > 240 && $0.r > 160 && $0.g < 90 && $0.b < 90 }),
            ("sp.tableTennis", "terracotta paddle", { $0.a > 240 && $0.r > 200 && $0.g > 70 && $0.g < 120 && $0.b < 100 }),
            ("sp.pilates", "sage mat", { $0.a > 240 && $0.r > 105 && $0.r < 150 && $0.g > 160 && $0.b > 145 && $0.b < 190 }),
        ]
        for (id, name, test) in colorChecks {
            let image = StampRenderer.overlayImage(
                StampSelection(presetID: id, tone: .white, position: .topLeading), context: context, canvasSize: canvas
            )
            guard let p = SelfTestPixels(image), p.contains(in: CGRect(x: 0, y: 0, width: 540, height: 700), where: test) else {
                return "\(id): no \(name) pixels"
            }
        }

        // 벡터라 캔버스가 2배면 스티커도 2배 (흐릿하게 늘리지 않는다)
        let wideCanvas = CGSize(width: 2160, height: 3840)
        guard let one = SelfTestPixels(StampRenderer.overlayImage(
            StampSelection(presetID: "st.heartRate", tone: .white, position: .topLeading), context: context, canvasSize: canvas)),
            let two = SelfTestPixels(StampRenderer.overlayImage(
            StampSelection(presetID: "st.heartRate", tone: .white, position: .topLeading), context: context, canvasSize: wideCanvas)),
            let right1 = one.rightmostOpaqueX(in: CGRect(x: 0, y: 0, width: 1080, height: 700)),
            let right2 = two.rightmostOpaqueX(in: CGRect(x: 0, y: 0, width: 2160, height: 1400)),
            abs(Double(right2) - Double(right1) * 2) < 12
        else { return "sticker does not scale with the canvas" }

        // 편집기 칩 그림 · 글자 스탬프는 그림 없음 · 없는 이미지 스티커는 그리지 않음
        guard let battery = StampPreset.preset(id: "st.battery"),
              let thumb = StampRenderer.thumbnail(for: battery, context: context, tone: .white, height: 60),
              abs(thumb.size.height - 60) < 0.5, thumb.size.width > 60
        else { return "thumbnail" }
        guard let done = StampPreset.preset(id: "en.done"),
              StampRenderer.thumbnail(for: done, context: context, tone: .white, height: 60) == nil
        else { return "text stamp should have no thumbnail" }
        guard StickerArtwork.image(name: "daycut.selftest.missing", displayHeight: 200).displaySize(scale: 1) == nil else {
            return "missing image sticker should have no size"
        }

        exportSheets(context: context)
        return nil
    }

    /// 스티커 · 글자 스탬프 모음을 1080×1920 PNG 로 남긴다 (CI 가 DAYCUT_EXPORT_DIR 를 줄 때만).
    /// screenshots 브랜치에서 원본 크기로 선명한지 눈으로 확인하는 용도.
    private static func exportSheets(context: StampContext) {
        guard let dir = ProcessInfo.processInfo.environment["DAYCUT_EXPORT_DIR"], !dir.isEmpty else { return }
        let sheets: [(String, [StampPreset], Int, CGFloat)] = [
            ("sheet-1-graphic", StampPreset.stickers + StampPreset.dateSport.filter(\.isSticker), 3, 0.8),
            ("sheet-2-sport", StampPreset.sports, 3, 0.8),
            ("sheet-3-text", (StampPreset.korean + StampPreset.english + StampPreset.dateSport.filter { !$0.isSticker }).filter(\.listed), 2, 0.6),
        ]
        for (name, presets, columns, scale) in sheets {
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            format.opaque = true
            let image = UIGraphicsImageRenderer(size: canvas, format: format).image { ctx in
                let colors = [UIColor(red: 0.28, green: 0.33, blue: 0.4, alpha: 1).cgColor, UIColor(red: 0.62, green: 0.6, blue: 0.56, alpha: 1).cgColor]
                if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0, 1]) {
                    ctx.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: canvas.height), options: [])
                }
                let cellWidth = (canvas.width - 80) / CGFloat(columns)
                var y: CGFloat = 60
                var rowHeight: CGFloat = 0
                for (index, preset) in presets.enumerated() {
                    let column = index % columns
                    if column == 0, index > 0 {
                        y += rowHeight + 44
                        rowHeight = 0
                    }
                    let tone: StampSelection.Tone = (index / columns + column).isMultiple(of: 2) ? .white : .black
                    let selection = StampSelection(presetID: preset.id, tone: tone, position: .topLeading)
                    guard var block = StampRenderer.block(for: selection, context: context, scale: scale) else { continue }
                    // 칸보다 넓으면 칸에 맞게 줄여 그린다 (모음 그림에서만)
                    if block.size.width > cellWidth - 20,
                       let fitted = StampRenderer.block(for: selection, context: context, scale: scale * (cellWidth - 20) / block.size.width) {
                        block = fitted
                    }
                    block.draw(CGPoint(x: 40 + CGFloat(column) * cellWidth + max(0, (cellWidth - block.size.width) / 2), y: y))
                    rowHeight = max(rowHeight, block.size.height)
                }
            }
            let url = URL(fileURLWithPath: dir).appendingPathComponent("\(name).png")
            do {
                try image.pngData()?.write(to: url)
                print("[selftest] exported \(url.lastPathComponent)")
            } catch {
                print("[selftest] export \(name) failed: \(error)")
            }
        }
    }

    // MARK: - 스탬프 바꾸기 저장

    static func stampUpdateRoundTrip() async -> String? {
        let root = makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        do {
            let store = CutStore(repository: try JSONCutRepository(rootURL: root))
            let cut = try await store.save(CutDraft(
                day: CutDay.today(), source: .photo(solidImage(width: 300, height: 400, color: probeColor)), category: nil, stamp: nil
            ))
            let newStamp = StampSelection(presetID: "ko.ounwan", tone: .black, position: .topTrailing)
            try store.updateStamp(of: cut, to: newStamp)
            let reopened = CutStore(repository: try JSONCutRepository(rootURL: root))
            guard reopened.cut(on: CutDay.today())?.stamp == newStamp else { return "stamp not persisted" }
            guard reopened.cut(on: CutDay.today())?.media == cut.media else { return "media changed by stamp update" }
            try reopened.updateStamp(of: cut, to: nil)
            guard CutStore(repository: try JSONCutRepository(rootURL: root)).cut(on: CutDay.today())?.stamp == nil else {
                return "stamp removal not persisted"
            }
            return nil
        } catch {
            return "error \(error)"
        }
    }

    // MARK: - 9:16 카드

    static func photoCardExport() async -> String? {
        do {
            // 가로 사진(800×600)이 9:16 을 꽉 채우고, 왼쪽 위에 흰 스탬프가 얹혀야 한다
            let output = try await StoryExporter.exportCard(
                .photo(solidImage(width: 800, height: 600, color: probeColor)),
                stamp: StampSelection(presetID: "en.done", tone: .white, position: .topLeading),
                context: StampContext(day: probeDay, countInMonth: 1, category: nil)
            )
            defer { try? FileManager.default.removeItem(at: output.url.deletingLastPathComponent()) }
            guard !output.isVideo, output.url.lastPathComponent == "DAYCUT-2026-12-17.jpg" else {
                return "file \(output.url.lastPathComponent)"
            }
            guard let image = UIImage(contentsOfFile: output.url.path), let p = SelfTestPixels(image) else { return "unreadable" }
            guard p.width == 1080, p.height == 1920 else { return "card size \(p.width)x\(p.height)" }
            for (x, y) in [(4, 4), (1075, 4), (4, 1915), (1075, 1915)] where !isProbeColor(p.pixel(x, y)) {
                return "corner (\(x),\(y)) not filled: \(p.pixel(x, y))"
            }
            guard p.containsNearWhite(in: CGRect(x: 0, y: 100, width: 700, height: 450)) else { return "stamp missing top-left" }
            guard !p.containsNearWhite(in: CGRect(x: 0, y: 1200, width: 1080, height: 720)) else { return "stamp drawn at bottom" }
            return nil
        } catch {
            return "error \(error)"
        }
    }

    static func videoCardExport() async -> String? {
        let root = makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        var stage = "write source"
        do {
            let source = root.appendingPathComponent("source.mov")
            try await writeTestVideo(to: source, seconds: 4, width: 640, height: 360, rotated: true)
            stage = "export card"
            let output = try await StoryExporter.exportCard(
                .video(url: source, start: 1, length: 2),
                stamp: StampSelection(presetID: "en.daycut", tone: .white, position: .topTrailing),
                context: StampContext(day: probeDay, countInMonth: 1, category: nil)
            )
            defer { try? FileManager.default.removeItem(at: output.url.deletingLastPathComponent()) }
            guard output.isVideo, output.url.pathExtension == "mp4" || output.url.pathExtension == "mov" else { return "not video" }
            stage = "read card"
            let asset = AVURLAsset(url: output.url)
            let duration = try await asset.load(.duration).seconds
            guard abs(duration - 2) < 0.2 else { return "card duration \(duration)" }
            guard let track = try await asset.loadTracks(withMediaType: .video).first else { return "no video track" }
            let size = try await track.load(.naturalSize)
            guard size == canvas else { return "card video size \(size)" }
            stage = "card frame"
            guard let frame = try await frame(of: output.url, at: 1.0) else { return "no frame" }
            for (x, y) in [(4, 4), (1075, 1915)] where frame.pixel(x, y).r < 20 {
                return "video card corner (\(x),\(y)) is black"
            }
            // 점검용 영상은 회색(최대 199)이라 흰 글자가 있으면 스탬프다. 위아래가 뒤집히면 아래에서 보인다.
            guard frame.containsNearWhite(in: CGRect(x: 540, y: 100, width: 540, height: 450)) else { return "stamp missing top-right" }
            guard !frame.containsNearWhite(in: CGRect(x: 0, y: 1200, width: 1080, height: 720)) else { return "stamp flipped to bottom" }
            return nil
        } catch {
            return "error at \(stage): \(error)"
        }
    }

    // MARK: - 월간 결산

    static func recapExport() async -> String? {
        let root = makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        var stage = "write source"
        do {
            let source = root.appendingPathComponent("source.mov")
            try await writeTestVideo(to: source, seconds: 4, width: 640, height: 360, rotated: true)
            let month = CutMonth(year: 2026, month: 12)
            let badge1 = StampRenderer.dateBadgeImage(CutDay(year: 2026, month: 12, day: 3), canvasSize: canvas)
            let badge2 = StampRenderer.dateBadgeImage(probeDay, canvasSize: canvas)
            let segments: [StoryComposer.Segment] = [
                StoryComposer.Segment(media: .still(StoryRenderer.titleCard(month: month, cutCount: 2), duration: StoryExporter.introSeconds)),
                StoryComposer.Segment(
                    media: .still(solidImage(width: 2250, height: 3000, color: probeColor), duration: StoryExporter.photoSeconds),
                    kenBurns: true, overlay: badge1
                ),
                StoryComposer.Segment(media: .video(url: source, timeRange: nil), overlay: badge2),
            ]
            let output = root.appendingPathComponent("recap.mp4")
            stage = "export recap"
            try await StoryComposer.export(
                segments, options: StoryComposer.Options(transition: .crossfade, audio: .original), to: output
            )

            stage = "read recap"
            let asset = AVURLAsset(url: output)
            let duration = try await asset.load(.duration).seconds
            // 1.2 + 1.5 + 4.0 - 디졸브 0.3 × 2
            guard abs(duration - 6.1) < 0.2 else { return "recap duration \(duration)" }
            guard let track = try await asset.loadTracks(withMediaType: .video).first else { return "no video track" }
            guard try await track.load(.naturalSize) == canvas else { return "recap size" }
            guard try await asset.loadTracks(withMediaType: .audio).isEmpty else { return "unexpected audio (sources are silent)" }

            // 사진 구간 한가운데 (0.9 ~ 2.4 중 단독 구간 1.2 ~ 2.1)
            guard let photoFrame = try await frame(of: output, at: 1.6) else { return "no photo frame" }
            for (x, y) in [(4, 4), (540, 960), (1075, 1915)] where !isProbeColor(photoFrame.pixel(x, y)) {
                return "photo segment (\(x),\(y)) not filled: \(photoFrame.pixel(x, y))"
            }
            guard photoFrame.containsNearWhite(in: CGRect(x: 0, y: 1450, width: 800, height: 260)) else { return "date badge missing bottom-left" }
            guard !photoFrame.containsNearWhite(in: CGRect(x: 0, y: 0, width: 1080, height: 800)) else { return "date badge flipped to top" }

            // 영상 구간 (2.1 ~ 6.1 중 단독 구간 2.4 ~ 6.1): 세로로 세운 영상이 꽉 찬다
            guard let videoFrame = try await frame(of: output, at: 4.0) else { return "no video frame" }
            for (x, y) in [(4, 4), (1075, 4), (4, 1915), (1075, 1915)] where videoFrame.pixel(x, y).r < 20 {
                return "video segment corner (\(x),\(y)) is black"
            }
            guard videoFrame.containsNearWhite(in: CGRect(x: 0, y: 1450, width: 800, height: 260)) else { return "date badge missing on video" }

            // 무음 옵션 + 컷 전환
            let muted = root.appendingPathComponent("muted.mp4")
            stage = "export muted"
            try await StoryComposer.export(
                Array(segments.dropFirst()), options: StoryComposer.Options(transition: .cut, audio: .muted), to: muted
            )
            let mutedDuration = try await AVURLAsset(url: muted).load(.duration).seconds
            guard abs(mutedDuration - 5.5) < 0.2 else { return "cut-transition duration \(mutedDuration)" }
            print(String(format: "[selftest] recap %.2fs, cut-only %.2fs", duration, mutedDuration))
            return nil
        } catch {
            return "error at \(stage): \(error)"
        }
    }

    // MARK: - 도우미

    /// 영상의 한 장면 픽셀. 이미지 생성기(앞뒤 1프레임 허용)를 먼저 쓰고,
    /// 시뮬레이터에서 생성기가 실패하면(-12780 등) AVAssetReader 로 직접 디코딩한다.
    private static func frame(of url: URL, at seconds: Double) async throws -> SelfTestPixels? {
        let asset = AVURLAsset(url: url)
        let time = CMTime(seconds: seconds, preferredTimescale: 600)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        let oneFrame = CMTime(value: 1, timescale: 30)
        generator.requestedTimeToleranceBefore = oneFrame
        generator.requestedTimeToleranceAfter = oneFrame
        let generatorError: Error
        do {
            let (image, _) = try await generator.image(at: time)
            return SelfTestPixels(image)
        } catch {
            generatorError = error
        }
        print("[selftest] image generator failed at \(seconds)s (\((generatorError as NSError).code)), decoding with AVAssetReader")
        do {
            return try await readerFrame(of: asset, at: time)
        } catch {
            throw SelfTestFrameError(seconds: seconds, generator: generatorError, reader: error)
        }
    }

    /// AVAssetReader 로 time 이후 첫 프레임을 BGRA 로 읽는다 (회전 메타데이터는 반영하지 않음 — 합성 결과는 회전이 없다).
    private static func readerFrame(of asset: AVURLAsset, at time: CMTime) async throws -> SelfTestPixels? {
        guard let track = try await asset.loadTracks(withMediaType: .video).first else { return nil }
        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        ])
        output.alwaysCopiesSampleData = false
        guard reader.canAdd(output) else { return nil }
        reader.add(output)
        reader.timeRange = CMTimeRange(start: time, duration: CMTime(seconds: 1, preferredTimescale: 600))
        guard reader.startReading() else { throw reader.error ?? SelfTestFrameError.readerNotStarted }
        defer { reader.cancelReading() }
        while let sample = output.copyNextSampleBuffer() {
            if let buffer = CMSampleBufferGetImageBuffer(sample) {
                return SelfTestPixels(buffer)
            }
        }
        throw reader.error ?? SelfTestFrameError.readerNotStarted
    }
}

/// 이미지 픽셀 읽기 (위쪽이 y = 0)
struct SelfTestPixels {
    struct Pixel: CustomStringConvertible {
        let r: Int
        let g: Int
        let b: Int
        let a: Int
        var description: String { "rgba(\(r),\(g),\(b),\(a))" }
    }

    let width: Int
    let height: Int
    private let bytes: [UInt8]

    init?(_ image: UIImage) {
        guard let cgImage = image.cgImage else { return nil }
        self.init(cgImage)
    }

    /// BGRA 픽셀 버퍼에서 읽는다
    init?(_ buffer: CVPixelBuffer) {
        guard CVPixelBufferGetPixelFormatType(buffer) == kCVPixelFormatType_32BGRA else { return nil }
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(buffer) else { return nil }
        let w = CVPixelBufferGetWidth(buffer)
        let h = CVPixelBufferGetHeight(buffer)
        let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
        let source = base.assumingMemoryBound(to: UInt8.self)
        var data = [UInt8](repeating: 0, count: w * h * 4)
        for y in 0..<h {
            for x in 0..<w {
                let s = y * rowBytes + x * 4
                let d = (y * w + x) * 4
                data[d] = source[s + 2]
                data[d + 1] = source[s + 1]
                data[d + 2] = source[s]
                data[d + 3] = source[s + 3]
            }
        }
        width = w
        height = h
        bytes = data
    }

    init?(_ cgImage: CGImage) {
        let w = cgImage.width
        let h = cgImage.height
        var data = [UInt8](repeating: 0, count: w * h * 4)
        let drawn = data.withUnsafeMutableBytes { raw -> Bool in
            guard let context = CGContext(
                data: raw.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard drawn else { return nil }
        width = w
        height = h
        bytes = data
    }

    func pixel(_ x: Int, _ y: Int) -> Pixel {
        let cx = min(max(x, 0), width - 1)
        let cy = min(max(y, 0), height - 1)
        let i = (cy * width + cx) * 4
        return Pixel(r: Int(bytes[i]), g: Int(bytes[i + 1]), b: Int(bytes[i + 2]), a: Int(bytes[i + 3]))
    }

    private func scan(_ rect: CGRect, step: Int = 2, _ visit: (Pixel) -> Bool) {
        let x0 = max(0, Int(rect.minX)), x1 = min(width, Int(rect.maxX))
        let y0 = max(0, Int(rect.minY)), y1 = min(height, Int(rect.maxY))
        guard x0 < x1, y0 < y1 else { return }
        for y in stride(from: y0, to: y1, by: step) {
            for x in stride(from: x0, to: x1, by: step) where !visit(pixel(x, y)) {
                return
            }
        }
    }

    /// 알파가 200 넘는 가장 오른쪽 x (없으면 nil)
    func rightmostOpaqueX(in rect: CGRect) -> Int? {
        var result: Int?
        let x0 = max(0, Int(rect.minX)), x1 = min(width, Int(rect.maxX))
        let y0 = max(0, Int(rect.minY)), y1 = min(height, Int(rect.maxY))
        guard x0 < x1, y0 < y1 else { return nil }
        for y in stride(from: y0, to: y1, by: 2) {
            for x in stride(from: x0, to: x1, by: 2) where pixel(x, y).a > 200 {
                result = max(result ?? x, x)
            }
        }
        return result
    }

    func maxAlpha(in rect: CGRect) -> Int {
        var result = 0
        scan(rect) { p in
            result = max(result, p.a)
            return result < 255
        }
        return result
    }

    /// 조건에 맞는 픽셀이 있는지
    func contains(in rect: CGRect, where test: (Pixel) -> Bool) -> Bool {
        var found = false
        scan(rect) { p in
            found = test(p)
            return !found
        }
        return found
    }

    /// 거의 흰 픽셀이 있는지
    func containsNearWhite(in rect: CGRect) -> Bool {
        var found = false
        scan(rect) { p in
            found = p.a > 200 && p.r > 225 && p.g > 225 && p.b > 225
            return !found
        }
        return found
    }

    /// 불투명한 어두운 픽셀이 있는지
    func containsOpaqueDark(in rect: CGRect) -> Bool {
        var found = false
        scan(rect) { p in
            found = p.a > 240 && p.r < 40 && p.g < 40 && p.b < 40
            return !found
        }
        return found
    }
}
#endif

/// 자체 점검에서 영상 장면을 못 읽었을 때 (생성기 · 리더 오류를 함께 남긴다)
struct SelfTestFrameError: Error, CustomStringConvertible {
    static let readerNotStarted = NSError(domain: "SelfTestFrame", code: 1, userInfo: [NSLocalizedDescriptionKey: "reader produced no frame"])

    let seconds: Double
    let generator: Error
    let reader: Error

    var description: String {
        "frame at \(seconds)s — generator: \(generator) — reader: \(reader)"
    }
}
