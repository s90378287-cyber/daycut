import AVFoundation
import UIKit

/// 기록 추가 화면에서 맞춘 구도(`CutFraming`)대로 사진 · 영상을 9:16 으로 잘라 굽는다 (1.5).
///
/// - 기본 구도(`isIdentity`)면 부르지 않는다 — 원본을 예전처럼 그대로 저장한다.
/// - 사진: 보이는 부분만 원본 해상도로 잘라 새 사진으로 (방향은 이미 바로잡힌 사진이 들어온다).
/// - 영상: 고른 1~3초 구간만 `AVMutableVideoComposition` 으로 잘라 임시 파일로 내보낸다.
///   회전 정보(`preferredTransform`)를 먼저 적용해 화면에 보이던 방향 그대로 자르고, 소리 트랙은 그대로 함께 나간다.
///   결과는 회전 정보 없는 9:16 영상(긴 변 최대 1920) — 스탬프 편집 · 저장은 이 파일을 원본처럼 쓴다.
enum MediaFraming {
    enum FramingError: LocalizedError {
        case noVideoTrack
        case exportUnavailable
        case exportFailed(String)
        case imageFailed

        var errorDescription: String? {
            switch self {
            case .noVideoTrack: return L10n.s("영상에서 화면을 찾지 못했어요.")
            case .exportUnavailable: return L10n.s("이 영상은 자를 수 없어요.")
            case .exportFailed(let reason): return L10n.f("영상을 자르지 못했어요. (%@)", reason)
            case .imageFailed: return L10n.s("사진을 저장하지 못했어요.")
            }
        }
    }

    /// 구운 영상의 9:16 크기 상한 (내보내는 9:16 카드와 같은 1080×1920)
    static let maxVideoSize = CGSize(width: 1080, height: 1920)

    // MARK: - 사진

    /// 사진 픽셀 크기 (방향을 바로잡은 사진 기준)
    static func pixelSize(of image: UIImage) -> CGSize {
        CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
    }

    /// 보이는 부분만 잘라 9:16 사진으로. 잘라낸 부분의 원본 픽셀 그대로 (키우지 않는다).
    static func croppedPhoto(_ image: UIImage, framing: CutFraming) -> UIImage {
        let pixels = pixelSize(of: image)
        let crop = framing.cropRect(media: pixels).integral.intersection(CGRect(origin: .zero, size: pixels))
        guard crop.width >= 1, crop.height >= 1 else { return image }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: crop.size, format: format).image { _ in
            image.draw(in: CGRect(x: -crop.minX, y: -crop.minY, width: pixels.width, height: pixels.height))
        }
    }

    // MARK: - 영상

    struct VideoGeometry: Equatable {
        /// 회전을 반영한 화면 크기
        var displaySize: CGSize
        /// 원본 그대로의 픽셀 크기
        var naturalSize: CGSize
        var preferredTransform: CGAffineTransform
    }

    static func videoGeometry(of asset: AVAsset) async throws -> (VideoGeometry, AVAssetTrack) {
        guard let track = try await asset.loadTracks(withMediaType: .video).first else { throw FramingError.noVideoTrack }
        let (naturalSize, transform) = try await track.load(.naturalSize, .preferredTransform)
        let shown = CGRect(origin: .zero, size: naturalSize).applying(transform)
        let geometry = VideoGeometry(
            displaySize: CGSize(width: abs(shown.width).rounded(), height: abs(shown.height).rounded()),
            naturalSize: naturalSize,
            preferredTransform: transform
        )
        return (geometry, track)
    }

    /// 회전을 반영한 화면 크기만 (기록 추가 미리보기의 구도 계산)
    static func displaySize(of url: URL) async throws -> CGSize {
        try await videoGeometry(of: AVURLAsset(url: url)).0.displaySize
    }

    /// 내보낼 9:16 크기: 잘라낸 크기를 넘지 않고 `maxVideoSize` 안쪽, 짝수 픽셀 (H.264)
    static func renderSize(forCrop crop: CGSize) -> CGSize {
        let shrink = min(1, maxVideoSize.width / max(crop.width, 1), maxVideoSize.height / max(crop.height, 1))
        func even(_ v: CGFloat) -> CGFloat { max(2, (v * shrink / 2).rounded(.down) * 2) }
        return CGSize(width: even(crop.width), height: even(crop.height))
    }

    /// 원본 픽셀 → 구운 영상 픽셀 변환: 회전(화면 방향으로, 왼쪽 위를 0, 0 에 맞춤) → 잘라낼 자리로 이동 → 크기 맞춤
    static func renderTransform(geometry: VideoGeometry, crop: CGRect, renderSize: CGSize) -> CGAffineTransform {
        let rotated = CGRect(origin: .zero, size: geometry.naturalSize).applying(geometry.preferredTransform)
        let upright = geometry.preferredTransform
            .concatenating(CGAffineTransform(translationX: -rotated.minX, y: -rotated.minY))
        return upright
            .concatenating(CGAffineTransform(translationX: -crop.minX, y: -crop.minY))
            .concatenating(CGAffineTransform(scaleX: renderSize.width / crop.width, y: renderSize.height / crop.height))
    }

    /// 원본 영상의 [start, start + length) 구간을 구도대로 9:16 으로 잘라 임시 파일(`MediaTempFiles`)로 내보낸다.
    /// 소리 트랙이 있으면 같이 나간다. 실패하면 만든 파일을 지우고 던진다.
    static func exportFramedVideo(
        from sourceURL: URL, start: Double, length: Double, framing: CutFraming
    ) async throws -> URL {
        let asset = AVURLAsset(url: sourceURL)
        let (geometry, track) = try await videoGeometry(of: asset)
        let duration = try await asset.load(.duration)
        let frameRate = try await track.load(.nominalFrameRate)
        let total = duration.seconds
        let safeStart = max(0, min(start, max(0, total - length)))
        let safeLength = min(length, max(0.1, total - safeStart))

        let crop = framing.cropRect(media: geometry.displaySize)
        guard crop.width >= 2, crop.height >= 2 else { throw FramingError.exportFailed("crop \(crop)") }
        let size = renderSize(forCrop: crop.size)

        let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: track)
        layer.setTransform(renderTransform(geometry: geometry, crop: crop, renderSize: size), at: .zero)
        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = CMTimeRange(start: .zero, duration: duration)
        instruction.layerInstructions = [layer]
        let composition = AVMutableVideoComposition()
        composition.renderSize = size
        let fps = frameRate > 1 ? min(Double(frameRate), 60) : 30
        composition.frameDuration = CMTime(value: 1, timescale: CMTimeScale(fps.rounded()))
        composition.instructions = [instruction]

        guard let session = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHighestQuality) else {
            throw FramingError.exportUnavailable
        }
        let useMP4 = session.supportedFileTypes.contains(.mp4)
        let outputURL = MediaTempFiles.makeURL(extension: useMP4 ? "mp4" : "mov")
        session.outputURL = outputURL
        session.outputFileType = useMP4 ? .mp4 : .mov
        session.videoComposition = composition
        session.timeRange = CMTimeRange(
            start: CMTime(seconds: safeStart, preferredTimescale: 600),
            duration: CMTime(seconds: safeLength, preferredTimescale: 600)
        )
        await session.export()
        guard session.status == .completed else {
            MediaTempFiles.remove(outputURL)
            throw FramingError.exportFailed(session.error?.localizedDescription ?? "status \(session.status.rawValue)")
        }
        return outputURL
    }
}
