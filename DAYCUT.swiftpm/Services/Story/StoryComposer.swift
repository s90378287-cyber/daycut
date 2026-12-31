import AVFoundation
import CoreImage
import UIKit

/// 9:16 세로 영상 합성기 (`AVMutableComposition` + `AVMutableVideoComposition`).
///
/// - 모든 클립을 1080×1920 캔버스에 꽉 채운다 (회전 메타데이터 `preferredTransform` 반영 + aspect fill).
/// - 정지 화면 클립은 Ken Burns(천천히 확대) 움직임을 준다.
/// - 전환: 컷 또는 크로스디졸브. 디졸브는 A/B 두 트랙을 번갈아 쓰고 겹치는 구간에서 불투명도를 낮춘다.
/// - 오디오: 원본 현장 소리(영상 컷의 소리만, 디졸브 구간은 볼륨 교차) 또는 무음. 내장 BGM 은 없다.
/// - 클립마다 캔버스 크기의 투명 오버레이(스탬프 · 날짜)를 그 클립 동안만 얹는다.
/// - 프레임 그리기는 `StoryCompositor`(Core Image)가 한다. 시뮬레이터에서 기본 합성기 · CoreAnimationTool 로 내보내다 앱이 멈춰서 바꿨다.
enum StoryComposer {
    struct Segment {
        enum Media {
            /// 영상 파일. timeRange 가 nil 이면 전체.
            case video(url: URL, timeRange: CMTimeRange?)
            /// 정지 화면 (아무 크기 — 합성 전에 1080×1920 으로 채운다)
            case still(UIImage, duration: Double)
            /// 사진 파일 (한 장씩 읽어 바로 영상으로 바꾸고 놓는다 — 한 달 치 사진을 한꺼번에 메모리에 두지 않는다)
            case stillFile(URL, duration: Double)
        }

        var media: Media
        var kenBurns: Bool = false
        /// 이 클립 동안 얹을 캔버스 크기 투명 오버레이
        var overlay: UIImage?
    }

    enum Transition: String, CaseIterable, Identifiable {
        case cut
        case crossfade

        var id: String { rawValue }

        var title: String {
            switch self {
            case .cut: return L10n.s("컷")
            case .crossfade: return L10n.s("크로스디졸브")
            }
        }

        var seconds: Double {
            switch self {
            case .cut: return 0
            case .crossfade: return 0.3
            }
        }
    }

    struct Options {
        var renderSize = StampRenderer.referenceSize
        var transition: Transition = .cut
        var audio: RecapAudioMode = .muted
        /// Ken Burns 끝 배율 (1.0 → 이 값)
        var kenBurnsScale: CGFloat = 1.08
        /// 초당 프레임 수 (기본 30. DEBUG UI 테스트 가벼운 경로만 낮춘다)
        var frameRate: Int32 = 30
    }

    struct ComposeError: LocalizedError, CustomStringConvertible {
        let reason: String
        /// 내보내기 디코딩 실패(-11821)인지 — 한 번 다시 내보낸다
        var isDecodeFailure = false
        var errorDescription: String? { L10n.f("영상을 만들지 못했어요. (%@)", reason) }
        var description: String { "ComposeError(\(reason))" }
    }

    /// 단계 이름을 붙여 오류를 다시 던진다 (어느 단계에서 실패했는지 남기기 위해)
    private static func step<T>(_ name: String, _ work: () async throws -> T) async throws -> T {
        do {
            return try await work()
        } catch let error as ComposeError {
            throw error
        } catch {
            throw ComposeError(reason: "\(name): \(describe(error))")
        }
    }

    private static func stepSync<T>(_ name: String, _ work: () throws -> T) throws -> T {
        do {
            return try work()
        } catch let error as ComposeError {
            throw error
        } catch {
            throw ComposeError(reason: "\(name): \(describe(error))")
        }
    }

    /// NSError 도메인 · 코드 (+ 안쪽 오류) 를 짧게
    static func describe(_ error: Error) -> String {
        let ns = error as NSError
        var text = "\(ns.domain) \(ns.code)"
        if let underlying = ns.userInfo[NSUnderlyingErrorKey] as? NSError {
            text += " <- \(underlying.domain) \(underlying.code)"
        }
        return text
    }

