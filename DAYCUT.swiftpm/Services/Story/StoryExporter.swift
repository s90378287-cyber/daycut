import AVFoundation
import UIKit

/// 9:16 결과물 만들기
/// - 단일 컷 카드: 사진 → 스탬프들을 얹은 1080×1920 JPEG, 영상 → 스탬프들을 얹은 1080×1920 MP4 (현장 소리 유지)
/// - 월간 결산: 인트로 카드(선택) + 날짜순 컷(사진 1.5초 Ken Burns, 영상은 고른 1~3초) → 1080×1920 MP4
///   컷마다 그 컷의 스탬프(편집기와 같은 위치 · 크기 · 회전 · 순서, 날짜 스탬프 포함)를 얹는다. 날짜를 따로 얹는 옵션은 없다.
/// - 무료 버전 워터마크(`FeatureFlags.exportWatermark`): 내보내는 결과물에만 오른쪽 아래 DAYCUT 표시를 얹는다
///   (사진 카드 · 영상 카드는 스탬프가 없어도, 월간 영상은 인트로를 뺀 컷마다). 원본 · 앱 보관 파일 · 편집 화면에는 없다.
enum StoryExporter {
    /// 단일 컷 카드의 원본
    enum CardSource {
        case photo(UIImage)
        /// 영상 파일과 쓸 구간(초)
        case video(url: URL, start: Double, length: Double)
    }

    struct Output: Identifiable {
        let url: URL
        let isVideo: Bool
        var id: URL { url }
    }

    /// 사진 컷이 월간 영상에서 머무는 시간(초)
    static let photoSeconds = 1.5
    /// 인트로 카드 시간(초)
    static let introSeconds = 1.2

    // MARK: - 단일 컷 카드

    /// - Parameter watermark: 내보내는 결과물에 DAYCUT 워터마크를 얹을지 (무료 버전 기본 켬, `FeatureFlags.exportWatermark`)
    static func exportCard(
        _ source: CardSource, stamps: [StampSelection], context: StampContext,
        watermark: Bool = FeatureFlags.exportWatermark
    ) async throws -> Output {
        let baseName = "DAYCUT-\(context.day.key)"
        switch source {
        case .photo(let image):
            let card = StoryRenderer.photoCard(image, stamps: stamps, context: context, watermark: watermark)
            guard let data = card.jpegData(compressionQuality: 0.92) else {
                throw StoryComposer.ComposeError(reason: "jpeg")
            }
            let url = namedTemporaryURL(baseName, extension: "jpg")
            try data.write(to: url, options: [.atomic])
            return Output(url: url, isVideo: false)

        case .video(let url, let start, let length):
            // 스탬프가 0개여도 워터마크가 켜져 있으면 워터마크만 그린 오버레이를 얹는다
            let overlay = StampRenderer.exportOverlayImage(
                stamps, context: context, watermark: watermark, canvasSize: StoryRenderer.canvasSize
            )
            let range = CMTimeRange(
                start: CMTime(seconds: max(0, start), preferredTimescale: 600),
                duration: CMTime(seconds: max(0.1, length), preferredTimescale: 600)
            )
            let output = namedTemporaryURL(baseName, extension: "mp4")
            try await StoryComposer.export(
                [StoryComposer.Segment(media: .video(url: url, timeRange: range), overlay: overlay)],
                options: StoryComposer.Options(transition: .cut, audio: .original),
                to: output
            )
            return Output(url: output, isVideo: true)
        }
    }

    // MARK: - 월간 결산

    struct RecapSettings {
        var includeIntro = true
        /// 컷마다 붙였던 스탬프 · 스티커를 그대로 얹는다 (기본 켬. 끄면 날짜만)
        var showStamps = true
        var transition: StoryComposer.Transition = .crossfade
        var audio: RecapAudioMode = .original
    }

    /// 월간 영상 품질. 앱은 늘 `.full`(1080×1920 · 30fps · 사진 1.5초 · 현장 소리).
    /// `.fastPreview` 는 DEBUG 빌드 UI 테스트 전용(`-fastRecapExport YES`, `LaunchOptions.fastRecapExport`):
    /// 느린 시뮬레이터(CPU 렌더러)에서 긴 렌더링을 기다리지 않도록 432×768 · 15fps · 클립마다 0.5초 · 무음으로 만든다.
    /// 화면 흐름(만들기 → 진행 → 사진첩 저장 · SNS 공유)은 같다. 자체 점검은 이 값을 쓰지 않는다.
    enum RecapQuality {
        case full
        case fastPreview
    }

    /// 클립 길이 (인트로 · 사진 · 영상 최대 길이)
    struct RecapTiming {
        var intro: Double
        var photo: Double
        /// 영상 컷을 앞에서부터 이 길이까지만 쓴다 (nil 이면 고른 구간 전체)
        var videoLimit: Double?

