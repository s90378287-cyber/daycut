import UIKit

#if DEBUG
/// 자체 점검 (DEBUG 전용) — 1.3 운동 기록 스탬프 (`metrics.line` · `metrics.stack` · `metrics.kcal` · `metrics.sport`).
///
/// 모델(프리셋 id · 탭 순서) · 글자 형식(고정 영문 대문자) · 값 있음 / 일부 없음 / 전부 없음(아무것도 그리지 않음) ·
/// 편집기 칩 자리표시 · 캔버스 안내를 픽셀로 확인하고, CI 가 DAYCUT_EXPORT_DIR 를 줄 때 `metrics-stamps.png` 를 남긴다.
/// 운동 값은 점검용 예시다 — 앱 실행 경로에서는 쓰지 않는다.
extension DebugSelfTest {
    private static let metricsCanvas = StampRenderer.referenceSize
    private static let metricsDay = CutDay(year: 2026, month: 12, day: 31)

    private static func metricsContext(_ metrics: WorkoutMetrics, category: WorkoutCategory? = nil, hint: MetricsStampHint = .none) -> StampContext {
        var context = StampContext(day: metricsDay, countInMonth: 7, category: category)
        context.metrics = metrics
        context.metricsHint = hint
        return context
    }

    private static func metricsStamp(_ style: MetricsStampStyle, x: Double = 0.5, y: Double = 0.5) -> StampSelection {
        var stamp = StampSelection(presetID: "metrics.\(style.rawValue)", tone: .white, position: .topLeading)
        stamp.x = x
        stamp.y = y
        return stamp
    }

    /// 불투명한 점 수 (4칸마다 하나씩)
    private static func inkedPixels(_ image: UIImage) -> Int {
        guard let pixels = SelfTestPixels(image) else { return -1 }
        var count = 0
        for y in stride(from: 0, to: pixels.height, by: 4) {
            for x in stride(from: 0, to: pixels.width, by: 4) where pixels.pixel(x, y).a > 40 {
                count += 1
            }
        }
        return count
    }

