import AVFoundation
import UIKit

/// 고른 사진 · 영상을 앱 전용 폴더(`Documents/cuts/yyyy-MM/`)로 복사한다.
/// 사진은 방향을 바로잡고 줄여 JPEG 로, 영상은 고른 1~3초 구간만 잘라 MP4 로 남긴다.
enum MediaImporter {
    enum ImportError: LocalizedError {
        case imageEncodingFailed
        case exportUnavailable
        case exportFailed(String)
        case noVideoTrack

        var errorDescription: String? {
            switch self {
            case .imageEncodingFailed: return L10n.s("사진을 저장하지 못했어요.")
            case .exportUnavailable: return L10n.s("이 영상은 자를 수 없어요.")
            case .exportFailed(let reason): return L10n.f("영상을 자르지 못했어요. (%@)", reason)
            case .noVideoTrack: return L10n.s("영상에서 화면을 찾지 못했어요.")
            }
        }
    }

    /// 저장할 사진의 긴 변 최대 픽셀 (1080×1920 영상에서 살짝 확대해도 선명하도록)
    static let photoMaxLongSide: CGFloat = 2400
    /// 캘린더 썸네일 긴 변 픽셀
    static let thumbnailMaxLongSide: CGFloat = 360

    // MARK: - 사진

    static func importPhoto(
        _ image: UIImage,
        id: UUID,
        month: CutMonth,
        rootURL: URL
    ) async throws -> CutMedia {
        let folder = try monthFolder(month, rootURL: rootURL)
        let normalized = resized(image, maxLongSide: photoMaxLongSide)
        let thumbnail = resized(image, maxLongSide: thumbnailMaxLongSide)
        guard let photoData = normalized.jpegData(compressionQuality: 0.9),
              let thumbData = thumbnail.jpegData(compressionQuality: 0.8)
        else { throw ImportError.imageEncodingFailed }

        let fileName = "\(id.uuidString).jpg"
        let thumbName = "\(id.uuidString)-thumb.jpg"
        try photoData.write(to: folder.appendingPathComponent(fileName), options: [.atomic])
        try thumbData.write(to: folder.appendingPathComponent(thumbName), options: [.atomic])

        return CutMedia(
            kind: .photo,
            filePath: "\(month.key)/\(fileName)",
            thumbnailPath: "\(month.key)/\(thumbName)",
            duration: 0,
            hasAudio: false,
            pixelWidth: Int(normalized.size.width * normalized.scale),
            pixelHeight: Int(normalized.size.height * normalized.scale)
        )
    }

    /// 방향(EXIF)을 반영해 다시 그리면서 긴 변을 maxLongSide 이하로 줄인다.
    static func resized(_ image: UIImage, maxLongSide: CGFloat) -> UIImage {
        let pixelSize = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        let longSide = max(pixelSize.width, pixelSize.height)
        let ratio = longSide > maxLongSide ? maxLongSide / longSide : 1
        let target = CGSize(width: (pixelSize.width * ratio).rounded(), height: (pixelSize.height * ratio).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }

    // MARK: - 영상

    /// 원본 영상에서 [start, start + length) 구간만 잘라 저장한다.
    static func importVideo(
        from sourceURL: URL,
        start: Double,
        length: Double,
        id: UUID,
        month: CutMonth,
        rootURL: URL
    ) async throws -> CutMedia {
        let folder = try monthFolder(month, rootURL: rootURL)
        let asset = AVURLAsset(url: sourceURL)
        let total = try await asset.load(.duration).seconds
        let safeStart = max(0, min(start, max(0, total - length)))
        let safeLength = min(length, max(0.1, total - safeStart))
        let range = CMTimeRange(
            start: CMTime(seconds: safeStart, preferredTimescale: 600),
            duration: CMTime(seconds: safeLength, preferredTimescale: 600)
        )

        guard let session = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHighestQuality) else {
            throw ImportError.exportUnavailable
        }
        let useMP4 = session.supportedFileTypes.contains(.mp4)
        let fileName = "\(id.uuidString).\(useMP4 ? "mp4" : "mov")"
        let outputURL = folder.appendingPathComponent(fileName)
        try? FileManager.default.removeItem(at: outputURL)
        session.outputURL = outputURL
        session.outputFileType = useMP4 ? .mp4 : .mov
        session.timeRange = range
        session.shouldOptimizeForNetworkUse = true
        await session.export()
        guard session.status == .completed else {
            try? FileManager.default.removeItem(at: outputURL)
            throw ImportError.exportFailed(session.error?.localizedDescription ?? "status \(session.status.rawValue)")
        }

        let clip = AVURLAsset(url: outputURL)
        let info = try await videoInfo(of: clip)

        // 썸네일: 자른 구간의 첫 화면
        let thumbName = "\(id.uuidString)-thumb.jpg"
        let thumbnail = try await firstFrame(of: clip, maxLongSide: thumbnailMaxLongSide)
        guard let thumbData = thumbnail.jpegData(compressionQuality: 0.8) else {
            try? FileManager.default.removeItem(at: outputURL)
            throw ImportError.imageEncodingFailed
        }
        try thumbData.write(to: folder.appendingPathComponent(thumbName), options: [.atomic])

        return CutMedia(
            kind: .video,
            filePath: "\(month.key)/\(fileName)",
            thumbnailPath: "\(month.key)/\(thumbName)",
            duration: info.duration,
            hasAudio: info.hasAudio,
            pixelWidth: Int(info.displaySize.width),
            pixelHeight: Int(info.displaySize.height)
        )
    }

    struct VideoInfo {
        var duration: Double
        var hasAudio: Bool
        /// 회전(preferredTransform)을 반영한 화면 크기
        var displaySize: CGSize
    }

    static func videoInfo(of asset: AVAsset) async throws -> VideoInfo {
        let duration = try await asset.load(.duration).seconds
        let audioTracks = try await asset.loadTracks(withMediaType: .audio)
        guard let videoTrack = try await asset.loadTracks(withMediaType: .video).first else {
            throw ImportError.noVideoTrack
        }
        let (naturalSize, transform) = try await videoTrack.load(.naturalSize, .preferredTransform)
        let rotated = CGRect(origin: .zero, size: naturalSize).applying(transform)
        return VideoInfo(
            duration: duration,
            hasAudio: !audioTracks.isEmpty,
            displaySize: CGSize(width: abs(rotated.width).rounded(), height: abs(rotated.height).rounded())
        )
    }

    static func firstFrame(of asset: AVAsset, maxLongSide: CGFloat) async throws -> UIImage {
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: maxLongSide, height: maxLongSide)
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = CMTime(seconds: 0.1, preferredTimescale: 600)
        let (cgImage, _) = try await generator.image(at: .zero)
        return UIImage(cgImage: cgImage)
    }

    // MARK: - 폴더

    static func monthFolder(_ month: CutMonth, rootURL: URL) throws -> URL {
        let folder = rootURL.appendingPathComponent(month.key, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    /// 컷의 사진 · 영상 · 썸네일 파일을 지운다 (없으면 넘어간다).
    static func removeFiles(of media: CutMedia, rootURL: URL) {
        for path in [media.filePath, media.thumbnailPath] {
            try? FileManager.default.removeItem(at: rootURL.appendingPathComponent(path))
        }
    }
}