    /// 합성한 결과 (내보내기 전). 자체 점검에서도 쓴다.
    struct Built {
        let composition: AVMutableComposition
        let videoComposition: AVMutableVideoComposition
        let audioMix: AVMutableAudioMix?
        let duration: CMTime
        /// 정지 화면용으로 만든 임시 파일 (내보낸 뒤 지운다)
        let temporaryFiles: [URL]
    }

    // MARK: - 내보내기

    /// 합성해서 MP4 로 내보낸다.
    /// - 이 함수는 액터에 묶이지 않는다: 부르는 쪽(화면)은 `Task.detached` 로 돌려 화면 스레드를 막지 않는다.
    /// - 부른 작업이 취소되면 클립 준비를 멈추고 내보내기(`cancelExport`)도 멈춘 뒤 `CancellationError` 를 던진다.
    /// - Parameter progress: 인코딩 진행률(0~1)을 0.25초마다 알려 준다 (아무 스레드에서나 불린다)
    static func export(
        _ segments: [Segment], options: Options, to outputURL: URL,
        progress: (@Sendable (Double) -> Void)? = nil
    ) async throws {
        let built = try await build(segments, options: options, withOverlays: true)
        defer { built.temporaryFiles.forEach { try? FileManager.default.removeItem(at: $0) } }
        try Task.checkCancellation()

        // 디코딩 실패(AVError.decodeFailed -11821)는 시뮬레이터에서 가끔 한 번만 나고 다시 하면 된다 → 같은 합성으로 한 번만 다시 내보낸다.
        // (그 밖의 오류 · 취소는 바로 알린다)
        do {
            try await runExport(built, to: outputURL, progress: progress)
        } catch let error as ComposeError where error.isDecodeFailure && !Task.isCancelled {
            print("[story] export decode failed (\(error.reason)) — retrying once")
            try await runExport(built, to: outputURL, progress: progress)
        }
        progress?(1)
    }

    /// AVAssetExportSession 한 번 (진행률 · 취소 포함)
    private static func runExport(_ built: Built, to outputURL: URL, progress: (@Sendable (Double) -> Void)?) async throws {
        try? FileManager.default.removeItem(at: outputURL)
        guard let session = AVAssetExportSession(asset: built.composition, presetName: AVAssetExportPresetHighestQuality) else {
            throw ComposeError(reason: "export session")
        }
        session.videoComposition = built.videoComposition
        session.audioMix = built.audioMix
        session.outputURL = outputURL
        session.outputFileType = session.supportedFileTypes.contains(.mp4) ? .mp4 : .mov
        session.shouldOptimizeForNetworkUse = true
        let poller: Task<Void, Never>? = progress.map { report in
            Task.detached(priority: .utility) {
                while !Task.isCancelled {
                    report(Double(session.progress))
                    try? await Task.sleep(nanoseconds: 250_000_000)
                }
            }
        }
        await withTaskCancellationHandler {
            await session.export()
        } onCancel: {
            session.cancelExport()
        }
        poller?.cancel()
        if session.status == .cancelled || Task.isCancelled {
            try? FileManager.default.removeItem(at: outputURL)
            throw CancellationError()
        }
        guard session.status == .completed else {
            try? FileManager.default.removeItem(at: outputURL)
            let ns = session.error.map { $0 as NSError }
            throw ComposeError(
                reason: "export: " + (session.error.map(describe) ?? "status \(session.status.rawValue)"),
                isDecodeFailure: ns?.domain == AVFoundationErrorDomain && ns?.code == AVError.Code.decodeFailed.rawValue
            )
        }
    }

    // MARK: - 합성

    private struct Prepared {
        /// 트랙은 자기 asset 을 약하게만 잡는다. asset 이 먼저 풀리면 insertTimeRange 가 -11800/-12780 으로 실패하므로 함께 들고 있는다.
        let asset: AVURLAsset
        let videoTrack: AVAssetTrack
        let audioTrack: AVAssetTrack?
        let sourceRange: CMTimeRange
        let naturalSize: CGSize
        let preferredTransform: CGAffineTransform
        let kenBurns: Bool
        let overlay: UIImage?
    }