        static let full = RecapTiming(intro: introSeconds, photo: photoSeconds, videoLimit: nil)
        static let fastPreview = RecapTiming(intro: 0.5, photo: 0.5, videoLimit: 0.5)
    }

    /// `.fastPreview` 렌더 크기 (1080×1920 의 0.4배, 9:16). 가로 · 세로 모두 16의 배수라 H.264 매크로블록에 딱 맞는다
    /// (예전 360×640 은 가로가 16의 배수가 아니었다. 그 크기로 시뮬레이터에서 디코딩이 한 번 -11821 로 실패해 맞춰 두었다 — 원인으로 확정된 것은 아니다).
    static let fastPreviewRenderSize = CGSize(width: 432, height: 768)

    /// 월간 영상에 들어갈 컷 하나 (화면 쪽에서 파일 주소까지 정해서 넘긴다)
    struct RecapItem {
        var day: CutDay
        var kind: CutMedia.Kind
        var fileURL: URL
        var duration: Double
        /// 그 컷에 붙인 스탬프 (레이어 순서 그대로)
        var stamps: [StampSelection] = []
        /// 스탬프 글자(이번 달 N번째 · 종목)를 만들 정보
        var context: StampContext? = nil
        /// 인트로 카드 배경으로 쓸 그 컷의 썸네일 (1.4, 없으면 nil)
        var coverURL: URL? = nil
    }

    /// 한 달 치 컷 → 월간 영상 재료. 스탬프 글자의 "이번 달 N번째"는 그달 날짜순 순번이다.
    static func recapItems(for cuts: [WorkoutCut], fileURL: (String) -> URL?) -> [RecapItem] {
        var countByMonth: [CutMonth: Int] = [:]
        return cuts.sorted { $0.day < $1.day }.compactMap { cut in
            let count = (countByMonth[cut.day.cutMonth] ?? 0) + 1
            countByMonth[cut.day.cutMonth] = count
            guard let url = fileURL(cut.media.filePath) else { return nil }
            return RecapItem(
                day: cut.day,
                kind: cut.media.kind,
                fileURL: url,
                duration: cut.media.duration,
                stamps: cut.stamps,
                context: StampContext(
                    day: cut.day, countInMonth: count, category: cut.category, time: cut.recordedTime, metrics: cut.stampMetrics,
                    memo: cut.stampMemo
                ),
                coverURL: fileURL(cut.media.thumbnailPath)
            )
        }
    }

    /// 예상 길이(초): 인트로 + 컷들 - 디졸브 겹침
    static func estimatedSeconds(_ items: [RecapItem], settings: RecapSettings) -> Double {
        var durations = items.map { $0.kind == .photo ? photoSeconds : max($0.duration, 0.1) }
        if settings.includeIntro { durations.insert(introSeconds, at: 0) }
        guard !durations.isEmpty else { return 0 }
        let overlap = durations.count > 1 ? min(settings.transition.seconds, (durations.min() ?? 0) / 3) : 0
        return durations.reduce(0, +) - overlap * Double(durations.count - 1)
    }

    /// - Parameters:
    ///   - watermark: 사진 · 영상 컷마다 DAYCUT 워터마크를 얹을지. 인트로 카드에는 이미 "DAYCUT." 글자가 있어 얹지 않는다.
    ///   - canvasSize: 인트로 카드 · 스탬프 오버레이를 그릴 크기 (기본 1080×1920)
    ///   - timing: 클립 길이 (기본 `.full`)
    static func recapSegments(
        month: CutMonth, items: [RecapItem], settings: RecapSettings,
        watermark: Bool = FeatureFlags.exportWatermark,
        canvasSize: CGSize = StoryRenderer.canvasSize,
        timing: RecapTiming = .full
    ) -> [StoryComposer.Segment] {
        recapSegments(
            period: RecapPeriod(month: month), items: items, settings: settings,
            watermark: watermark, canvasSize: canvasSize, timing: timing
        )
    }

    /// 기간 리캡(월간 · 주간 · 2주) 재료. 인트로 제목만 기간에 따라 다르고 나머지(스탬프 · 워터마크 · 전환)는 월간과 같다.
    static func recapSegments(
        period: RecapPeriod, items: [RecapItem], settings: RecapSettings,
        watermark: Bool = FeatureFlags.exportWatermark,
        canvasSize: CGSize = StoryRenderer.canvasSize,
        timing: RecapTiming = .full
    ) -> [StoryComposer.Segment] {
        var segments: [StoryComposer.Segment] = []
        if settings.includeIntro {
            segments.append(StoryComposer.Segment(
                media: .still(StoryRenderer.titleCard(
                    title: period.title, cutCount: items.count,
                    cover: introCover(items), summary: introSummary(items),
                    canvasSize: canvasSize
                ), duration: timing.intro)
            ))
        }
        for item in items {
            let context = item.context ?? StampContext(day: item.day, countInMonth: 1, category: nil)
            let overlay = StampRenderer.recapOverlayImage(
                settings.showStamps ? item.stamps : [],
                context: context,
                watermark: watermark,
                canvasSize: canvasSize
            )
            switch item.kind {
            case .photo:
                segments.append(StoryComposer.Segment(
                    media: .stillFile(item.fileURL, duration: timing.photo), kenBurns: true, overlay: overlay
                ))
            case .video:
                let range = timing.videoLimit.map {
                    CMTimeRange(start: .zero, duration: CMTime(seconds: $0, preferredTimescale: 600))
                }
                segments.append(StoryComposer.Segment(
                    media: .video(url: item.fileURL, timeRange: range), overlay: overlay
                ))
            }
        }
        return segments
    }

