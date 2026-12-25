import UIKit

#if DEBUG
/// 자체 점검 (DEBUG 전용) — 프레임 스탬프 3종 (에디토리얼 · 스포츠 데이터 · 레트로 필름).
///
/// 모델(프리셋 id · PRO 표시 · 탭 제외) · 글자 형식 · 빈 값 생략 · 워터마크 대신 표기 · 자리(픽셀)를 확인하고,
/// 밝은 · 어두운 점검용 화면 위에 그린 1080×1920 PNG 를 남긴다 (CI 가 DAYCUT_EXPORT_DIR 를 줄 때만).
/// 점검용 배경은 코드로 그린 추상 그림이고, 운동 데이터(TIME · CALORIES · BPM)는 예시 값이다 — 앱 실행 경로에서는 쓰지 않는다.
extension DebugSelfTest {
    private static let frameCanvas = StampRenderer.referenceSize
    private static let frameDay = CutDay(year: 2026, month: 12, day: 25)

    private static func frameClock(_ hour: Int, _ minute: Int) -> Date {
        Calendar.daycut.date(from: DateComponents(year: 2026, month: 12, day: 25, hour: hour, minute: minute)) ?? Date()
    }

    private static func frameStamp(_ frame: StampFrame, ink: StampInk = StampInk(.white)) -> StampSelection {
        var stamp = StampSelection(presetID: frame.presetID, tone: .white, position: .topLeading)
        stamp.ink = ink
        return stamp
    }

    private static func isFrameLime(_ p: SelfTestPixels.Pixel) -> Bool {
        p.a > 200 && p.r > 170 && p.g > 225 && p.b < 80
    }

    private static func isFrameAmber(_ p: SelfTestPixels.Pixel) -> Bool {
        p.a > 200 && p.r > 225 && p.g > 125 && p.g < 200 && p.b < 110
    }

    private static func isFrameRec(_ p: SelfTestPixels.Pixel) -> Bool {
        p.a > 200 && p.r > 225 && p.g < 120 && p.b < 110
    }