    static func build(_ segments: [Segment], options: Options, withOverlays: Bool) async throws -> Built {
        guard !segments.isEmpty else { throw ComposeError(reason: "no segments") }
        var temporaryFiles: [URL] = []
        var prepared: [Prepared] = []

        do {
            for segment in segments {
                // 취소되면 남은 클립(정지 화면 → 영상 쓰기)을 만들지 않는다
                try Task.checkCancellation()
                let url: URL
                var range: CMTimeRange?
                switch segment.media {
                case .video(let videoURL, let timeRange):
                    url = videoURL
                    range = timeRange
                case .still(let image, let duration):
                    url = temporaryURL(extension: "mov")
                    temporaryFiles.append(url)
                    let filled = StoryRenderer.filledImage(image, canvasSize: options.renderSize)
                    try await step("still clip") { try await StillClipWriter.write(filled, duration: duration, to: url) }
                case .stillFile(let fileURL, let duration):
                    guard let filled = autoreleasepool(invoking: { () -> UIImage? in
                        UIImage(contentsOfFile: fileURL.path).map {
                            StoryRenderer.filledImage($0, canvasSize: options.renderSize)
                        }
                    }) else { throw ComposeError(reason: "photo \(fileURL.lastPathComponent)") }
                    url = temporaryURL(extension: "mov")
                    temporaryFiles.append(url)
                    try await step("photo clip") { try await StillClipWriter.write(filled, duration: duration, to: url) }
                }
                let asset = AVURLAsset(url: url)
                guard let videoTrack = try await step("load video track", { try await asset.loadTracks(withMediaType: .video).first }) else {
                    throw ComposeError(reason: "no video track")
                }
                let audioTrack = try await step("load audio track") { try await asset.loadTracks(withMediaType: .audio).first }
                let (naturalSize, transform) = try await step("load size") { try await videoTrack.load(.naturalSize, .preferredTransform) }
                let trackRange = try await step("load time range") { try await videoTrack.load(.timeRange) }
                var sourceRange = range.map { CMTimeRangeGetIntersection($0, otherRange: trackRange) } ?? trackRange
                if sourceRange.duration.seconds <= 0.05 { sourceRange = trackRange }
                prepared.append(Prepared(
                    asset: asset,
                    videoTrack: videoTrack,
                    audioTrack: audioTrack,
                    sourceRange: sourceRange,
                    naturalSize: naturalSize,
                    preferredTransform: transform,
                    kenBurns: segment.kenBurns,
                    overlay: segment.overlay
                ))
            }
        } catch {
            temporaryFiles.forEach { try? FileManager.default.removeItem(at: $0) }
            throw error
        }

        let count = prepared.count
        let shortest = prepared.map { $0.sourceRange.duration.seconds }.min() ?? 0
        let overlapSeconds = count > 1 ? min(options.transition.seconds, shortest / 3) : 0
        let overlap = CMTime(seconds: overlapSeconds, preferredTimescale: 600)

        let composition = AVMutableComposition()
        let videoTracks = (0..<min(count, 2)).compactMap { _ in
            composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)
        }
        let wantsAudio = options.audio == .original && prepared.contains { $0.audioTrack != nil }
        let audioTracks: [AVMutableCompositionTrack] = wantsAudio
            ? (0..<min(count, 2)).compactMap { _ in
                composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
            }
            : []
        guard videoTracks.count == min(count, 2) else { throw ComposeError(reason: "composition track") }