    /// 인트로 배경: 가장 최근 컷부터 읽히는 썸네일 하나 (없으면 nil → 어두운 바탕)
    static func introCover(_ items: [RecapItem]) -> UIImage? {
        for item in items.sorted(by: { $0.day > $1.day }) {
            if let url = item.coverURL, let image = UIImage(contentsOfFile: url.path) {
                return image
            }
        }
        return nil
    }

    /// 인트로 요약 한 줄 (고정 영어): 가장 많이 남긴 종목(같으면 먼저 남긴 종목) · 불러온 운동 시간 합.
    /// 종목 · 운동 시간이 하나도 없으면 nil (가짜 숫자 없음). 예: "GYM · TOTAL 8H 20M", "TENNIS"
    static func introSummary(_ items: [RecapItem]) -> String? {
        var counts: [WorkoutCategory: Int] = [:]
        var order: [WorkoutCategory] = []
        var totalSeconds: TimeInterval = 0
        for item in items.sorted(by: { $0.day < $1.day }) {
            guard let context = item.context else { continue }
            if let category = context.category, category != .other {
                if counts[category] == nil { order.append(category) }
                counts[category, default: 0] += 1
            }
            if let duration = context.metrics.cleaned?.duration, duration > 0 {
                totalSeconds += duration
            }
        }
        var parts: [String] = []
        // 처음 남긴 순서대로 보며 더 많은 종목만 바꾼다 → 같은 수면 먼저 남긴 종목
        var top: WorkoutCategory?
        for category in order where (counts[category] ?? 0) > (top.flatMap { counts[$0] } ?? 0) {
            top = category
        }
        if let top {
            parts.append(top.englishTitle)
        }
        if totalSeconds > 0 {
            parts.append("TOTAL " + MetricsStampFormat.duration(totalSeconds))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// 월간 영상을 만든다. 액터에 묶이지 않으니 화면에서는 `Task.detached` 로 부른다 (`RecapView`).
    /// 부른 작업을 취소하면 `CancellationError`(또는 단계 오류)로 멈추고 만들던 파일은 지운다.
    /// - Parameter progress: 인코딩 진행률(0~1), 아무 스레드에서나 불린다
    static func exportRecap(
        month: CutMonth, items: [RecapItem], settings: RecapSettings,
        quality: RecapQuality = .full,
        watermark: Bool = FeatureFlags.exportWatermark,
        progress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> Output {
        try await exportRecap(
            period: RecapPeriod(month: month), items: items, settings: settings,
            quality: quality, watermark: watermark, progress: progress
        )
    }

    /// 기간 리캡 영상. 파일 이름: 월간 "DAYCUT-2026-12.mp4", 주간 · 2주 "DAYCUT-2026-12-21_2026-12-27.mp4"
    /// 액터에 묶이지 않으니 화면에서는 `Task.detached` 로 부른다 (`RecapExportJob`).
    static func exportRecap(
        period: RecapPeriod, items: [RecapItem], settings: RecapSettings,
        quality: RecapQuality = .full,
        watermark: Bool = FeatureFlags.exportWatermark,
        progress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> Output {
        var options = StoryComposer.Options(transition: settings.transition, audio: settings.audio)
        let segments: [StoryComposer.Segment]
        switch quality {
        case .full:
            segments = recapSegments(period: period, items: items, settings: settings, watermark: watermark)
        case .fastPreview:
            options.renderSize = fastPreviewRenderSize
            options.frameRate = 15
            options.audio = .muted
            segments = recapSegments(
                period: period, items: items, settings: settings, watermark: watermark,
                canvasSize: fastPreviewRenderSize, timing: .fastPreview
            )
        }
        guard !segments.isEmpty else { throw StoryComposer.ComposeError(reason: "no cuts") }
        let output = namedTemporaryURL("DAYCUT-\(period.fileKey)", extension: "mp4")
        try await StoryComposer.export(segments, options: options, to: output, progress: progress)
        return Output(url: output, isVideo: true)
    }

    // MARK: - 파일 이름

    /// 공유할 때 보이는 이름: "DAYCUT-2026-12-17.jpg", "DAYCUT-2026-12.mp4"
    private static func namedTemporaryURL(_ baseName: String, extension ext: String) -> URL {
        let folder = StoryComposer.temporaryFolder.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("\(baseName).\(ext)")
    }
}
