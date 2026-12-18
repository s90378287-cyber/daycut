import AVFoundation
import UIKit

/// 9:16 결과물 만들기
/// - 단일 컷 카드: 사진 → 스탬프를 얹은 1080×1920 JPEG, 영상 → 스탬프를 얹은 1080×1920 MP4 (현장 소리 유지)
/// - 월간 결산: 인트로 카드(선택) + 날짜순 컷(사진 1.5초 Ken Burns, 영상은 고른 1~3초) → 1080×1920 MP4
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

    static func exportCard(_ source: CardSource, stamp: StampSelection?, context: StampContext) async throws -> Output {
        let baseName = "DAYCUT-\(context.day.key)"
        switch source {
        case .photo(let image):
            let card = StoryRenderer.photoCard(image, stamp: stamp, context: context)
            guard let data = card.jpegData(compressionQuality: 0.92) else {
                throw StoryComposer.ComposeError(reason: "jpeg")
            }
            let url = namedTemporaryURL(baseName, extension: "jpg")
            try data.write(to: url, options: [.atomic])
            return Output(url: url, isVideo: false)

        case .video(let url, let start, let length):
            let overlay = stamp.map {
                StampRenderer.overlayImage($0, context: context, canvasSize: StoryRenderer.canvasSize)
            }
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
        var showDates = true
        var transition: StoryComposer.Transition = .crossfade
        var audio: RecapAudioMode = .original
    }

    /// 월간 영상에 들어갈 컷 하나 (화면 쪽에서 파일 주소까지 정해서 넘긴다)
    struct RecapItem {
        var day: CutDay
        var kind: CutMedia.Kind
        var fileURL: URL
        var duration: Double
    }

    static func recapItems(for cuts: [WorkoutCut], fileURL: (String) -> URL?) -> [RecapItem] {
        cuts.sorted { $0.day < $1.day }.compactMap { cut in
            guard let url = fileURL(cut.media.filePath) else { return nil }
            return RecapItem(day: cut.day, kind: cut.media.kind, fileURL: url, duration: cut.media.duration)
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

    static func recapSegments(month: CutMonth, items: [RecapItem], settings: RecapSettings) -> [StoryComposer.Segment] {
        var segments: [StoryComposer.Segment] = []
        if settings.includeIntro {
            segments.append(StoryComposer.Segment(
                media: .still(StoryRenderer.titleCard(month: month, cutCount: items.count), duration: introSeconds)
            ))
        }
        for item in items {
            let overlay = settings.showDates
                ? StampRenderer.dateBadgeImage(item.day, canvasSize: StoryRenderer.canvasSize)
                : nil
            switch item.kind {
            case .photo:
                segments.append(StoryComposer.Segment(
                    media: .stillFile(item.fileURL, duration: photoSeconds), kenBurns: true, overlay: overlay
                ))
            case .video:
                segments.append(StoryComposer.Segment(
                    media: .video(url: item.fileURL, timeRange: nil), overlay: overlay
                ))
            }
        }
        return segments
    }

    static func exportRecap(month: CutMonth, items: [RecapItem], settings: RecapSettings) async throws -> Output {
        let segments = recapSegments(month: month, items: items, settings: settings)
        guard !segments.isEmpty else { throw StoryComposer.ComposeError(reason: "no cuts") }
        let output = namedTemporaryURL("DAYCUT-\(month.key)", extension: "mp4")
        try await StoryComposer.export(
            segments,
            options: StoryComposer.Options(transition: settings.transition, audio: settings.audio),
            to: output
        )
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