        // 1) 트랙에 클립 배치: 클립 i 는 트랙 i % 2, 시작 = 앞 클립 끝 - 겹침
        var starts: [CMTime] = []
        var cursor = CMTime.zero
        var audioRamps: [(track: Int, range: CMTimeRange, from: Float, to: Float)] = []
        for (index, item) in prepared.enumerated() {
            starts.append(cursor)
            try stepSync("insert video \(index)") {
                try videoTracks[index % 2].insertTimeRange(item.sourceRange, of: item.videoTrack, at: cursor)
            }
            if wantsAudio, let audio = item.audioTrack {
                let audioTrackRange = try await step("load audio range") { try await audio.load(.timeRange) }
                let audioRange = CMTimeRangeGetIntersection(item.sourceRange, otherRange: audioTrackRange)
                if audioRange.duration > .zero {
                    try stepSync("insert audio \(index)") {
                        try audioTracks[index % 2].insertTimeRange(audioRange, of: audio, at: cursor)
                    }
                    if overlap > .zero {
                        if index > 0 {
                            audioRamps.append((index % 2, CMTimeRange(start: cursor, duration: overlap), 0, 1))
                        }
                        if index < count - 1 {
                            let fadeStart = CMTimeSubtract(CMTimeAdd(cursor, item.sourceRange.duration), overlap)
                            audioRamps.append((index % 2, CMTimeRange(start: fadeStart, duration: overlap), 1, 0))
                        }
                    }
                }
            }
            cursor = CMTimeSubtract(CMTimeAdd(cursor, item.sourceRange.duration), overlap)
        }
        // 트랙에 넣으면서 시간 단위가 바뀌어 한 틱 어긋날 수 있으니, 실제 합성 길이를 끝으로 쓴다
        let total = composition.duration > .zero ? composition.duration : CMTimeAdd(cursor, overlap)

        // 2) 오버레이 시간표 (디졸브 구간 한가운데에서 다음 클립의 오버레이로 바뀐다)
        let totalSeconds = max(total.seconds, 0.001)
        let half = overlap.seconds / 2
        var overlays: [StoryInstruction.Overlay] = []
        if withOverlays {
            for (index, item) in prepared.enumerated() {
                guard let cgImage = item.overlay?.cgImage else { continue }
                let show = index == 0 ? 0 : starts[index].seconds + half
                let hide = index == count - 1
                    ? totalSeconds + 1
                    : CMTimeAdd(starts[index], item.sourceRange.duration).seconds - half
                overlays.append(StoryInstruction.Overlay(image: CIImage(cgImage: cgImage), start: show, end: hide))
            }
        }

        // 3) 화면 지시: 단독 구간 + 디졸브 구간이 빈틈없이 이어지게
        var ranges: [(CMTimeRange, [StoryInstruction.Layer])] = []
        for (index, item) in prepared.enumerated() {
            let start = starts[index]
            let end = CMTimeAdd(start, item.sourceRange.duration)
            let soloStart = index > 0 ? CMTimeAdd(start, overlap) : start
            let soloEnd = index < count - 1 ? CMTimeSubtract(end, overlap) : end

            if soloEnd > soloStart {
                let range = CMTimeRange(start: soloStart, end: soloEnd)
                ranges.append((range, [layer(for: item, track: videoTracks[index % 2], segmentStart: start, range: range, options: options, opacity: (1, 1))]))
            }
            if index < count - 1, overlap > .zero {
                let range = CMTimeRange(start: soloEnd, end: end)
                let next = prepared[index + 1]
                // 첫 번째가 위에 그려진다: 나가는 클립을 위에 두고 점점 투명하게
                ranges.append((range, [
                    layer(for: item, track: videoTracks[index % 2], segmentStart: start, range: range, options: options, opacity: (1, 0)),
                    layer(for: next, track: videoTracks[(index + 1) % 2], segmentStart: starts[index + 1], range: range, options: options, opacity: (1, 1)),
                ]))
            }
        }
        // 화면 지시는 0 부터 합성 끝까지 빈틈없이 이어져야 내보내기가 된다
        if let last = ranges.last, last.0.end != total, total > last.0.start {
            ranges[ranges.count - 1].0 = CMTimeRange(start: last.0.start, end: total)
        }
        let instructions: [StoryInstruction] = ranges.map { entry in
            let range = entry.0
            return StoryInstruction(
                timeRange: range,
                layers: entry.1,
                overlays: overlays.filter { $0.start < range.end.seconds && $0.end > range.start.seconds }
            )
        }