    static func frameStampChecks() -> String? {
        // 모델: 프리셋 id(저장 파일에 들어간다) · PRO 표시 · 탭에서 빠짐 · 잠금은 아직 꺼짐
        guard StampPreset.frames.map(\.id) == ["frame.editorial", "frame.sportsData", "frame.retroFilm"] else {
            return "frame preset ids \(StampPreset.frames.map(\.id))"
        }
        guard StampPreset.frames.allSatisfy({ $0.isPro && $0.group == .frame && $0.frame != nil }) else { return "frame presets not pro/frame" }
        guard StampPreset.all.filter(\.isPro).map(\.id) == StampPreset.frames.map(\.id) else { return "only frames should be pro" }
        guard !FeatureFlags.proStampLock else { return "pro lock should be off until StoreKit" }
        guard !StampPreset.Group.tabs.contains(.frame), StampPreset.Group.tabs.count == 5 else { return "frame should not be a tab" }
        guard StampFrame(presetID: "frame.retroFilm") == .retroFilm, StampFrame(presetID: "en.done") == nil,
              StampFrame(presetID: "frame.unknown") == nil
        else { return "frame preset id parsing" }
        let titles = StampFrame.allCases.map(\.title)
        guard titles == ["에디토리얼", "스포츠 데이터", "레트로 필름"] else { return "frame titles \(titles)" }

        // 스포츠 데이터 숫자 · 종목은 굵은 기울임 (기울임을 붙여도 굵기가 남는다)
        let number = FrameFont.italic(200, weight: .black)
        guard number.fontDescriptor.symbolicTraits.contains(.traitItalic), FrameFont.weight(of: number) > UIFont.Weight.bold.rawValue else {
            return "sports number font not heavy italic: weight \(FrameFont.weight(of: number))"
        }

        // 그림 속 글자 형식 (화면 언어와 상관없이 영어 · 숫자)
        guard FrameFormat.editorialDate(frameDay) == "DEC 25, 2026" else { return "editorial date \(FrameFormat.editorialDate(frameDay))" }
        guard FrameFormat.filmDate(frameDay) == "'26 12 25" else { return "film date \(FrameFormat.filmDate(frameDay))" }
        guard FrameFormat.time12(frameClock(8, 30)) == "08:30 AM", FrameFormat.time12(frameClock(16, 45)) == "04:45 PM" else {
            return "12h time \(FrameFormat.time12(frameClock(8, 30)))"
        }
        guard FrameFormat.time24(frameClock(16, 45)) == "16:45" else { return "24h time \(FrameFormat.time24(frameClock(16, 45)))" }
        guard FrameFormat.minutes(90 * 60) == "90 MIN", FrameFormat.clock(45 * 60 + 12) == "45:12", FrameFormat.clock(5400) == "1:30:00" else {
            return "duration formats"
        }

        // 데이터 행: 값 있는 칸만 (HealthKit 대비 슬롯). 지금 앱(운동 데이터 없음)은 날짜 · 시작 시각으로 채운다
        let base = StampContext(day: frameDay, countInMonth: 11, category: .tennis)
        var timed = base
        timed.time = frameClock(8, 30)
        var full = timed
        full.metrics = WorkoutMetrics(duration: 5400, activeCalories: 612, averageHeartRate: 148)
        var partial = timed
        partial.metrics = WorkoutMetrics(activeCalories: 300)
        guard FrameFormat.dataSlots(base).map(\.label) == ["DATE"],
              FrameFormat.dataSlots(timed).map(\.label) == ["DATE", "START"],
              FrameFormat.dataSlots(timed).map(\.value) == ["DEC 25", "08:30"],
              FrameFormat.dataSlots(full).map(\.label) == ["TIME", "CALORIES", "BPM"],
              FrameFormat.dataSlots(full).map(\.value) == ["1:30:00", "612", "148"],
              FrameFormat.dataSlots(partial).map(\.label) == ["CALORIES"],
              WorkoutMetrics.empty.isEmpty, !full.metrics.isEmpty
        else { return "data slots" }

        // 기록 시각: 그날 남긴 컷만 (지난 날짜를 나중에 남기면 시각 칸이 빠진다)
        let media = CutMedia(kind: .photo, filePath: "x.jpg", thumbnailPath: "x-thumb.jpg", duration: 0, hasAudio: false, pixelWidth: 1, pixelHeight: 1)
        let sameDay = WorkoutCut(day: frameDay, media: media, createdAt: frameClock(8, 30))
        let lateEntry = WorkoutCut(day: CutDay(year: 2026, month: 12, day: 20), media: media, createdAt: frameClock(8, 30))
        guard sameDay.recordedTime == frameClock(8, 30), lateEntry.recordedTime == nil else { return "recorded time" }

        // 프레임은 조각(옮기는 스탬프)이 아니고, 붙이면 기본 워터마크 대신 자체 DAYCUT 표기
        let editorial = frameStamp(.editorial)
        guard StampRenderer.block(for: editorial, context: timed, scale: 1) == nil,
              StampRenderer.piece(for: editorial, context: timed, canvasScale: 1, pixelScale: 1) == nil
        else { return "frame should not render as a movable piece" }
        guard !StampRenderer.showsDefaultWatermark([StampSelection.default, editorial]),
              StampRenderer.showsDefaultWatermark([StampSelection.default]), StampRenderer.showsDefaultWatermark([])
        else { return "watermark rule" }

        let watermarkBox = StampRenderer.watermarkRect(canvasSize: frameCanvas).insetBy(dx: -14, dy: -14)
        var overlays: [StampFrame: SelfTestPixels] = [:]
        for frame in StampFrame.allCases {
            guard let image = StampRenderer.exportOverlayImage([frameStamp(frame)], context: timed, watermark: true, canvasSize: frameCanvas),
                  let pixels = SelfTestPixels(image)
            else { return "\(frame.rawValue) overlay missing" }
            guard pixels.width == 1080, pixels.height == 1920 else { return "\(frame.rawValue) overlay size \(pixels.width)x\(pixels.height)" }
            // 기본 워터마크(라임 테두리)는 없다
            guard !pixels.contains(in: watermarkBox, where: isFrameLime) else { return "\(frame.rawValue) carries the default watermark" }
            // 자체 DAYCUT 표기는 있다 (에디토리얼 · 스포츠: 오른쪽 아래 / 레트로: 왼쪽 아래)
            let brandArea = frame == .retroFilm
                ? CGRect(x: 80, y: 1560, width: 500, height: 120)
                : CGRect(x: 700, y: 1600, width: 320, height: 90)
            guard pixels.containsNearWhite(in: brandArea) else { return "\(frame.rawValue) DAYCUT mark missing" }
            // 인스타 스토리 위 · 아래 UI 자리(위 140 · 아래 200)에는 글자를 두지 않는다 (스포츠 데이터 그라데이션은 예외)
            if frame != .sportsData {
                guard pixels.maxAlpha(in: CGRect(x: 0, y: 0, width: 1080, height: 140)) < 40,
                      pixels.maxAlpha(in: CGRect(x: 0, y: 1720, width: 1080, height: 200)) < 40
                else { return "\(frame.rawValue) draws in the story UI area" }
            }
            overlays[frame] = pixels
        }

        // 자리: 에디토리얼 왼쪽 위 날짜 · DAY N + 왼쪽 아래 메타
        guard let e = overlays[.editorial],
              e.containsNearWhite(in: CGRect(x: 72, y: 160, width: 520, height: 70)),
              e.containsNearWhite(in: CGRect(x: 72, y: 240, width: 520, height: 140)),
              e.containsNearWhite(in: CGRect(x: 72, y: 1620, width: 520, height: 60))
        else { return "editorial layout" }
        // 스포츠 데이터: 라임 세로 바 · 큰 숫자 · 아래 그라데이션(위쪽은 투명)
        guard let s = overlays[.sportsData],
              s.contains(in: CGRect(x: 70, y: 180, width: 16, height: 200), where: isFrameLime),
              s.containsNearWhite(in: CGRect(x: 100, y: 170, width: 400, height: 180)),
              s.pixel(540, 1900).a > 100, s.pixel(540, 1000).a < 10
        else { return "sports data layout" }
        // 레트로 필름: 모서리 브래킷 · REC 점 · 앰버 날짜
        guard let r = overlays[.retroFilm],
              r.maxAlpha(in: CGRect(x: 90, y: 147, width: 20, height: 6)) > 200,
              r.maxAlpha(in: CGRect(x: 1017, y: 1640, width: 6, height: 30)) > 200,
              r.contains(in: CGRect(x: 100, y: 190, width: 40, height: 50), where: isFrameRec),
              r.contains(in: CGRect(x: 600, y: 1560, width: 420, height: 110), where: isFrameAmber)
        else { return "retro film layout" }

        // 빈 값은 빠진다: 종목 · 시각 · 데이터가 없으면 에디토리얼 왼쪽 아래 메타 줄이 없다
        let bare = StampContext(day: frameDay, countInMonth: 1, category: nil)
        guard let bareImage = StampRenderer.exportOverlayImage([editorial], context: bare, watermark: true, canvasSize: frameCanvas),
              let bareEditorial = SelfTestPixels(bareImage),
              bareEditorial.maxAlpha(in: CGRect(x: 0, y: 1540, width: 640, height: 180)) < 10
        else { return "editorial meta should be omitted without values" }

        // 편집 캔버스 크기(작은 9:16)에서도 같은 비율 자리
        guard let small = StampRenderer.exportOverlayImage([frameStamp(.sportsData)], context: timed, watermark: false, canvasSize: CGSize(width: 540, height: 960)),
              let smallPixels = SelfTestPixels(small),
              smallPixels.width == 540,
              smallPixels.contains(in: CGRect(x: 35, y: 90, width: 8, height: 100), where: isFrameLime)
        else { return "frame does not scale with the canvas" }

        // 밝은 · 어두운 화면 가독성: 흰 글자 + 밝은 화면은 어두운 그림자 테가 생기고, 블랙을 고르면 짙은 글자가 된다
        for frame in StampFrame.allCases {
            let area = frameTextArea(frame)
            guard let dark = SelfTestPixels(framePreview(frame, context: timed, background: .dark, ink: StampInk(.white))),
                  dark.containsNearWhite(in: area)
            else { return "\(frame.rawValue) not legible on dark footage" }
            guard let bright = SelfTestPixels(framePreview(frame, context: timed, background: .bright, ink: StampInk(.white))),
                  // 점검용 밝은 배경은 어디나 RGB 합 670 이상 → 그보다 확실히 어두운 점 = 그림자 테
                  bright.contains(in: area, where: { $0.r + $0.g + $0.b < 3 * 215 })
            else { return "\(frame.rawValue) white text has no shadow on bright footage" }
            guard let brightBlack = SelfTestPixels(framePreview(frame, context: timed, background: .bright, ink: StampInk(.black))),
                  brightBlack.contains(in: area, where: { $0.r < 60 && $0.g < 60 && $0.b < 60 })
            else { return "\(frame.rawValue) black text missing on bright footage" }
        }

        exportFramePreviews(timed: timed, full: full)
        return nil
    }

