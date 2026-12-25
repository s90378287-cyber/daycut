import AVFoundation
import UIKit

/// 정지 이미지(이미 1080×1920 으로 채운 것)를 짧은 무음 영상 파일로 만든다.
/// 같은 그림을 처음과 끝 두 장만 넣어 빠르게 만들고, 줌(Ken Burns) 움직임은 합성할 때 준다.
enum StillClipWriter {
    struct WriteError: LocalizedError {
        let reason: String
        var errorDescription: String? { L10n.f("정지 화면을 영상으로 바꾸지 못했어요. (%@)", reason) }
    }

    static func write(_ image: UIImage, duration: Double, to url: URL) async throws {
        guard let cgImage = image.cgImage else { throw WriteError(reason: "no cgImage") }
        let width = cgImage.width
        let height = cgImage.height
        try? FileManager.default.removeItem(at: url)

        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
        ])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: width,
            kCVPixelBufferHeightKey as String: height,
        ])
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? WriteError(reason: "startWriting") }
        writer.startSession(atSourceTime: .zero)

        guard let pool = adaptor.pixelBufferPool else { throw WriteError(reason: "no pixel buffer pool") }
        var created: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &created)
        guard let buffer = created else { throw WriteError(reason: "no pixel buffer") }
        CVPixelBufferLockBaseAddress(buffer, [])
        let context = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer),
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        )
        context?.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        CVPixelBufferUnlockBaseAddress(buffer, [])
        guard context != nil else { throw WriteError(reason: "no bitmap context") }

        let total = CMTime(seconds: duration, preferredTimescale: 600)
        let lastFrame = CMTimeSubtract(total, CMTime(value: 1, timescale: 30))
        for time in [CMTime.zero, lastFrame] {
            while !input.isReadyForMoreMediaData {
                try await Task.sleep(nanoseconds: 5_000_000)
            }
            guard adaptor.append(buffer, withPresentationTime: time) else {
                throw writer.error ?? WriteError(reason: "append")
            }
        }
        input.markAsFinished()
        writer.endSession(atSourceTime: total)
        await writer.finishWriting()
        guard writer.status == .completed else {
            throw writer.error ?? WriteError(reason: "status \(writer.status.rawValue)")
        }
    }
}