        let videoComposition = AVMutableVideoComposition()
        videoComposition.customVideoCompositorClass = StoryCompositor.self
        videoComposition.renderSize = options.renderSize
        videoComposition.frameDuration = CMTime(value: 1, timescale: max(options.frameRate, 1))
        videoComposition.instructions = instructions

        var audioMix: AVMutableAudioMix?
        if wantsAudio, !audioRamps.isEmpty {
            let mix = AVMutableAudioMix()
            mix.inputParameters = audioTracks.enumerated().map { trackIndex, track in
                let parameters = AVMutableAudioMixInputParameters(track: track)
                for ramp in audioRamps where ramp.track == trackIndex {
                    parameters.setVolumeRamp(fromStartVolume: ramp.from, toEndVolume: ramp.to, timeRange: ramp.range)
                }
                return parameters
            }
            audioMix = mix
        }

        // 쓰지 않은 오디오 트랙(소리 있는 영상 컷이 한쪽 트랙에만 있을 때)은 지운다
        for track in audioTracks where track.segments.isEmpty {
            composition.removeTrack(track)
        }

        return Built(
            composition: composition,
            videoComposition: videoComposition,
            audioMix: audioMix,
            duration: total,
            temporaryFiles: temporaryFiles
        )
    }

    // MARK: - 화면 배치

    private static func layer(
        for item: Prepared,
        track: AVMutableCompositionTrack,
        segmentStart: CMTime,
        range: CMTimeRange,
        options: Options,
        opacity: (Float, Float)
    ) -> StoryInstruction.Layer {
        let duration = max(item.sourceRange.duration.seconds, 0.001)
        func zoom(at time: CMTime) -> CGFloat {
            guard item.kenBurns else { return 1 }
            let progress = min(max(CMTimeSubtract(time, segmentStart).seconds / duration, 0), 1)
            return 1 + (options.kenBurnsScale - 1) * CGFloat(progress)
        }
        func transform(at time: CMTime) -> CGAffineTransform {
            fillTransform(
                naturalSize: item.naturalSize, preferredTransform: item.preferredTransform,
                renderSize: options.renderSize, zoom: zoom(at: time)
            )
        }
        return StoryInstruction.Layer(
            trackID: track.trackID,
            fromTransform: transform(at: range.start),
            toTransform: transform(at: range.end),
            fromOpacity: opacity.0,
            toOpacity: opacity.1
        )
    }

    /// 원본 프레임(회전 전 픽셀 좌표) → 캔버스: 회전 반영 → 꽉 채우기(가운데) → 가운데 기준 확대
    static func fillTransform(naturalSize: CGSize, preferredTransform: CGAffineTransform, renderSize: CGSize, zoom: CGFloat) -> CGAffineTransform {
        let rotated = CGRect(origin: .zero, size: naturalSize).applying(preferredTransform)
        let upright = preferredTransform.concatenating(CGAffineTransform(translationX: -rotated.minX, y: -rotated.minY))
        let width = abs(rotated.width)
        let height = abs(rotated.height)
        guard width > 0, height > 0 else { return .identity }
        let scale = max(renderSize.width / width, renderSize.height / height)
        let centered = upright
            .concatenating(CGAffineTransform(scaleX: scale, y: scale))
            .concatenating(CGAffineTransform(
                translationX: (renderSize.width - width * scale) / 2,
                y: (renderSize.height - height * scale) / 2
            ))
        guard zoom != 1 else { return centered }
        let midX = renderSize.width / 2
        let midY = renderSize.height / 2
        return centered
            .concatenating(CGAffineTransform(translationX: -midX, y: -midY))
            .concatenating(CGAffineTransform(scaleX: zoom, y: zoom))
            .concatenating(CGAffineTransform(translationX: midX, y: midY))
    }

    // MARK: - 임시 파일

    static var temporaryFolder: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("daycut-story", isDirectory: true)
    }

    static func temporaryURL(extension ext: String) -> URL {
        try? FileManager.default.createDirectory(at: temporaryFolder, withIntermediateDirectories: true)
        return temporaryFolder.appendingPathComponent("\(UUID().uuidString).\(ext)")
    }

    static func removeTemporaryFiles() {
        try? FileManager.default.removeItem(at: temporaryFolder)
    }
}