    /// 프레임마다 글자가 꼭 있는 곳 (가독성 점검)
    private static func frameTextArea(_ frame: StampFrame) -> CGRect {
        switch frame {
        case .editorial: return CGRect(x: 72, y: 240, width: 520, height: 140)
        case .sportsData: return CGRect(x: 100, y: 170, width: 400, height: 180)
        case .retroFilm: return CGRect(x: 80, y: 1560, width: 500, height: 120)
        }
    }

    private enum FrameBackground: String {
        case dark
        case bright
    }

    /// 점검용 9:16 화면(코드로 그린 추상 그림) 위에 프레임을 그린 1080×1920 그림
    private static func framePreview(_ frame: StampFrame, context: StampContext, background: FrameBackground, ink: StampInk) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: frameCanvas, format: format).image { ctx in
            let cg = ctx.cgContext
            let space = CGColorSpaceCreateDeviceRGB()
            let stops: [UIColor] = background == .dark
                ? [UIColor(red: 0.07, green: 0.09, blue: 0.15, alpha: 1), UIColor(red: 0.16, green: 0.17, blue: 0.2, alpha: 1)]
                : [UIColor(red: 0.8, green: 0.89, blue: 0.97, alpha: 1), UIColor(red: 0.97, green: 0.95, blue: 0.91, alpha: 1)]
            if let gradient = CGGradient(colorsSpace: space, colors: stops.map(\.cgColor) as CFArray, locations: [0, 1]) {
                cg.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: frameCanvas.height), options: [])
            }
            // 화면 느낌을 내는 흐린 빛 덩어리 몇 개 (밝은 화면은 흰 벽 · 하늘, 어두운 화면은 조명)
            let blobs: [(CGPoint, CGFloat, UIColor)] = background == .dark
                ? [(CGPoint(x: 820, y: 420), 260, UIColor(red: 0.95, green: 0.75, blue: 0.4, alpha: 0.35)),
                   (CGPoint(x: 200, y: 1300), 320, UIColor(red: 0.3, green: 0.5, blue: 0.8, alpha: 0.3))]
                : [(CGPoint(x: 300, y: 380), 340, UIColor(white: 1, alpha: 0.9)),
                   (CGPoint(x: 800, y: 1500), 380, UIColor(red: 1, green: 0.98, blue: 0.94, alpha: 0.9))]
            for (center, radius, color) in blobs {
                let colors = [color.cgColor, color.withAlphaComponent(0).cgColor] as CFArray
                if let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0, 1]) {
                    cg.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
                }
            }
            StampRenderer.drawStamps([frameStamp(frame, ink: ink)], context: context, canvasSize: frameCanvas)
        }
    }

    /// frame-<종류>-<배경>.png 를 남긴다 (screenshots 브랜치에서 눈으로 확인)
    private static func exportFramePreviews(timed: StampContext, full: StampContext) {
        guard let dir = ProcessInfo.processInfo.environment["DAYCUT_EXPORT_DIR"], !dir.isEmpty else { return }
        var retro = timed
        retro.time = frameClock(16, 45)
        var items: [(String, UIImage)] = []
        for frame in StampFrame.allCases {
            let context = frame == .retroFilm ? retro : timed
            items.append(("frame-\(frame.rawValue)-dark", framePreview(frame, context: context, background: .dark, ink: StampInk(.white))))
            items.append(("frame-\(frame.rawValue)-bright", framePreview(frame, context: context, background: .bright, ink: StampInk(.white))))
            items.append(("frame-\(frame.rawValue)-bright-black", framePreview(frame, context: context, background: .bright, ink: StampInk(.black))))
        }
        // 운동 데이터 예시 값 (추후 HealthKit 연결 시 모양)
        items.append(("frame-editorial-sample-metrics", framePreview(.editorial, context: full, background: .dark, ink: StampInk(.white))))
        items.append(("frame-sportsData-sample-metrics", framePreview(.sportsData, context: full, background: .dark, ink: StampInk(.white))))
        for (name, image) in items {
            let url = URL(fileURLWithPath: dir).appendingPathComponent("\(name).png")
            do {
                try image.pngData()?.write(to: url)
                print("[selftest] exported \(url.lastPathComponent)")
            } catch {
                print("[selftest] export \(name) failed: \(error)")
            }
        }
    }
}
#endif
