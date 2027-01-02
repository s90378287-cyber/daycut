import UIKit

#if DEBUG
/// 자체 점검 (DEBUG 전용) — 1.3 한 줄 메모 스탬프 (`memo.plain` · `memo.label` · `memo.quote`).
///
/// 모델(프리셋 id · 탭 순서) · 메모 있음(짧은 한 줄 · 80자 긴 메모 — 세 줄 안) / 없음(아무것도 그리지 않음) ·
/// 편집기 칩 자리표시 · 캔버스 안내를 픽셀로 확인하고, CI 가 DAYCUT_EXPORT_DIR 를 줄 때 `memo-stamps.png` 를 남긴다.
/// 메모 글자는 점검용 예시다 — 앱 실행 경로에서는 쓰지 않는다.
extension DebugSelfTest {
    private static let memoCanvas = StampRenderer.referenceSize
    private static let memoDay = CutDay(year: 2026, month: 12, day: 31)
    private static let memoShortSample = "오늘도 끝까지 달렸다"
    /// 80자를 넘는 예시 → `WorkoutCut.cleanedMemo` 가 80자로 자른다
    private static let memoLongSample = String(repeating: "숨이 차도 마지막 한 바퀴까지 웃으면서 ", count: 5)

    private static func memoContext(_ memo: String?, hint: MetricsStampHint = .none) -> StampContext {
        var context = StampContext(day: memoDay, countInMonth: 3, category: .running)
        context.memo = WorkoutCut.cleanedMemo(memo)
        context.memoHint = hint
        return context
    }

    private static func memoStamp(_ style: MemoStampStyle, tone: StampSelection.Tone = .white, y: Double = 0.5) -> StampSelection {
        var stamp = StampSelection(presetID: "memo.\(style.rawValue)", tone: tone, position: .topLeading)
        stamp.x = 0.5
        stamp.y = y
        return stamp
    }

    /// 불투명한 점 수 (4칸마다 하나씩)
    private static func memoInkedPixels(_ image: UIImage) -> Int {
        guard let pixels = SelfTestPixels(image) else { return -1 }
        var count = 0
        for y in stride(from: 0, to: pixels.height, by: 4) {
            for x in stride(from: 0, to: pixels.width, by: 4) where pixels.pixel(x, y).a > 40 {
                count += 1
            }
        }
        return count
    }

