import AVFoundation
import CoreTransferable
import ImageIO
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// 기록 추가 화면에서 고른 사진 또는 영상
enum PickedMedia {
    case photo(UIImage)
    /// 임시 폴더에 복사해 둔 원본 영상과 길이(초)
    case video(url: URL, duration: Double)

    var temporaryVideoURL: URL? {
        if case .video(let url, _) = self { return url }
        return nil
    }
}

/// 사진첩에서 고른 영상을 임시 폴더로 복사해 받는다.
struct PickedMovie: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let ext = received.file.pathExtension.isEmpty ? "mov" : received.file.pathExtension
            let copy = MediaTempFiles.makeURL(extension: ext)
            try FileManager.default.copyItem(at: received.file, to: copy)
            return PickedMovie(url: copy)
        }
    }
}

/// 원본 영상을 잠시 두는 임시 폴더. 저장하면 앱 폴더에 잘라 복사하므로 임시 파일은 지운다.
enum MediaTempFiles {
    static var folder: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("daycut-import", isDirectory: true)
    }

    static func makeURL(extension ext: String) -> URL {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("\(UUID().uuidString).\(ext)")
    }

    static func removeAll() {
        try? FileManager.default.removeItem(at: folder)
    }

    static func remove(_ url: URL?) {
        guard let url else { return }
        try? FileManager.default.removeItem(at: url)
    }
}

enum ImageDownsampler {
    /// 큰 사진을 메모리에 통째로 풀지 않고 긴 변 maxPixel 로 줄여 읽는다 (방향 반영).
    static func downsample(_ data: Data, maxPixel: CGFloat) -> UIImage? {
        let options = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, options) else { return nil }
        let thumbnailOptions = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
        ] as CFDictionary
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}

/// 영상 길이 · 구간 계산 (화면과 자체 점검이 같이 쓴다)
enum TrimMath {
    /// 고를 수 있는 길이: 1초 · 2초 · 3초 중 영상보다 길지 않은 것
    static func lengthOptions(forDuration duration: Double) -> [Double] {
        [1, 2, 3].filter { $0 <= duration + 0.05 }
    }

    /// 처음 고를 길이: 2초 (영상이 더 짧으면 고를 수 있는 가장 긴 길이, 1초보다 짧으면 전체)
    static func defaultLength(forDuration duration: Double) -> Double {
        let options = lengthOptions(forDuration: duration)
        if options.contains(2) { return 2 }
        return options.last ?? max(0.1, duration)
    }

    /// 시작 위치가 영상 끝을 넘지 않게 맞춘다
    static func clampedStart(_ start: Double, length: Double, duration: Double) -> Double {
        max(0, min(start, max(0, duration - length)))
    }
}

extension AVURLAsset {
    func durationSeconds() async -> Double {
        (try? await load(.duration).seconds) ?? 0
    }
}