    static func metricsStampChecks() -> String? {
        // MARK: 모델 — 프리셋 id 는 저장 파일에 들어간다 · 탭은 날짜 다음 · 화면 id stamp.group.metrics
        let ids = StampPreset.metrics.map(\.id)
        guard ids == ["metrics.line", "metrics.stack", "metrics.kcal", "metrics.sport"] else { return "metrics ids \(ids)" }
        guard StampPreset.metrics.allSatisfy({ $0.group == .metrics && $0.metricsStyle != nil && !$0.isSticker && !$0.allowsCustomText && $0.listed }) else {
            return "metrics presets model"
        }
        guard StampPreset.Group.metrics.rawValue == "metrics",
              StampEditorTab.allCases == [.dateSport, .phrase, .metrics, .memo, .sticker], StampEditorTab(group: .metrics) == .metrics
        else { return "metrics tab order \(StampEditorTab.allCases.map(\.rawValue))" }
        guard StampPreset.listed(in: .metrics, selectedID: nil, category: nil).map(\.id) == ids else { return "metrics listed" }

        // MARK: 글자 형식 (화면 언어와 상관없이 영문 대문자)
        guard MetricsStampFormat.duration(6300) == "1H 45M", MetricsStampFormat.duration(7200) == "2H",
              MetricsStampFormat.duration(2700) == "45 MIN", MetricsStampFormat.duration(20) == "1 MIN",
              MetricsStampFormat.duration(3590) == "1H"
        else { return "metrics duration \(MetricsStampFormat.duration(6300)) \(MetricsStampFormat.duration(2700))" }
        guard MetricsStampFormat.calories(668) == "668 KCAL", MetricsStampFormat.heartRate(137) == "137 BPM" else { return "metrics units" }

        let full = WorkoutMetrics(duration: 6300, activeCalories: 668, averageHeartRate: 137, activityType: 0, activityName: "TENNIS")
        let partial = WorkoutMetrics(activeCalories: 300)
        let nameOnly = WorkoutMetrics(activityName: "DANCE")
        let fullContext = metricsContext(full)
        guard MetricsStampFormat.summary(fullContext) == "TENNIS · 1H 45M · 668 KCAL · 137 BPM" else {
            return "metrics summary \(MetricsStampFormat.summary(fullContext) ?? "nil")"
        }
        // 1.2 에 불러와 이름이 없는 기록: 숫자가 있으면 컷 종목 영문 이름, 숫자도 이름도 없으면 그리지 않는다
        guard MetricsStampFormat.summary(metricsContext(partial, category: .running)) == "\(WorkoutCategory.running.englishTitle) · 300 KCAL",
              MetricsStampFormat.summary(metricsContext(partial)) == "300 KCAL",
              MetricsStampFormat.summary(metricsContext(nameOnly)) == "DANCE",
              MetricsStampFormat.summary(metricsContext(.empty, category: .tennis)) == nil,
              MetricsStampFormat.summary(metricsContext(WorkoutMetrics(duration: 0, activeCalories: 0))) == nil
        else { return "metrics partial summary" }
        guard MetricsStampFormat.values(fullContext)?.hero?.number == "668",
              MetricsStampFormat.values(metricsContext(WorkoutMetrics(averageHeartRate: 120)))?.hero?.unit == "BPM",
              MetricsStampFormat.values(metricsContext(WorkoutMetrics(duration: 2700)))?.hero?.number == "45"
        else { return "metrics hero" }

        // MARK: 그리기 — 값 있음 · 일부 없음은 그린다, 전부 없음은 아무것도 그리지 않는다 (내보내기 · 영상 · 상세)
        for style in MetricsStampStyle.allCases {
            let stamp = metricsStamp(style)
            for (label, context) in [("full", fullContext), ("partial", metricsContext(partial)), ("name", metricsContext(nameOnly))] {
                let image = StampRenderer.overlayImage([stamp], context: context, canvasSize: metricsCanvas)
                guard inkedPixels(image) > 40 else { return "metrics \(style.rawValue) \(label) not drawn" }
            }
            let empty = metricsContext(.empty, category: .tennis)
            guard StampRenderer.block(for: stamp, context: empty, scale: 1) == nil,
                  inkedPixels(StampRenderer.overlayImage([stamp], context: empty, canvasSize: metricsCanvas)) == 0,
                  StampRenderer.exportOverlayImage([stamp], context: empty, watermark: false, canvasSize: metricsCanvas)
                    .map(inkedPixels) ?? 0 == 0
            else { return "metrics \(style.rawValue) drew without data" }
            // 편집기: 칩은 흐린 자리표시, 캔버스는 흐린 안내 문구 (값이 없을 때만)
            guard StampRenderer.block(for: stamp, context: metricsContext(.empty, hint: .sample), scale: 1) != nil,
                  StampRenderer.block(for: stamp, context: metricsContext(.empty, hint: .guide), scale: 1) != nil,
                  StampRenderer.blockThumbnail(for: StampPreset.metrics[0], context: metricsContext(.empty, hint: .sample), tone: .white, height: 40) != nil
            else { return "metrics \(style.rawValue) editor hint" }
        }
        // 양식마다 모양이 다르다 (크기로 구분)
        let sizes = MetricsStampStyle.allCases.compactMap { StampRenderer.block(for: metricsStamp($0), context: fullContext, scale: 1)?.size }
        guard sizes.count == 4, Set(sizes.map { "\(Int($0.width))x\(Int($0.height))" }).count == 4 else { return "metrics styles look alike \(sizes)" }
        // 값이 있으면 편집기 안내 대신 실제 값 (같은 크기)
        var guided = fullContext
        guided.metricsHint = .guide
        guard StampRenderer.block(for: metricsStamp(.line), context: guided, scale: 1)?.size == sizes[0] else { return "metrics guide with data" }

        exportMetricsPreview(full: fullContext, partial: metricsContext(partial, category: .running))
        return nil
    }

    /// metrics-stamps.png: 어두운 바탕에 네 양식(값 있음) + 일부 값 (screenshots 브랜치에서 눈으로 확인)
    private static func exportMetricsPreview(full: StampContext, partial: StampContext) {
        guard let dir = ProcessInfo.processInfo.environment["DAYCUT_EXPORT_DIR"], !dir.isEmpty else { return }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: metricsCanvas, format: format).image { ctx in
            UIColor(red: 0.12, green: 0.14, blue: 0.18, alpha: 1).setFill()
            ctx.fill(CGRect(origin: .zero, size: metricsCanvas))
            let rows: [(MetricsStampStyle, Double)] = [(.line, 0.1), (.stack, 0.27), (.kcal, 0.47), (.sport, 0.67)]
            StampRenderer.drawStamps(rows.map { metricsStamp($0.0, y: $0.1) }, context: full, canvasSize: metricsCanvas)
            StampRenderer.drawStamps([metricsStamp(.line, y: 0.86)], context: partial, canvasSize: metricsCanvas)
        }
        let url = URL(fileURLWithPath: dir).appendingPathComponent("metrics-stamps.png")
        do {
            try image.pngData()?.write(to: url)
            print("[selftest] exported \(url.lastPathComponent)")
        } catch {
            print("[selftest] export metrics-stamps failed: \(error)")
        }
    }
}
#endif