    static func memoStampChecks() -> String? {
        // MARK: 모델 — 프리셋 id 는 저장 파일에 들어간다 · 탭은 운동 기록 다음 · 화면 id stamp.group.memo
        let ids = StampPreset.memoStamps.map(\.id)
        guard ids == ["memo.plain", "memo.label", "memo.quote"] else { return "memo ids \(ids)" }
        guard StampPreset.memoStamps.allSatisfy({ $0.group == .memo && $0.memoStyle != nil && !$0.isSticker && !$0.allowsCustomText && $0.listed }) else {
            return "memo presets model"
        }
        guard StampPreset.Group.memo.rawValue == "memo",
              StampEditorTab.allCases.firstIndex(of: .memo) == StampEditorTab.allCases.firstIndex(of: .metrics).map({ $0 + 1 }),
              StampEditorTab(group: .memo) == .memo,
              StampPreset.listed(in: .memo, selectedID: nil, category: nil).map(\.id) == ids,
              ids.allSatisfy({ StampPreset.preset(id: $0) != nil })
        else { return "memo tab \(StampEditorTab.allCases.map(\.rawValue))" }

        // MARK: 글자 — 메모가 있으면 메모(80자까지), 공백뿐이면 없음
        let long = WorkoutCut.cleanedMemo(memoLongSample) ?? ""
        guard long.count == WorkoutCut.memoLimit,
              StampPreset.memoStamps[0].text(for: memoContext(memoShortSample)) == memoShortSample,
              StampPreset.memoStamps[1].text(for: memoContext(nil)) == MemoStampStyle.label.title,
              StampPreset.memoStamps[2].text(for: memoContext("   ")) == MemoStampStyle.quote.title,
              WorkoutCut.cleanedMemo("  \(memoShortSample)  ") == memoShortSample
        else { return "memo text" }

        // MARK: 그리기 — 짧은 메모 · 80자 메모는 세 양식 모두 그린다, 메모 없음은 아무것도 그리지 않는다
        for style in MemoStampStyle.allCases {
            let stamp = memoStamp(style)
            for (label, context) in [("short", memoContext(memoShortSample)), ("long", memoContext(memoLongSample))] {
                let image = StampRenderer.overlayImage([stamp], context: context, canvasSize: memoCanvas)
                guard memoInkedPixels(image) > 40 else { return "memo \(style.rawValue) \(label) not drawn" }
            }
            // 긴 메모는 줄을 바꿔 높이가 늘고, 캔버스 폭(1080) 안에 들어간다
            guard let short = StampRenderer.block(for: stamp, context: memoContext(memoShortSample), scale: 1)?.size,
                  let wrapped = StampRenderer.block(for: stamp, context: memoContext(memoLongSample), scale: 1)?.size,
                  wrapped.height > short.height, wrapped.width < memoCanvas.width
            else { return "memo \(style.rawValue) wrap" }
            for empty in [memoContext(nil), memoContext("  ")] {
                guard StampRenderer.block(for: stamp, context: empty, scale: 1) == nil,
                      memoInkedPixels(StampRenderer.overlayImage([stamp], context: empty, canvasSize: memoCanvas)) == 0,
                      StampRenderer.exportOverlayImage([stamp], context: empty, watermark: false, canvasSize: memoCanvas)
                        .map(memoInkedPixels) ?? 0 == 0
                else { return "memo \(style.rawValue) drew without memo" }
            }
            // 편집기: 칩은 흐린 "오늘의 한 줄", 캔버스는 흐린 안내 문구 (메모가 없을 때만)
            guard StampRenderer.block(for: stamp, context: memoContext(nil, hint: .sample), scale: 1) != nil,
                  StampRenderer.block(for: stamp, context: memoContext(nil, hint: .guide), scale: 1) != nil,
                  StampRenderer.blockThumbnail(for: StampPreset.memoStamps[0], context: memoContext(nil, hint: .sample), tone: .white, height: 40) != nil
            else { return "memo \(style.rawValue) editor hint" }
            // 메모가 있으면 안내 대신 실제 메모 (같은 크기)
            guard StampRenderer.block(for: stamp, context: memoContext(memoShortSample, hint: .guide), scale: 1)?.size == short
            else { return "memo \(style.rawValue) guide with memo" }
        }
        // 80자 메모는 세 줄 안 (넘으면 글자를 줄인다)
        let fitted = StampRenderer.wrappedText(long, size: 48, minSize: 28, weight: .semibold, maxWidth: 820, alignment: .center, color: .white, scale: 1)
        guard fitted.lineCount <= StampRenderer.memoMaxLines, fitted.lineCount >= 2 else { return "memo long lines \(fitted.lineCount)" }
        // 양식마다 모양이 다르다 (크기로 구분)
        let sizes = MemoStampStyle.allCases.compactMap { StampRenderer.block(for: memoStamp($0), context: memoContext(memoShortSample), scale: 1)?.size }
        guard sizes.count == 3, Set(sizes.map { "\(Int($0.width))x\(Int($0.height))" }).count == 3 else { return "memo styles look alike \(sizes)" }
        // 라벨 바탕: 밝은 글자 → 어두운 바탕, 어두운 글자 → 밝은 바탕
        var white: CGFloat = 0, alpha: CGFloat = 0
        StampRenderer.memoLabelFill(for: .white).getWhite(&white, alpha: &alpha)
        guard white < 0.1, alpha > 0.2 else { return "memo label fill (light ink)" }
        StampRenderer.memoLabelFill(for: .black).getWhite(&white, alpha: &alpha)
        guard white > 0.9, alpha > 0.2 else { return "memo label fill (dark ink)" }

        exportMemoPreview(short: memoContext(memoShortSample), long: memoContext(memoLongSample))
        return nil
    }

    /// memo-stamps.png: 위는 어두운 바탕, 아래는 밝은 바탕에 세 양식(짧은 메모 · 80자 메모) (screenshots 브랜치에서 눈으로 확인)
    private static func exportMemoPreview(short: StampContext, long: StampContext) {
        guard let dir = ProcessInfo.processInfo.environment["DAYCUT_EXPORT_DIR"], !dir.isEmpty else { return }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: memoCanvas, format: format).image { ctx in
            UIColor(red: 0.12, green: 0.14, blue: 0.18, alpha: 1).setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: memoCanvas.width, height: memoCanvas.height / 2))
            UIColor(red: 0.93, green: 0.91, blue: 0.86, alpha: 1).setFill()
            ctx.fill(CGRect(x: 0, y: memoCanvas.height / 2, width: memoCanvas.width, height: memoCanvas.height / 2))
            StampRenderer.drawStamps([memoStamp(.plain, y: 0.06), memoStamp(.label, y: 0.17), memoStamp(.quote, y: 0.3)], context: short, canvasSize: memoCanvas)
            StampRenderer.drawStamps([memoStamp(.label, y: 0.38)], context: long, canvasSize: memoCanvas)
            StampRenderer.drawStamps([memoStamp(.plain, tone: .black, y: 0.54), memoStamp(.quote, tone: .black, y: 0.66)], context: long, canvasSize: memoCanvas)
            StampRenderer.drawStamps([memoStamp(.label, tone: .white, y: 0.84)], context: short, canvasSize: memoCanvas)
        }
        let url = URL(fileURLWithPath: dir).appendingPathComponent("memo-stamps.png")
        do {
            try image.pngData()?.write(to: url)
            print("[selftest] exported \(url.lastPathComponent)")
        } catch {
            print("[selftest] export memo-stamps failed: \(error)")
        }
    }
}
#endif
