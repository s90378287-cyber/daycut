import AVFoundation
import QuartzCore
import UIKit

/// 9:16 세로 영상 합성기 (`AVMutableComposition` + `AVMutableVideoComposition`).
///
/// - 모든 클립을 1080×1920 캔버스에 꽉 채운다 (회전 메타데이터 `preferredTransform` 반영 + aspect fill).
/// - 정지 화면 클립은 Ken Burns(천천히 확대) 움직임을 준다.
/// - 전환: 컷 또는 크로스디졸브. 디졸브는 A/B 두 트랙을 번갈아 쓰고 겹치는 구간에서 불투명도를 낮춘다.
/// - 오디오: 원본 현장 소리(영상 컷의 소리만, 디졸브 구간은 볼륨 교차) 또는 무음. 내장 BGM 은 없다.
/// - 클립마다 캔버스 크기의 투명 오버레이(스탬프 · 날짜)를 그 클립 동안만 얹는다 (`AVVideoCompositionCoreAnimationTool`).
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
            case .cut: return "컷"
            case .crossfade: return "크로스디졸브"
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
    }

    struct ComposeError: LocalizedError, CustomStringConvertible {
        let reason: String
        var errorDescription: String? { "영상을 만들지 못했어요. (\(reason))" }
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
    static func export(_ segments: [Segment], options: Options, to outputURL: URL) async throws {
        let built = try await build(segments, options: options, withOverlays: true)
        defer { built.temporaryFiles.forEach { try? FileManager.default.removeItem(at: $0) } }

        try? FileManager.default.removeItem(at: outputURL)
        guard let session = AVAssetExportSession(asset: built.composition, presetName: AVAssetExportPresetHighestQuality) else {
            throw ComposeError(reason: "export session")
        }
        session.videoComposition = built.videoComposition
        session.audioMix = built.audioMix
        session.outputURL = outputURL
        session.outputFileType = session.supportedFileTypes.contains(.mp4) ? .mp4 : .mov
        session.shouldOptimizeForNetworkUse = true
        await session.export()
        guard session.status == .completed else {
            try? FileManager.default.removeItem(at: outputURL)
            throw ComposeError(reason: "export: " + (session.error.map(describe) ?? "status \(session.status.rawValue)"))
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

        // 2) 화면 지시: 단독 구간 + 디졸브 구간이 빈틈없이 이어지게
        var instructions: [AVMutableVideoCompositionInstruction] = []
        for (index, item) in prepared.enumerated() {
            let start = starts[index]
            let end = CMTimeAdd(start, item.sourceRange.duration)
            let soloStart = index > 0 ? CMTimeAdd(start, overlap) : start
            let soloEnd = index < count - 1 ? CMTimeSubtract(end, overlap) : end

            if soloEnd > soloStart {
                let range = CMTimeRange(start: soloStart, end: soloEnd)
                let layer = layerInstruction(for: item, track: videoTracks[index % 2], segmentStart: start, range: range, options: options)
                instructions.append(instruction(range, layers: [layer]))
            }
            if index < count - 1, overlap > .zero {
                let range = CMTimeRange(start: soloEnd, end: end)
                let outgoing = layerInstruction(for: item, track: videoTracks[index % 2], segmentStart: start, range: range, options: options)
                outgoing.setOpacityRamp(fromStartOpacity: 1, toEndOpacity: 0, timeRange: range)
                let next = prepared[index + 1]
                let incoming = layerInstruction(
                    for: next, track: videoTracks[(index + 1) % 2], segmentStart: starts[index + 1], range: range, options: options
                )
                // 앞에 오는 지시가 위에 그려진다: 나가는 클립을 위에 두고 점점 투명하게
                instructions.append(instruction(range, layers: [outgoing, incoming]))
            }
        }

        // 화면 지시는 0 부터 합성 끝까지 빈틈없이 이어져야 내보내기가 된다
        if let last = instructions.last, last.timeRange.end != total, total > last.timeRange.start {
            last.timeRange = CMTimeRange(start: last.timeRange.start, end: total)
        }

        let videoComposition = AVMutableVideoComposition()
        videoComposition.renderSize = options.renderSize
        videoComposition.frameDuration = CMTime(value: 1, timescale: 30)
        videoComposition.instructions = instructions

        // 3) 오버레이 (내보내기 때만. AVPlayer 미리보기에서는 쓸 수 없다)
        if withOverlays, prepared.contains(where: { $0.overlay != nil }) {
            videoComposition.animationTool = animationTool(
                prepared: prepared, starts: starts, overlap: overlap, total: total, renderSize: options.renderSize
            )
        }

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

    private static func instruction(_ range: CMTimeRange, layers: [AVMutableVideoCompositionLayerInstruction]) -> AVMutableVideoCompositionInstruction {
        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = range
        instruction.layerInstructions = layers
        instruction.backgroundColor = UIColor.black.cgColor
        return instruction
    }

    private static func layerInstruction(
        for item: Prepared,
        track: AVMutableCompositionTrack,
        segmentStart: CMTime,
        range: CMTimeRange,
        options: Options
    ) -> AVMutableVideoCompositionLayerInstruction {
        let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: track)
        let duration = max(item.sourceRange.duration.seconds, 0.001)
        func zoom(at time: CMTime) -> CGFloat {
            guard item.kenBurns else { return 1 }
            let progress = min(max(CMTimeSubtract(time, segmentStart).seconds / duration, 0), 1)
            return 1 + (options.kenBurnsScale - 1) * CGFloat(progress)
        }
        let from = fillTransform(
            naturalSize: item.naturalSize, preferredTransform: item.preferredTransform,
            renderSize: options.renderSize, zoom: zoom(at: range.start)
        )
        let to = fillTransform(
            naturalSize: item.naturalSize, preferredTransform: item.preferredTransform,
            renderSize: options.renderSize, zoom: zoom(at: range.end)
        )
        if from == to {
            layer.setTransform(from, at: range.start)
        } else {
            layer.setTransformRamp(fromStart: from, toEnd: to, timeRange: range)
        }
        return layer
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

    // MARK: - 오버레이

    private static func animationTool(
        prepared: [Prepared],
        starts: [CMTime],
        overlap: CMTime,
        total: CMTime,
        renderSize: CGSize
    ) -> AVVideoCompositionCoreAnimationTool {
        let frame = CGRect(origin: .zero, size: renderSize)
        let parent = CALayer()
        parent.frame = frame
        let videoLayer = CALayer()
        videoLayer.frame = frame
        parent.addSublayer(videoLayer)

        let totalSeconds = max(total.seconds, 0.001)
        let half = overlap.seconds / 2
        for (index, item) in prepared.enumerated() {
            guard let overlay = item.overlay?.cgImage else { continue }
            let layer = CALayer()
            layer.frame = frame
            layer.contents = overlay
            layer.contentsGravity = .resize

            // 디졸브 구간 한가운데에서 다음 클립의 오버레이로 바뀐다
            let show = index == 0 ? 0 : starts[index].seconds + half
            let hide = index == prepared.count - 1
                ? totalSeconds
                : CMTimeAdd(starts[index], item.sourceRange.duration).seconds - half
            if prepared.count == 1 {
                layer.opacity = 1
            } else {
                layer.opacity = 0
                let animation = CAKeyframeAnimation(keyPath: "opacity")
                // discrete: keyTimes 가 values 보다 하나 많다 (값 i 는 keyTimes[i] ~ keyTimes[i+1] 동안 유지)
                animation.values = [0, 1, 0]
                animation.keyTimes = [0, show / totalSeconds, hide / totalSeconds, 1].map { NSNumber(value: min(max($0, 0), 1)) }
                animation.calculationMode = .discrete
                animation.duration = totalSeconds
                animation.beginTime = AVCoreAnimationBeginTimeAtZero
                animation.isRemovedOnCompletion = false
                animation.fillMode = .both
                layer.add(animation, forKey: "visibility")
            }
            parent.addSublayer(layer)
        }
        return AVVideoCompositionCoreAnimationTool(postProcessingAsVideoLayer: videoLayer, in: parent)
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
