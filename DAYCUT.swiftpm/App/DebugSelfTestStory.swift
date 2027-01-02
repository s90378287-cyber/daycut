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

    /// 1080×1920 워터마크 자리 (캡슐 + 캡슐 그림자 번짐 여유 포함)
    private static var watermarkArea: CGRect {
        StampRenderer.watermarkCapsuleRect(canvasSize: canvas).insetBy(dx: -24, dy: -24)
    }

    /// 워터마크 필름 프레임의 라임(#D6FF00)
    private static func isLime(_ p: SelfTestPixels.Pixel) -> Bool {
        p.a > 200 && p.g > 215 && p.r > 160 && p.r < 245 && p.b < 90
    }

    // MARK: - 워터마크 (내보내기 결과물에만)

    static func watermarkChecks() -> String? {
        let context = StampContext(day: probeDay, countInMonth: 1, category: nil)
        guard FeatureFlags.exportWatermark else { return "free build should export with a watermark" }

        // 자리: 오른쪽 아래 구석. 오른쪽 · 아래 여백은 워터마크 전용 상수 (스탬프 모서리 여백 250 보다 훨씬 아래)
        let W = StampRenderer.Watermark.self
        let rect = StampRenderer.watermarkRect(canvasSize: canvas)
        guard abs(rect.maxX - (1080 - W.right)) < 1 else { return "watermark right edge \(rect.maxX)" }
        guard abs(rect.maxY - (1920 - W.bottom)) < 1 else { return "watermark bottom \(rect.maxY) (want \(1920 - W.bottom))" }
        guard W.bottom >= 52, W.bottom <= 64, W.bottom < StampRenderer.Insets.bottom - 100 else { return "watermark bottom inset \(W.bottom)" }
        guard rect.minX > 760, rect.width > 120, rect.width < 300, rect.height >= 20, rect.height <= 30 else {
            return "watermark rect \(rect)"
        }
        // 가독성: 38pt 흰색 100% 글자 + 아이콘 · 글자를 감싸는 반투명 다크 캡슐(가로 20 · 세로 12 여백, 캔버스 안)
        let capsule = StampRenderer.watermarkCapsuleRect(canvasSize: canvas)
        guard W.fontSize == 38, W.textColor == .white,
              abs(capsule.minX - (rect.minX - W.capsulePadding.width)) < 0.5, abs(capsule.maxX - (rect.maxX + W.capsulePadding.width)) < 0.5,
              abs(capsule.minY - (rect.minY - W.capsulePadding.height)) < 0.5, abs(capsule.maxY - (rect.maxY + W.capsulePadding.height)) < 0.5,
              capsule.maxX < 1080 - 24, capsule.maxY < 1920 - 24,
              StampRenderer.watermarkLayout().capsuleRadius <= capsule.height / 2
        else { return "watermark capsule \(capsule) around \(rect)" }
        // 아이콘 비율: 높이는 "DAYCUT" 대문자 높이에 맞추고(±4) 가로가 조금 넓다. 아이콘 가운데 = 글자 가운데
        let layout = StampRenderer.watermarkLayout()
        guard W.iconSize.width >= 34, W.iconSize.width <= 38, W.iconSize.height >= 24, W.iconSize.height <= 26,
              W.iconSize.width > W.iconSize.height,
              abs(layout.icon.height - layout.capBox.height) <= 4,
              abs(layout.icon.midY - layout.capBox.midY) < 0.5,
              layout.icon.maxX < layout.capBox.minX
        else { return "watermark icon \(layout.icon) vs text cap box \(layout.capBox)" }
        // 캔버스 크기가 달라도 같은 배치를 통째로 줄인다 (미리보기 540×960 = 내보내기의 정확히 절반)
        let half = StampRenderer.watermarkRect(canvasSize: CGSize(width: 540, height: 960))
        guard abs(half.minX * 2 - rect.minX) < 0.5, abs(half.maxY * 2 - rect.maxY) < 0.5, abs(half.width * 2 - rect.width) < 0.5 else {
            return "watermark does not scale with canvas (full \(rect), half \(half))"
        }

        // 편집 캔버스 · 상세 미리보기의 워터마크 겹(작은 캔버스에 같은 drawWatermark)이 내보내기 워터마크를 줄인 그림과 같은 자리
        let small = CGSize(width: 540, height: 960)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let previewMark = UIGraphicsImageRenderer(size: small, format: format).image { _ in
            StampRenderer.drawWatermark(canvasSize: small)
        }
        guard let previewBounds = SelfTestPixels(previewMark).flatMap(opaqueBounds),
              let exportBounds = StampRenderer.exportOverlayImage([], context: context, watermark: true, canvasSize: canvas)
                .flatMap({ SelfTestPixels($0) }).flatMap(opaqueBounds),
              abs(previewBounds.minX * 2 - exportBounds.minX) <= 6, abs(previewBounds.maxX * 2 - exportBounds.maxX) <= 6,
              abs(previewBounds.minY * 2 - exportBounds.minY) <= 6, abs(previewBounds.maxY * 2 - exportBounds.maxY) <= 6
        else { return "preview watermark layer does not match export watermark" }
        // 스탬프 겹(편집기 조각 · 저장 오버레이)에는 워터마크가 섞이지 않는다 — 워터마크는 따로 고정된 겹
        guard let stampLayer = SelfTestPixels(StampRenderer.overlayImage([], context: context, canvasSize: canvas)),
              stampLayer.maxAlpha(in: watermarkArea) == 0
        else { return "stamp layer must not carry the watermark" }

        // 영상 카드 오버레이: 스탬프 0개 + 워터마크 끔 → 없음, 켬 → 워터마크만
        guard StampRenderer.exportOverlayImage([], context: context, watermark: false, canvasSize: canvas) == nil else {
            return "no stamps and no watermark should give no overlay"
        }
        guard let only = StampRenderer.exportOverlayImage([], context: context, watermark: true, canvasSize: canvas)
            .flatMap({ SelfTestPixels($0) })
        else { return "watermark-only overlay missing" }
        guard only.containsNearWhite(in: watermarkArea) else { return "watermark text/body missing" }
        // 캡슐 바탕: 아이콘 · 글자가 없는 왼쪽 끝 안쪽은 반투명 어두운 색 (불투명 아님)
        let capsuleProbe = only.pixel(Int(capsule.minX + 10), Int(capsule.midY))
        guard capsuleProbe.a > 100, capsuleProbe.a < 215, capsuleProbe.r < 40, capsuleProbe.g < 40, capsuleProbe.b < 40 else {
            return "watermark capsule fill \(capsuleProbe)"
        }
        guard only.contains(in: watermarkArea, where: isLime) else { return "watermark lime frame missing" }
        guard only.containsOpaqueDark(in: watermarkArea) || only.contains(in: watermarkArea, where: { $0.a > 200 && $0.r < 60 && $0.g < 60 })
        else { return "watermark sprocket/play mark missing" }
        // 워터마크 밖은 비어 있다
        for band in [CGRect(x: 0, y: 0, width: 1080, height: watermarkArea.minY), CGRect(x: 0, y: watermarkArea.minY, width: watermarkArea.minX, height: 1920 - watermarkArea.minY)]
        where only.maxAlpha(in: band) > 0 {
            return "watermark drawn outside its corner \(band)"
        }

        // 월간 결산: 인트로에는 없고(이미 DAYCUT. 글자), 사진 · 영상 컷마다 있다. 끄면 스탬프도 없을 때 오버레이 없음
        let media = CutMedia(
            kind: .photo, filePath: "2026-12/probe.jpg", thumbnailPath: "2026-12/probe-thumb.jpg",
            duration: 0, hasAudio: false, pixelWidth: 10, pixelHeight: 10
        )
        let items = StoryExporter.recapItems(for: [
            WorkoutCut(day: CutDay(year: 2026, month: 12, day: 3), media: media, category: nil, stamps: []),
            WorkoutCut(day: probeDay, media: media, category: nil, stamps: [StampSelection(presetID: "en.done", tone: .white, position: .topLeading)]),
        ]) { URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent($0) }
        let month = CutMonth(year: 2026, month: 12)
        let quiet = StoryExporter.RecapSettings(includeIntro: true, showStamps: false)
        let marked = StoryExporter.recapSegments(month: month, items: items, settings: quiet)
        guard marked.count == 3, marked[0].overlay == nil else { return "recap intro should have no watermark" }
        for (index, segment) in marked.dropFirst().enumerated() {
            guard let p = segment.overlay.flatMap({ SelfTestPixels($0) }),
                  p.containsNearWhite(in: watermarkArea), p.contains(in: watermarkArea, where: isLime)
            else { return "recap cut \(index + 1) has no watermark" }
        }
        let clean = StoryExporter.recapSegments(month: month, items: items, settings: quiet, watermark: false)
        guard clean.count == 3, clean.allSatisfy({ $0.overlay == nil }) else { return "watermark off should leave recap cuts clean" }
        return nil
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
        // 날짜 + 종목은 두 줄 배지(큰 아이콘 · 종목 이름 · 날짜)라 한 줄짜리 날짜만보다 뚜렷하게 높다
        guard let sportBox = opaqueBounds(p3), let onlyBox = opaqueBounds(p3b),
              sportBox.height > onlyBox.height * 1.6, sportBox.width > 300 else {
            return "date.sport should be a two-line badge, clearly taller than date.only"
        }
        // 종목을 고르지 않은 기록도 배지(기타 아이콘)로 그린다
        guard let noSport = SelfTestPixels(StampRenderer.overlayImage(
            StampSelection(presetID: "date.sport", tone: .white, position: .topLeading),
            context: StampContext(day: probeDay, countInMonth: 3, category: nil), canvasSize: canvas
        )).flatMap(opaqueBounds), noSport.height > onlyBox.height * 1.6 else { return "date.sport without a sport should still be a badge" }
        // 칩 그림도 실제 양식과 같아 서로 다르게 보인다 (날짜 + 종목이 더 넓다: 높이를 맞추면 아이콘 배지만큼)
        guard let sportPreset = StampPreset.preset(id: "date.sport"), let onlyPreset = StampPreset.preset(id: "date.only"),
              let sportThumb = StampRenderer.blockThumbnail(for: sportPreset, context: context, tone: .white, height: 40),
              let onlyThumb = StampRenderer.blockThumbnail(for: onlyPreset, context: context, tone: .white, height: 40),
              abs(sportThumb.size.height - onlyThumb.size.height) < 2, abs(sportThumb.size.width - onlyThumb.size.width) > 10
        else { return "date.only / date.sport chip thumbnails look the same" }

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
        // 종목 두들: 글자 · 배경판(다이컷 테두리) 없이 고른 색 한 가지로만 그린 선화
        for doodle in SportDoodle.allCases {
            for tone in StampSelection.Tone.allCases {
                let art = StickerLibrary.sport(doodle, tone: tone)
                let ink = StampRenderer.textColor(tone)
                guard art.outline == 0, art.elements.count >= 3 else { return "\(doodle.presetID): plate or too few lines" }
                var strokes = 0
                for element in art.elements {
                    guard case .shape(_, let fill, let stroke, let lineWidth, _) = element else {
                        return "\(doodle.presetID): text inside the sticker"
                    }
                    if let fill, fill != ink { return "\(doodle.presetID): fill is not the line color" }
                    if let stroke {
                        guard stroke == ink, lineWidth > 0, lineWidth <= SportStickerShapes.lineWidth else {
                            return "\(doodle.presetID): stroke color/width"
                        }
                        strokes += 1
                    }
                }
                guard strokes * 2 >= art.elements.count else { return "\(doodle.presetID): mostly filled, not line art" }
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
            // 다이컷 테두리 · 알약 바탕이 고른 색(화이트/블랙)으로 나온다 (블롭은 외곽선 없이 색 고정 → 아래 doodleStickerChecks 에서 따로 확인)
            if case .doodle(let doodle) = preset.content, doodle.shelf == .blob {
                guard p.contains(in: corner, where: { $0.a > 240 && $0.r < 80 && $0.g < 60 && $0.b < 60 }) else { return "\(preset.id): no blob face" }
            } else if tone == .white {
                guard p.containsNearWhite(in: corner) else { return "\(preset.id): no white outline" }
            } else {
                guard p.containsOpaqueDark(in: corner) else { return "\(preset.id): no black outline" }
            }
            // 그래픽 스티커는 단색 아이콘이 아니라 컬러 포인트가 있다.
            // 두들 스티커는 진한 포인트 채움 색이 있을 때만 진한 색이 보인다 (연한 크림 · 흰 · 연하늘 채움만이면 진한 색 없음)
            if case .graphic = preset.content {
                guard p.contains(in: corner, where: saturated) else { return "\(preset.id): no color accent" }
            } else if case .doodle(let doodle) = preset.content {
                let vivid = doodleHasVividAccent(doodle)
                guard p.contains(in: corner, where: saturated) == vivid else { return "\(preset.id): accent color mismatch" }
            } else if preset.group == .sport {
                // 두들은 한 가지 색 선화: 진한 색이 섞이면 안 된다
                guard !p.contains(in: corner, where: saturated) else { return "\(preset.id): colored pixels in a line doodle" }
            }
        }

        // 대표 색 확인 (라임 배터리 · 핑크 하트). 종목 두들은 위에서 화이트/블랙 선만 확인한다
        let colorChecks: [(String, String, (SelfTestPixels.Pixel) -> Bool)] = [
            ("st.battery", "lime", { $0.a > 240 && $0.g > 220 && $0.r > 150 && $0.b < 120 }),
            ("st.pixelHeart", "pink", { $0.a > 240 && $0.r > 220 && $0.g < 120 && $0.b > 90 }),
            // 기분 스티커: 노란 얼굴 · 분홍 하트 눈 · 하늘색 눈물
            ("st.love", "yellow", { $0.a > 240 && $0.r > 230 && $0.g > 200 && $0.b < 120 }),
            ("st.love", "pink heart", { $0.a > 240 && $0.r > 220 && $0.g < 120 && $0.b > 90 }),
            ("st.sad", "sky tear", { $0.a > 240 && $0.b > 220 && $0.r < 120 }),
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
            ("sheet-1-graphic", StampPreset.stickers.filter(\.isGraphic) + StampPreset.dateSport.filter(\.isSticker), 3, 0.8),
            // 스티커 탭 두들 60종 (기분 → 효과 → 데코 순서, 8열)
            ("sheet-5-doodles", [StickerShelf.mood, .effect, .deco].flatMap { shelf in
                StampPreset.stickers.filter { !$0.isGraphic && $0.shelf == shelf }
            }, 8, 0.42),
            // 블롭 표정 23종 (6열)
            ("sheet-6-blobs", StampPreset.stickers.filter { !$0.isGraphic && $0.shelf == .blob }, 6, 0.55),
            // 종목 스티커 74종(운동 소품 · 장비 두들)을 한 장에 (8열)
            ("sheet-2-sport", StampPreset.sports, 8, 0.45),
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
        exportColorSheet(context: context, dir: dir)
    }

    /// sheet-4-colors: 색 8개(줄) × 대표 스탬프(칸). 직접 쓴 문구 스탬프 · 직접 고른 색 한 줄 포함.
    private static func exportColorSheet(context: StampContext, dir: String) {
        let samples: [(String, String?)] = [
            ("en.done", nil), ("ko.ounwan", "하체 끝"), ("date.korean", nil), ("date.enShort", nil),
            ("date.enLong", nil), ("sp.tennis", nil), ("st.battery", nil),
        ]
        let inks = StampColorPreset.allCases.map(\.ink) + [StampInk(red: 51, green: 102, blue: 255)]
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: canvas, format: format).image { ctx in
            let colors = [UIColor(red: 0.28, green: 0.33, blue: 0.4, alpha: 1).cgColor, UIColor(red: 0.62, green: 0.6, blue: 0.56, alpha: 1).cgColor]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0, 1]) {
                ctx.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: canvas.height), options: [])
            }
            let cellWidth = (canvas.width - 40) / CGFloat(samples.count)
            let rowHeight = (canvas.height - 80) / CGFloat(inks.count)
            for (row, ink) in inks.enumerated() {
                for (column, sample) in samples.enumerated() {
                    var selection = StampSelection(presetID: sample.0, tone: .white, position: .topLeading, customText: sample.1)
                    selection.ink = ink
                    guard let base = StampRenderer.block(for: selection, context: context, scale: 1), base.size.width > 0 else { continue }
                    let fit = min((cellWidth - 16) / base.size.width, (rowHeight - 24) / base.size.height, 0.6)
                    guard let block = StampRenderer.block(for: selection, context: context, scale: fit) else { continue }
                    block.draw(CGPoint(
                        x: 20 + CGFloat(column) * cellWidth + (cellWidth - block.size.width) / 2,
                        y: 40 + CGFloat(row) * rowHeight + (rowHeight - block.size.height) / 2
                    ))
                }
            }
        }
        let url = URL(fileURLWithPath: dir).appendingPathComponent("sheet-4-colors.png")
        do {
            try image.pngData()?.write(to: url)
            print("[selftest] exported \(url.lastPathComponent)")
        } catch {
            print("[selftest] export sheet-4-colors failed: \(error)")
        }
    }

    // MARK: - 스탬프 색 (8색 + 직접 고른 색) · 직접 쓴 문구 · 상단 고정

    static func stampColorChecks() -> String? {
        let context = StampContext(day: probeDay, countInMonth: 3, category: .tennis)
        let presets = StampColorPreset.allCases
        guard presets.count == 8, Set(presets.map(\.ink)).count == 8,
              StampColorPreset.white.ink == StampInk(.white), StampColorPreset.black.ink == StampInk(.black),
              presets.map(\.title) == ["화이트", "블랙", "네온 라임", "코랄 핑크", "스카이 블루", "웜 옐로", "오렌지", "라벤더"],
              StampColorPreset.white.accessibilityID == "stamp.tone.white", StampColorPreset.lime.accessibilityID == "stamp.color.lime"
        else { return "color presets" }

        // 저장 형식: 화이트 · 블랙은 tone 만 (예전과 같다), 그 밖의 색은 color + 가까운 밝기의 tone
        var stamp = StampSelection(presetID: "en.done", tone: .black, position: .bottomLeading, x: 0.5, y: 0.5)
        stamp.ink = StampColorPreset.white.ink
        guard stamp.tone == .white, stamp.color == nil else { return "white keeps legacy form" }
        stamp.ink = StampColorPreset.lime.ink
        guard stamp.color == "#C8FF3D", stamp.tone == .white else { return "lime stored: \(stamp.color ?? "nil") \(stamp.tone)" }
        let navy = StampInk(red: 20, green: 30, blue: 90)
        var dark = stamp
        dark.ink = navy
        guard dark.tone == .black, dark.ink == navy else { return "dark custom color tone" }
        let decoder = JSONDecoder()
        guard let data = try? JSONEncoder().encode(stamp), let back = try? decoder.decode(StampSelection.self, from: data),
              back == stamp, back.ink == StampColorPreset.lime.ink else { return "color round trip" }
        guard let legacy = try? decoder.decode(StampSelection.self, from: Data(#"{"presetID":"en.done","tone":"black","position":"topTrailing"}"#.utf8)),
              legacy.color == nil, legacy.customText == nil, legacy.ink == StampInk(.black) else { return "legacy tone decode" }
        guard let broken = try? decoder.decode(StampSelection.self, from: Data(#"{"presetID":"en.done","tone":"neon","color":"pink","customText":7}"#.utf8)),
              broken.tone == .white, broken.color == nil, broken.customText == nil else { return "broken color decode" }
        guard let lower = try? decoder.decode(StampSelection.self, from: Data(##"{"presetID":"en.done","color":"#c8ff3d"}"##.utf8)),
              lower.ink == StampColorPreset.lime.ink else { return "lowercase hex" }

        // 새로 붙이는 스탬프는 지금 색(직접 고른 색 포함)을 따른다. 종목 스티커는 다른 스탬프에서 넘어오면 화이트.
        guard StampSelection.selecting(StampPreset.preset(id: "ko.ounwan")!, from: stamp).ink == StampColorPreset.lime.ink,
              StampSelection.selecting(StampPreset.preset(id: "sp.gym")!, from: stamp).ink == StampInk(.white)
        else { return "selecting keeps color" }

        // 그림: 고른 색 그대로 칠해진다 (글자 · 종목 선 · 한글 날짜 알약)
        let full = CGRect(origin: .zero, size: canvas)
        guard let text = SelfTestPixels(StampRenderer.overlayImage(stamp, context: context, canvasSize: canvas)),
              text.contains(in: full, where: { $0.a > 240 && (185...215).contains($0.r) && $0.g > 240 && (40...85).contains($0.b) })
        else { return "lime text not lime" }
        var coralSport = StampSelection(presetID: "sp.tennis", tone: .white, position: .bottomLeading, x: 0.5, y: 0.5)
        coralSport.ink = StampColorPreset.coral.ink
        guard let sport = SelfTestPixels(StampRenderer.overlayImage(coralSport, context: context, canvasSize: canvas)),
              sport.contains(in: full, where: { $0.a > 240 && $0.r > 240 && (90...132).contains($0.g) && (125...165).contains($0.b) })
        else { return "coral sport line not coral" }
        guard !sport.containsNearWhite(in: full) else { return "coral sport still has white lines" }
        var bluePill = StampSelection(presetID: "date.korean", tone: .white, position: .bottomLeading, x: 0.5, y: 0.5)
        bluePill.ink = StampInk(red: 51, green: 102, blue: 255)
        guard let pill = SelfTestPixels(StampRenderer.overlayImage(bluePill, context: context, canvasSize: canvas)),
              pill.contains(in: full, where: { $0.a > 240 && (40...62).contains($0.r) && (92...112).contains($0.g) && $0.b > 240 }),
              pill.containsNearWhite(in: full)
        else { return "custom blue pill (blue paper, white letters)" }
        // 화이트 · 블랙은 예전과 같은 그림 (tone 만 있는 스탬프 = ink 로 바꾼 스탬프)
        var viaInk = StampSelection(presetID: "date.enShort", tone: .white, position: .bottomLeading, x: 0.5, y: 0.5)
        viaInk.ink = StampColorPreset.black.ink
        let viaTone = StampSelection(id: viaInk.id, presetID: "date.enShort", tone: .black, position: .bottomLeading, x: 0.5, y: 0.5)
        guard viaInk == viaTone,
              StampRenderer.overlayImage(viaInk, context: context, canvasSize: canvas).pngData()
                == StampRenderer.overlayImage(viaTone, context: context, canvasSize: canvas).pngData()
        else { return "black via ink differs from tone" }
        return nil
    }

    static func stampCustomTextChecks() -> String? {
        let context = StampContext(day: probeDay, countInMonth: 3, category: .tennis)
        let base = StampSelection(presetID: "en.done", tone: .white, position: .bottomLeading, x: 0.5, y: 0.5)
        var custom = base
        custom.customText = "LEG DAY"
        guard let preset = StampPreset.preset(id: "en.done"), preset.allowsCustomText,
              StampPreset.preset(id: "ko.monthCount")?.allowsCustomText == true,
              StampPreset.preset(id: "date.only")?.allowsCustomText == false,
              StampPreset.preset(id: "sp.gym")?.allowsCustomText == false,
              preset.text(for: context, custom: "LEG DAY") == "LEG DAY",
              preset.text(for: context, custom: "   ") == "done",
              preset.text(for: context, custom: "a\nb") == "a b",
              StampSelection.cleanedCustomText(String(repeating: "가", count: 40))?.count == StampSelection.customTextLimit
        else { return "custom text rules" }
        guard let plain = StampRenderer.block(for: base, context: context, scale: 1),
              let written = StampRenderer.block(for: custom, context: context, scale: 1),
              written.size.width > plain.size.width + 40
        else { return "custom text not drawn (width)" }
        // 날짜 스탬프에는 문구가 들어가지 않는다
        var date = StampSelection(presetID: "date.only", tone: .white, position: .bottomLeading, x: 0.5, y: 0.5)
        let dateSize = StampRenderer.block(for: date, context: context, scale: 1)?.size
        date.customText = "LEG DAY"
        guard dateSize != nil, StampRenderer.block(for: date, context: context, scale: 1)?.size == dateSize else { return "date ignores custom text" }
        // 저장 · 다시 읽기, 문구는 쓴 그대로 남는다
        guard let data = try? JSONEncoder().encode(custom), let back = try? JSONDecoder().decode(StampSelection.self, from: data),
              back.customText == "LEG DAY"
        else { return "custom text round trip" }
        // 편집 캔버스 조각 = 내보내기 조각 (같은 함수) · 문구가 바뀌면 조각도 바뀐다
        guard let piece = StampRenderer.piece(for: custom, context: context, canvasScale: 1, pixelScale: 1),
              let plainPiece = StampRenderer.piece(for: base, context: context, canvasScale: 1, pixelScale: 1),
              piece.blockSize == written.size, piece.blockSize != plainPiece.blockSize
        else { return "piece uses custom text" }
        return nil
    }

    /// 두들 포인트 색 중 채도가 높은 것(최대 - 최소 > 100)이 있는가 (회색 · 흰 · 연분홍 · 진한 디테일만이면 false)
    static func doodleHasVividAccent(_ doodle: DoodleSticker) -> Bool {
        DoodleStickerShapes.marks(doodle).contains { mark in
            guard let rgb = mark.accent else { return false }
            let channels = [Int((rgb >> 16) & 0xFF), Int((rgb >> 8) & 0xFF), Int(rgb & 0xFF)]
            return (channels.max() ?? 0) - (channels.min() ?? 0) > 100
        }
    }

    // MARK: - 스티커 탭 두들 라이브러리 (기분 · 효과 · 데코)

    static func doodleStickerChecks() -> String? {
        // 83종 = 기분 15 · 블롭 23 · 효과 20 · 데코 25, 기존 그래픽 스티커 rawValue · 프리셋 id 와 겹치지 않는다
        guard DoodleSticker.allCases.count == 83 else { return "doodle count \(DoodleSticker.allCases.count)" }
        let counts = StickerShelf.allCases.map { shelf in DoodleSticker.allCases.filter { $0.shelf == shelf }.count }
        guard counts == [15, 23, 20, 25] else { return "shelf counts \(counts)" }
        // 블롭은 모두 `blob` 으로 시작하는 새 rawValue, 예전 60종 rawValue(저장 파일)는 그대로
        let blobs = DoodleSticker.allCases.filter { $0.shelf == .blob }
        guard blobs.allSatisfy({ $0.rawValue.hasPrefix("blob") }), blobs.allSatisfy(\.isListed),
              DoodleSticker.allCases.prefix(60).allSatisfy({ !$0.rawValue.hasPrefix("blob") }),
              DoodleSticker(rawValue: "smile") == .smile, DoodleSticker(rawValue: "fxBoom") == .fxBoom,
              DoodleSticker(rawValue: "strawberryCake") == .strawberryCake
        else { return "blob raw values / old raw values" }
        let graphicRaws = Set(GraphicSticker.allCases.map(\.rawValue))
        guard graphicRaws.isDisjoint(with: DoodleSticker.allCases.map(\.rawValue)) else { return "doodle raw collides with graphic" }
        guard Set(StampPreset.all.map(\.id)).count == StampPreset.all.count else { return "duplicate preset id" }
        for graphic in GraphicSticker.allCases {
            guard let preset = StampPreset.preset(id: "st.\(graphic.rawValue)"), case .graphic(graphic) = preset.content else {
                return "graphic id st.\(graphic.rawValue) changed"
            }
        }
        // 스티커 탭: 모든 스티커가 기분 · 효과 · 데코 중 하나에. 기존 기분 스티커는 기분, 방전 배터리는 효과
        let sticker = StampPreset.listed(in: .sticker, selectedID: nil, category: nil)
        let hidden: [DoodleSticker] = [.bangs, .questions]
        guard DoodleSticker.allCases.filter({ !$0.isListed }) == hidden,
              sticker.count == GraphicSticker.allCases.count + DoodleSticker.allCases.count - hidden.count,
              sticker.allSatisfy({ $0.shelf != nil }),
              StampPreset.preset(id: "st.love")?.shelf == .mood, StampPreset.preset(id: "st.battery")?.shelf == .effect,
              StampPreset.preset(id: "st.pixelHeart")?.shelf == .deco
        else { return "sticker shelves" }
        // 고정한 두들이 스티커 탭 맨 앞
        let pinned = StampPreset.listed(in: .sticker, selectedID: nil, category: nil, pinned: ["st.fxBoom", "st.handV"])
        guard pinned.prefix(2).map(\.id) == ["st.fxBoom", "st.handV"] else { return "pinned doodles first" }
        // 효과 묶음과 겹치는 !!! · ??? 는 목록에서만 숨긴다: 프리셋 · 그림은 남고(예전 컷), 지금 고른 것이면 목록에 보인다
        for doodle in hidden {
            let id = "st.\(doodle.rawValue)"
            guard StampPreset.preset(id: id)?.listed == false, !sticker.contains(where: { $0.id == id }),
                  StampPreset.listed(in: .sticker, selectedID: id, category: nil).contains(where: { $0.id == id }),
                  StickerLibrary.doodle(doodle, ink: StampInk(.white)).elements.count >= 2
            else { return "\(id): hidden from picker only" }
        }

        for doodle in DoodleSticker.allCases {
            guard let preset = StampPreset.preset(id: "st.\(doodle.rawValue)"), preset.shelf == doodle.shelf,
                  preset.isSticker, !doodle.title.isEmpty
            else { return "st.\(doodle.rawValue): preset" }
            for ink in [StampInk(.white), StampInk(.black), StampColorPreset.lime.ink] {
                let art = StickerLibrary.doodle(doodle, ink: ink)
                guard art.outline == 0, art.elements.count >= 2 else { return "st.\(doodle.rawValue): plate or too few marks" }
                // 선은 스탬프 색(테두리 · 채움 밖 선) 아니면 고정 진한 디테일 색. 스탬프 색 테두리가 꼭 있다
                let detail = DoodleStickerShapes.uiColor(DoodleStickerShapes.detailColor)
                var inkStrokes = 0
                for element in art.elements {
                    guard case .shape(_, _, let stroke, let lineWidth, _) = element else { return "st.\(doodle.rawValue): text" }
                    if let stroke {
                        guard stroke == ink.uiColor || stroke == detail, lineWidth > 0, lineWidth <= 3 else {
                            return "st.\(doodle.rawValue): stroke color/width"
                        }
                        if stroke == ink.uiColor { inkStrokes += 1 }
                    }
                }
                // 블롭: 외곽선 없음 → 스탬프 색을 따르는 조각이 하나도 없다 (색 · 표정 고정; 모든 조각이 고정 색).
                // 흰 하이라이트처럼 고정 색이 우연히 잉크 색과 같을 수 있어 그린 결과가 아니라 원본 조각으로 확인한다.
                // 나머지는 스탬프 색 테두리가 꼭 있다
                if doodle.shelf == .blob {
                    guard DoodleStickerShapes.marks(doodle).allSatisfy({ $0.accent != nil }) else {
                        return "st.\(doodle.rawValue): blob uses the stamp color"
                    }
                } else {
                    guard inkStrokes >= 1 else { return "st.\(doodle.rawValue): no stamp-color lines" }
                }
            }
            // 기분 · 효과 · 데코 모두 고정 포인트 색 채움 + 테두리 (숨긴 예전 선 그림 !!! · ??? 만 선화).
            // 안쪽 디테일(고정 진한 색)은 채움이 있는 그림에만
            let marks = DoodleStickerShapes.marks(doodle)
            let fills = marks.filter { $0.width == 0 && $0.accent != nil && $0.accent != DoodleStickerShapes.detailColor }.count
            let details = marks.filter { $0.accent == DoodleStickerShapes.detailColor }.count
            guard (fills > 0) == doodle.isListed else { return "st.\(doodle.rawValue): fill accent" }
            guard details == 0 || fills > 0 else { return "st.\(doodle.rawValue): detail without fill" }
        }

        // 색: 라임 스마일 → 라임 선, 블랙 느낌표 → 노란 채움 + 검은 테두리 (포인트 색은 잉크와 무관)
        let context = StampContext(day: probeDay, countInMonth: 3, category: .tennis)
        func pixels(_ id: String, _ ink: StampInk) -> SelfTestPixels? {
            var selection = StampSelection(presetID: id, tone: .white, position: .topLeading)
            selection.ink = ink
            return SelfTestPixels(StampRenderer.overlayImage(selection, context: context, canvasSize: canvas))
        }
        let full = CGRect(x: 0, y: 0, width: 1080, height: 1920)
        guard let lime = pixels("st.smile", StampColorPreset.lime.ink),
              lime.contains(in: full, where: { $0.a > 240 && $0.g > 220 && $0.r > 150 && $0.b < 120 }),
              !lime.containsNearWhite(in: full)
        else { return "lime smile" }
        // 화이트 스마일: 노란 얼굴 + 흰 테두리 + 진한 눈 · 입 (흰 잉크여도 얼굴 안 디테일이 보인다)
        guard let white = pixels("st.smile", StampInk(.white)),
              white.contains(in: full, where: { $0.a > 240 && $0.r > 230 && $0.g > 190 && $0.b < 120 }),
              white.containsNearWhite(in: full),
              white.contains(in: full, where: { $0.a > 240 && $0.r < 80 && $0.g < 70 && $0.b < 70 })
        else { return "white smile keeps yellow face and dark eyes" }
        // 블랙 OK 손: 살구색 손 채움 (테두리 색과 상관없이)
        guard let ok = pixels("st.handOK", StampInk(.black)),
              ok.contains(in: full, where: { $0.a > 240 && $0.r > 240 && $0.g > 180 && $0.g < 225 && $0.b > 140 && $0.b < 190 })
        else { return "handOK peach fill" }
        // 블롭: 화이트 · 블랙 · 라임 어느 색이어도 연핑크 덩어리 + 차콜 표정 그대로, 흰 테두리 없음
        for ink in [StampInk(.white), StampInk(.black), StampColorPreset.lime.ink] {
            guard let blob = pixels("st.blobSmile", ink),
                  blob.contains(in: full, where: { $0.a > 240 && $0.r > 230 && $0.g > 150 && $0.g < 185 && $0.b > 180 && $0.b < 215 }),
                  blob.contains(in: full, where: { $0.a > 240 && $0.r < 80 && $0.g < 60 && $0.b < 60 }),
                  !blob.containsNearWhite(in: full)
            else { return "blobSmile keeps pink body and charcoal face" }
        }
        guard let exclaim = pixels("st.fxExclaim", StampInk(.black)),
              exclaim.contains(in: full, where: { $0.a > 240 && $0.r > 230 && $0.g > 190 && $0.b < 120 }),
              exclaim.containsOpaqueDark(in: full)
        else { return "black exclaim keeps yellow" }
        return nil
    }

    static func stampPinChecks() -> String? {
        var raw = ""
        raw = StampPins.toggling("en.keepGoing", in: raw)
        raw = StampPins.toggling("sp.boxing", in: raw)
        guard StampPins.ids(from: raw) == ["sp.boxing", "en.keepGoing"] else { return "pin order" }
        let english = StampPreset.listed(in: .english, selectedID: nil, category: nil, pinned: StampPins.ids(from: raw))
        guard english.first?.id == "en.keepGoing", Set(english.map(\.id)).count == english.count,
              english.count == StampPreset.listed(in: .english, selectedID: nil, category: nil).count
        else { return "pinned first in english" }
        // 종목 탭: 고정한 스티커가 이 기록 종목(테니스)보다도 앞
        let sport = StampPreset.listed(in: .sport, selectedID: nil, category: .tennis, pinned: StampPins.ids(from: raw))
        guard sport.first?.id == "sp.boxing", sport.dropFirst().first?.id == "sp.tennis" else { return "pinned first in sport" }
        // 없는 id · 다른 탭 id 는 무시
        let korean = StampPreset.listed(in: .korean, selectedID: nil, category: nil, pinned: ["nope", "sp.boxing"])
        guard korean.map(\.id) == StampPreset.listed(in: .korean, selectedID: nil, category: nil).map(\.id) else { return "foreign pins ignored" }
        raw = StampPins.toggling("sp.boxing", in: raw)
        guard StampPins.ids(from: raw) == ["en.keepGoing"], StampPins.ids(from: "a\n\na\nb") == ["a", "b"] else { return "unpin" }
        return nil
    }

    // MARK: - 멀티 스탬프 그림 (자유 위치 · 크기 · 회전 · 레이어 순서)

    static func multiStampRenderChecks() -> String? {
        let context = StampContext(day: probeDay, countInMonth: 3, category: .tennis)

        // 1) 자유 위치: 비율 좌표(0.25, 0.75) 둘레에만 그려진다
        let free = StampSelection(presetID: "en.done", tone: .white, position: .bottomLeading, x: 0.25, y: 0.75)
        guard let p1 = SelfTestPixels(StampRenderer.overlayImage([free], context: context, canvasSize: canvas)),
              let b1 = opaqueBounds(p1) else { return "free stamp not drawn" }
        guard abs(b1.midX - 270) < 40, abs(b1.midY - 1440) < 40 else {
            return "free stamp center \(b1)"
        }
        guard b1.minY > 960 else { return "free stamp leaks to top \(b1)" }

        // 2) 해상도가 달라도 같은 비율 자리 · 크기 (편집 미리보기 540×960 = 저장 1080×1920 의 절반)
        guard let half = SelfTestPixels(StampRenderer.overlayImage([free], context: context, canvasSize: CGSize(width: 540, height: 960))),
              let bh = opaqueBounds(half) else { return "half canvas not drawn" }
        guard abs(bh.midX * 2 - b1.midX) < 10, abs(bh.midY * 2 - b1.midY) < 10, abs(bh.width * 2 - b1.width) < 14 else {
            return "preview/export mismatch \(bh) vs \(b1)"
        }

        // 3) 크기 배율: 2배면 너비도 약 2배
        var big = free
        big.scale = 2
        guard let p2 = SelfTestPixels(StampRenderer.overlayImage([big], context: context, canvasSize: canvas)),
              let b2 = opaqueBounds(p2) else { return "scaled stamp not drawn" }
        guard abs(b2.width / max(b1.width, 1) - 2) < 0.2 else { return "scale 2 width ratio \(b2.width / max(b1.width, 1))" }
        guard abs(b2.midX - b1.midX) < 30, abs(b2.midY - b1.midY) < 30 else { return "scale should keep center" }

        // 4) 회전: 가로로 긴 날짜 줄을 90° 돌리면 세로로 길어진다
        let line = StampSelection(presetID: "date.only", tone: .white, position: .bottomLeading, x: 0.5, y: 0.5)
        var turned = line
        turned.rotation = .pi / 2
        guard let flat = SelfTestPixels(StampRenderer.overlayImage([line], context: context, canvasSize: canvas)).flatMap(opaqueBounds),
              let tall = SelfTestPixels(StampRenderer.overlayImage([turned], context: context, canvasSize: canvas)).flatMap(opaqueBounds)
        else { return "rotation images" }
        guard flat.width > flat.height * 3, tall.height > tall.width * 3 else { return "rotation flat \(flat) tall \(tall)" }
        guard abs(tall.height - flat.width) < 30 else { return "rotation length \(tall.height) vs \(flat.width)" }

        // 5) 레이어 순서: 같은 자리에 블랙 → 화이트면 화이트가 위, 순서를 바꾸면 블랙이 위
        let under = StampSelection(presetID: "en.noZeroDay", tone: .black, position: .bottomLeading, x: 0.5, y: 0.4)
        var over = under
        over.id = UUID()
        over.tone = .white
        guard let whiteTop = SelfTestPixels(StampRenderer.overlayImage([under, over], context: context, canvasSize: canvas)),
              let blackTop = SelfTestPixels(StampRenderer.overlayImage([over, under], context: context, canvasSize: canvas)),
              let area = opaqueBounds(whiteTop)
        else { return "layer images" }
        let whiteCount = { (p: SelfTestPixels) in countPixels(p, in: area) { $0.a > 200 && $0.r > 200 } }
        let darkCount = { (p: SelfTestPixels) in countPixels(p, in: area) { $0.a > 200 && $0.r < 60 } }
        guard whiteCount(whiteTop) > darkCount(whiteTop) * 3 else { return "white on top: \(whiteCount(whiteTop)) / \(darkCount(whiteTop))" }
        guard darkCount(blackTop) > whiteCount(blackTop) * 3 else { return "black on top: \(darkCount(blackTop)) / \(whiteCount(blackTop))" }

        // 6) 여러 개가 각자 자리에 (위 · 아래 둘 다 그려진다)
        let pair = [
            StampSelection(presetID: "date.enLong", tone: .white, position: .bottomLeading, x: 0.3, y: 0.2),
            StampSelection(presetID: "sp.tennis.racket", tone: .white, position: .bottomLeading, x: 0.7, y: 0.8, scale: 0.8, rotation: 0.5),
        ]
        guard let both = SelfTestPixels(StampRenderer.overlayImage(pair, context: context, canvasSize: canvas)) else { return "pair image" }
        guard both.maxAlpha(in: CGRect(x: 0, y: 150, width: 700, height: 300)) > 200,
              both.maxAlpha(in: CGRect(x: 450, y: 1300, width: 630, height: 500)) > 200,
              both.maxAlpha(in: CGRect(x: 0, y: 820, width: 1080, height: 200)) < 40
        else { return "two stamps not at their own spots" }

        // 7) 예전 모서리 스탬프 = 편집기에서 자유 위치로 바꾼 같은 스탬프 (다시 저장해도 자리가 그대로)
        let legacy = StampSelection(presetID: "en.noZeroDay", tone: .white, position: .topTrailing)
        guard let normalized = StampRenderer.normalizedCenter(of: legacy, context: context) else { return "normalized center" }
        var resolved = legacy
        resolved.x = Double(normalized.x)
        resolved.y = Double(normalized.y)
        guard let lb = SelfTestPixels(StampRenderer.overlayImage([legacy], context: context, canvasSize: canvas)).flatMap(opaqueBounds),
              let rb = SelfTestPixels(StampRenderer.overlayImage([resolved], context: context, canvasSize: canvas)).flatMap(opaqueBounds)
        else { return "legacy images" }
        guard abs(lb.minX - rb.minX) <= 2, abs(lb.minY - rb.minY) <= 2, abs(lb.maxX - rb.maxX) <= 2 else {
            return "legacy \(lb) vs resolved \(rb)"
        }

        // 8) 월간 영상: 저장된 컷의 스탬프 배열(위치 · 크기 · 회전 · 색 · 순서)이 리캡 재료 → 컷 오버레이로 그대로 간다
        let cutStamps = [
            StampSelection(presetID: "en.noZeroDay", tone: .black, position: .bottomLeading, x: 0.7, y: 0.25, scale: 1.2, rotation: 0.3),
            StampSelection(presetID: "date.enLong", tone: .white, position: .bottomLeading, x: 0.3, y: 0.6, scale: 0.9, rotation: -0.2),
        ]
        let media = CutMedia(
            kind: .photo, filePath: "2026-12/probe.jpg", thumbnailPath: "2026-12/probe-thumb.jpg",
            duration: 0, hasAudio: false, pixelWidth: 10, pixelHeight: 10
        )
        let cuts = [
            WorkoutCut(day: probeDay, media: media, category: .tennis, stamps: cutStamps),
            WorkoutCut(day: CutDay(year: 2026, month: 12, day: 3), media: media, category: .gym, stamps: []),
        ]
        let items = StoryExporter.recapItems(for: cuts) { URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent($0) }
        guard items.count == 2, items[1].stamps == cutStamps, items[1].context?.countInMonth == 2,
              items[1].context?.category == .tennis, items[0].stamps.isEmpty
        else { return "recap items lost the cut's stamps" }
        guard StoryExporter.RecapSettings().showStamps else { return "recap stamps should be on by default" }
        let month = CutMonth(year: 2026, month: 12)
        let stampsOnly = StoryExporter.recapSegments(
            month: month, items: items, settings: StoryExporter.RecapSettings(includeIntro: false), watermark: false
        )
        guard stampsOnly.count == 2, stampsOnly[0].overlay == nil else { return "cut without stamps should have no overlay" }
        // 컷마다 날짜를 따로 얹는 옵션은 없다 (날짜는 편집 화면에서 붙인 날짜 스탬프로만)
        guard !Mirror(reflecting: StoryExporter.RecapSettings()).children.contains(where: { $0.label == "showDates" }) else {
            return "recap settings should not have a date option"
        }
        // 리캡 오버레이 = 9:16 카드와 같은 그림 (픽셀 단위로 같다)
        guard let recapPixels = stampsOnly[1].overlay.flatMap({ SelfTestPixels($0) }),
              let cardPixels = SelfTestPixels(StampRenderer.overlayImage(cutStamps, context: items[1].context ?? context, canvasSize: canvas))
        else { return "recap overlay missing" }
        for y in stride(from: 0, to: 1920, by: 6) {
            for x in stride(from: 0, to: 1080, by: 6) {
                let a = recapPixels.pixel(x, y), b = cardPixels.pixel(x, y)
                guard abs(a.r - b.r) <= 2, abs(a.a - b.a) <= 2 else { return "recap overlay differs from card at (\(x),\(y)) \(a) vs \(b)" }
            }
        }
        guard recapPixels.containsOpaqueDark(in: CGRect(x: 560, y: 280, width: 520, height: 400)) else { return "black stamp color lost in recap" }
        guard recapPixels.containsNearWhite(in: CGRect(x: 0, y: 1000, width: 700, height: 350)) else { return "white sticker lost in recap" }
        // 리캡 컷 = 워터마크까지 포함해 9:16 영상 카드 오버레이와 같은 그림
        guard let recapMarked = StoryExporter.recapSegments(
            month: month, items: items, settings: StoryExporter.RecapSettings(includeIntro: false)
        )[1].overlay.flatMap({ SelfTestPixels($0) }),
              let cardMarked = StampRenderer.exportOverlayImage(cutStamps, context: items[1].context ?? context, watermark: true, canvasSize: canvas)
                .flatMap({ SelfTestPixels($0) })
        else { return "recap overlay with watermark" }
        for y in stride(from: Int(watermarkArea.minY), to: 1920, by: 3) {
            for x in stride(from: Int(watermarkArea.minX), to: 1080, by: 3) {
                let a = recapMarked.pixel(x, y), b = cardMarked.pixel(x, y)
                guard abs(a.r - b.r) <= 2, abs(a.a - b.a) <= 2 else { return "recap watermark differs from card at (\(x),\(y))" }
            }
        }
        // 스티커 표시를 끄면 스탬프(날짜 스탬프 포함)가 모두 빠진다
        guard let stampsOff = StoryExporter.recapSegments(
            month: month, items: items, settings: StoryExporter.RecapSettings(includeIntro: false, showStamps: false)
        )[1].overlay.flatMap({ SelfTestPixels($0) }), stampsOff.maxAlpha(in: CGRect(x: 0, y: 0, width: 1080, height: watermarkArea.minY)) == 0
        else { return "stamps should be hidden when the option is off" }
        return nil
    }

    /// 알파 200 넘는 픽셀을 감싸는 사각형 (2픽셀 간격으로 훑는다)
    private static func opaqueBounds(_ p: SelfTestPixels) -> CGRect? {
        var minX = Int.max, minY = Int.max, maxX = -1, maxY = -1
        for y in stride(from: 0, to: p.height, by: 2) {
            for x in stride(from: 0, to: p.width, by: 2) where p.pixel(x, y).a > 200 {
                minX = min(minX, x); maxX = max(maxX, x)
                minY = min(minY, y); maxY = max(maxY, y)
            }
        }
        guard maxX >= 0 else { return nil }
        return CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
    }

    private static func countPixels(_ p: SelfTestPixels, in rect: CGRect, where test: (SelfTestPixels.Pixel) -> Bool) -> Int {
        var count = 0
        let x0 = max(0, Int(rect.minX)), x1 = min(p.width, Int(rect.maxX))
        let y0 = max(0, Int(rect.minY)), y1 = min(p.height, Int(rect.maxY))
        guard x0 < x1, y0 < y1 else { return 0 }
        for y in stride(from: y0, to: y1, by: 2) {
            for x in stride(from: x0, to: x1, by: 2) where test(p.pixel(x, y)) {
                count += 1
            }
        }
        return count
    }

    // MARK: - 스탬프 바꾸기 저장

    static func stampUpdateRoundTrip() async -> String? {
        let root = makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        do {
            let store = CutStore(repository: try JSONCutRepository(rootURL: root))
            let cut = try await store.save(CutDraft(
                day: CutDay.today(), source: .photo(solidImage(width: 300, height: 400, color: probeColor)), category: nil, stamps: []
            ))
            // 여러 개 (순서 · 자유 위치 · 크기 · 회전) 저장 → 다시 열어도 그대로
            let newStamps = [
                StampSelection(presetID: "ko.ounwan", tone: .black, position: .topTrailing),
                StampSelection(presetID: "date.enShort", tone: .white, position: .bottomLeading, x: 0.3, y: 0.55, scale: 1.5, rotation: 0.3),
                StampSelection(presetID: "sp.tennis.racket", tone: .white, position: .bottomLeading, x: 0.72, y: 0.4, scale: 0.8, rotation: -0.5),
            ]
            try store.updateStamps(of: cut, to: newStamps)
            let reopened = CutStore(repository: try JSONCutRepository(rootURL: root))
            guard reopened.cut(on: CutDay.today())?.stamps == newStamps else { return "stamps not persisted" }
            guard reopened.cut(on: CutDay.today())?.media == cut.media else { return "media changed by stamp update" }
            // 하나 지우기
            try reopened.updateStamps(of: cut, to: Array(newStamps.dropFirst()))
            guard CutStore(repository: try JSONCutRepository(rootURL: root)).cut(on: CutDay.today())?.stamps == Array(newStamps.dropFirst()) else {
                return "single stamp removal not persisted"
            }
            try reopened.updateStamps(of: cut, to: [])
            guard CutStore(repository: try JSONCutRepository(rootURL: root)).cut(on: CutDay.today())?.stamps.isEmpty == true else {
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
                stamps: [StampSelection(presetID: "en.done", tone: .white, position: .topLeading)],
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
            // 아래쪽에는 오른쪽 아래 워터마크만 있다
            guard !p.containsNearWhite(in: CGRect(x: 0, y: 1200, width: 1080, height: 720), excluding: watermarkArea) else { return "stamp drawn at bottom" }
            guard p.containsNearWhite(in: watermarkArea), p.contains(in: watermarkArea, where: isLime) else { return "photo card watermark missing" }
            return nil
        } catch {
            return "error \(error)"
        }
    }

    /// 스탬프 없이 9:16 카드를 저장한다 (새 컷은 스탬프 0개로 시작한다): 사진만 꽉 채운다
    static func emptyStampCardExport() async -> String? {
        do {
            let output = try await StoryExporter.exportCard(
                .photo(solidImage(width: 800, height: 600, color: probeColor)),
                stamps: [],
                context: StampContext(day: probeDay, countInMonth: 1, category: nil)
            )
            defer { try? FileManager.default.removeItem(at: output.url.deletingLastPathComponent()) }
            guard !output.isVideo else { return "not a photo card" }
            guard let image = UIImage(contentsOfFile: output.url.path), let p = SelfTestPixels(image) else { return "unreadable" }
            guard p.width == 1080, p.height == 1920 else { return "card size \(p.width)x\(p.height)" }
            // 스탬프는 없고, 오른쪽 아래 워터마크(흰 글자 · 라임 프레임)만 있다
            guard !p.containsNearWhite(in: CGRect(x: 0, y: 0, width: 1080, height: 1920), excluding: watermarkArea) else { return "stamp drawn without stamps" }
            guard p.containsNearWhite(in: watermarkArea), p.contains(in: watermarkArea, where: isLime) else { return "watermark missing on empty-stamp card" }
            // 워터마크를 끄면(유료 해제) 사진만
            let clean = try await StoryExporter.exportCard(
                .photo(solidImage(width: 800, height: 600, color: probeColor)),
                stamps: [],
                context: StampContext(day: probeDay, countInMonth: 1, category: nil),
                watermark: false
            )
            defer { try? FileManager.default.removeItem(at: clean.url.deletingLastPathComponent()) }
            guard let cleanImage = UIImage(contentsOfFile: clean.url.path), let c = SelfTestPixels(cleanImage) else { return "unreadable clean card" }
            guard !c.containsNearWhite(in: CGRect(x: 0, y: 0, width: 1080, height: 1920)), !c.contains(in: watermarkArea, where: isLime) else {
                return "watermark drawn while turned off"
            }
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
                stamps: [StampSelection(presetID: "en.daycut", tone: .white, position: .topTrailing)],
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
            guard !frame.containsNearWhite(in: CGRect(x: 0, y: 1200, width: 1080, height: 720), excluding: watermarkArea) else { return "stamp flipped to bottom" }
            guard frame.containsNearWhite(in: watermarkArea) else { return "video card watermark missing bottom-right" }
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
            // 사진 컷: 새 컷 기본 스탬프(왼쪽 아래 작은 날짜) 그대로
            let photoDay = CutDay(year: 2026, month: 12, day: 3)
            guard let badge1 = StampRenderer.recapOverlayImage(
                StampSelection.newCutDefaults, context: StampContext(day: photoDay, countInMonth: 1, category: nil), canvasSize: canvas
            ) else { return "default date stamp overlay missing" }
            // 영상 컷: 기본 날짜 스탬프 + 편집기에서 오른쪽 위로 옮기고 키우고 돌린 스탬프 (실제 앱과 같은 recapSegments 경로)
            let recapStamp = StampSelection(presetID: "en.noZeroDay", tone: .white, position: .bottomLeading, x: 0.72, y: 0.2, scale: 1.3, rotation: 0.35)
            let recapItem = StoryExporter.RecapItem(
                day: probeDay, kind: .video, fileURL: source, duration: 4,
                stamps: StampSelection.newCutDefaults + [recapStamp], context: StampContext(day: probeDay, countInMonth: 2, category: nil)
            )
            let itemSegments = StoryExporter.recapSegments(
                month: month, items: [recapItem],
                settings: StoryExporter.RecapSettings(includeIntro: false, showStamps: true)
            )
            guard itemSegments.count == 1, let badge2 = itemSegments.first?.overlay else { return "recap segment overlay missing" }
            // 스티커 표시를 끄고 워터마크도 없으면 오버레이가 없다 (날짜만 따로 남지 않는다)
            guard StoryExporter.recapSegments(month: month, items: [recapItem], settings: StoryExporter.RecapSettings(
                includeIntro: false, showStamps: false
            ), watermark: false).first?.overlay == nil else { return "recap overlay should be off" }
            guard let stampsPixels = SelfTestPixels(badge2),
                  stampsPixels.maxAlpha(in: CGRect(x: 0, y: 1450, width: 800, height: 260)) > 200,
                  stampsPixels.maxAlpha(in: CGRect(x: 560, y: 200, width: 520, height: 400)) > 200
            else { return "recap overlay should carry the date stamp and the moved stamp" }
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
            guard videoFrame.containsNearWhite(in: CGRect(x: 560, y: 200, width: 520, height: 400)) else { return "moved stamp missing on recap video" }
            guard videoFrame.containsNearWhite(in: watermarkArea) else { return "watermark missing on recap video" }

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
    /// `excluding` 사각형 안 픽셀은 건너뛰고 흰 픽셀을 찾는다 (워터마크 자리 빼고 보기)
    func containsNearWhite(in rect: CGRect, excluding hole: CGRect) -> Bool {
        let x0 = max(0, Int(rect.minX)), x1 = min(width, Int(rect.maxX))
        let y0 = max(0, Int(rect.minY)), y1 = min(height, Int(rect.maxY))
        guard x0 < x1, y0 < y1 else { return false }
        for y in stride(from: y0, to: y1, by: 2) {
            for x in stride(from: x0, to: x1, by: 2) where !hole.contains(CGPoint(x: x, y: y)) {
                let p = pixel(x, y)
                if p.a > 200 && p.r > 225 && p.g > 225 && p.b > 225 { return true }
            }
        }
        return false
    }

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
