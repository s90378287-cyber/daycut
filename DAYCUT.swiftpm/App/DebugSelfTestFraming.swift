#if DEBUG
import AVFoundation
import UIKit

/// 1.5 기록 추가 화면 구도 맞추기 (`CutFraming` · `MediaFraming`) 자체 점검:
/// 확대 · 이동 계산(빈 곳 없음) · 사진 9:16 자르기 · 영상 9:16 굽기(회전 · 소리 · 구간) · 구운 파일 저장.
extension DebugSelfTest {
    // MARK: - 계산

    static func framingMathChecks() -> String? {
        func near(_ a: CGFloat, _ b: CGFloat, _ tolerance: CGFloat = 0.5) -> Bool { abs(a - b) <= tolerance }
        let landscape = CGSize(width: 1600, height: 900)
        let portrait = CGSize(width: 1080, height: 1920)

        // 기본 구도 = 예전 꽉 채우기 가운데
        guard CutFraming.identity.isIdentity, CutFraming(scale: 1.001, offset: .zero).isIdentity,
              !CutFraming(scale: 1.2, offset: .zero).isIdentity, !CutFraming(scale: 1, offset: CGSize(width: 0.05, height: 0)).isIdentity
        else { return "isIdentity" }
        let full = CutFraming.identity.cropRect(media: portrait)
        guard near(full.minX, 0), near(full.minY, 0), near(full.width, 1080), near(full.height, 1920) else {
            return "identity crop of 9:16 should be whole: \(full)"
        }
        let center = CutFraming.identity.cropRect(media: landscape)
        guard near(center.height, 900), near(center.width, 506.25), near(center.midX, 800), near(center.minY, 0) else {
            return "identity crop of landscape should be centered 9:16: \(center)"
        }

        // 확대는 1 ~ 4배, 이동은 빈 곳이 생기지 않는 만큼만
        guard CutFraming(scale: 0.3, offset: .zero).clamped(media: portrait).scale == 1,
              CutFraming(scale: 9, offset: .zero).clamped(media: portrait).scale == CutFraming.maxScale
        else { return "scale clamp" }
        guard CutFraming(scale: 1, offset: CGSize(width: 0.3, height: 0.3)).clamped(media: portrait).offset == .zero else {
            return "9:16 at 1x should not move"
        }
        let leftMost = CutFraming(scale: 1, offset: CGSize(width: 5, height: 5)).cropRect(media: landscape)
        let rightMost = CutFraming(scale: 1, offset: CGSize(width: -5, height: -5)).cropRect(media: landscape)
        guard near(leftMost.minX, 0), near(leftMost.minY, 0), near(rightMost.maxX, 1600), near(rightMost.maxY, 900) else {
            return "offset clamp: \(leftMost) \(rightMost)"
        }
        // 2배: 가운데 절반 크기, 늘 원본 안쪽 · 9:16
        let zoomed = CutFraming(scale: 2, offset: .zero).cropRect(media: portrait)
        guard near(zoomed.width, 540), near(zoomed.height, 960), near(zoomed.midX, 540), near(zoomed.midY, 960) else {
            return "2x crop \(zoomed)"
        }
        for framing in [CutFraming(scale: 3.7, offset: CGSize(width: 0.9, height: -0.4)), CutFraming(scale: 1.4, offset: CGSize(width: -2, height: 2))] {
            for media in [landscape, portrait, CGSize(width: 1000, height: 1000)] {
                let crop = framing.cropRect(media: media)
                guard crop.minX >= -0.01, crop.minY >= -0.01, crop.maxX <= media.width + 0.01, crop.maxY <= media.height + 0.01,
                      abs(crop.width / crop.height - CutFraming.aspect) < 0.005
                else { return "crop outside or not 9:16: \(crop) in \(media)" }
            }
        }

        // 미리보기 자리: 칸을 늘 덮는다 · 끌기는 칸 크기 비율로
        let frame = CGSize(width: 236.25, height: 420)
        for framing in [CutFraming.identity, CutFraming(scale: 2.5, offset: CGSize(width: 0.6, height: -0.6))] {
            let rect = framing.displayRect(media: landscape, frame: frame)
            guard rect.minX <= 0.01, rect.minY <= 0.01, rect.maxX >= frame.width - 0.01, rect.maxY >= frame.height - 0.01 else {
                return "display rect leaves a gap: \(rect)"
            }
        }
        let dragged = CutFraming(scale: 2, offset: .zero)
            .adjusted(magnification: 1, translation: CGSize(width: frame.width * 0.1, height: 0), frame: frame, media: portrait)
        guard near(dragged.offset.width, 0.1, 0.001), dragged.scale == 2 else { return "drag → offset \(dragged)" }
        let pinched = CutFraming.identity.adjusted(magnification: 1.5, translation: .zero, frame: frame, media: portrait)
        guard near(pinched.scale, 1.5, 0.001) else { return "pinch → scale \(pinched)" }

        // 굽는 영상 크기: 1080×1920 이하 · 짝수
        guard MediaFraming.renderSize(forCrop: CGSize(width: 2160, height: 3840)) == CGSize(width: 1080, height: 1920),
              MediaFraming.renderSize(forCrop: CGSize(width: 181, height: 321.7)) == CGSize(width: 180, height: 320)
        else { return "render size" }
        return nil
    }

    // MARK: - 사진

    static func framedPhotoRoundTrip() async -> String? {
        let root = makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        do {
            // 가로 사진: 왼쪽 절반 빨강 · 오른쪽 절반 파랑
            let source = splitImage(width: 1600, height: 900)
            let left = MediaFraming.croppedPhoto(source, framing: CutFraming(scale: 1, offset: CGSize(width: 5, height: 0)))
            let right = MediaFraming.croppedPhoto(source, framing: CutFraming(scale: 1, offset: CGSize(width: -5, height: 0)))
            for (name, image) in [("left", left), ("right", right)] {
                let size = MediaFraming.pixelSize(of: image)
                guard abs(size.width / size.height - CutFraming.aspect) < 0.01, abs(size.height - 900) <= 1 else {
                    return "\(name) crop size \(size)"
                }
            }
            guard let lp = SelfTestPixels(left), let rp = SelfTestPixels(right) else { return "unreadable crop" }
            let l = lp.pixel(lp.width / 2, lp.height / 2), r = rp.pixel(rp.width / 2, rp.height / 2)
            guard l.r > 200, l.b < 60, r.b > 200, r.r < 60 else { return "crop shows the wrong side: left \(l) right \(r)" }

            // 2배 확대 가운데: 원본 픽셀 그대로 (키우지 않는다) — 높이 450
            let zoomed = MediaFraming.croppedPhoto(source, framing: CutFraming(scale: 2, offset: .zero))
            guard abs(MediaFraming.pixelSize(of: zoomed).height - 450) <= 1 else { return "zoomed size \(zoomed.size)" }

            // 구운 사진을 저장하면 컷도 9:16
            let store = CutStore(repository: try JSONCutRepository(rootURL: root))
            let cut = try await store.save(CutDraft(day: CutDay.today(), source: .photo(left), category: nil, stamps: []))
            let ratio = CGFloat(cut.media.pixelWidth) / CGFloat(max(cut.media.pixelHeight, 1))
            guard abs(ratio - CutFraming.aspect) < 0.01 else { return "saved photo not 9:16: \(cut.media.pixelWidth)x\(cut.media.pixelHeight)" }
            return nil
        } catch {
            return "error \(error)"
        }
    }

    // MARK: - 영상

    static func framedVideoRoundTrip() async -> String? {
        let root = makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        var baked: URL?
        defer { MediaTempFiles.remove(baked) }
        do {
            // 가로 640×360 으로 찍히고 90도 회전 정보가 붙은 4초 영상(화면에서는 세로 360×640) + 소리
            // 원본 위쪽 절반은 밝고 아래쪽 절반은 어둡다 → 화면에서는 한쪽 옆이 밝다
            let source = root.appendingPathComponent("framing-source.mov")
            try await writeSplitVideoWithAudio(to: source, seconds: 4, width: 640, height: 360)
            let sourceAsset = AVURLAsset(url: source)
            let (geometry, _) = try await MediaFraming.videoGeometry(of: sourceAsset)
            guard geometry.displaySize == CGSize(width: 360, height: 640) else { return "source display \(geometry.displaySize)" }
            let sourceAudio = try await sourceAsset.loadTracks(withMediaType: .audio)
            guard !sourceAudio.isEmpty else { return "source has no audio" }

            // 화면에 보이는 원본 (회전 반영) — 왼쪽 · 오른쪽 밝기가 달라야 점검이 된다
            let reference = try await frame(of: sourceAsset, at: 1.5)
            let refLeft = reference.pixel(reference.width / 4, reference.height / 2).r
            let refRight = reference.pixel(reference.width * 3 / 4, reference.height / 2).r
            guard abs(refLeft - refRight) > 100 else { return "test pattern not visible: \(refLeft) vs \(refRight)" }

            // 2배 확대 + 끝까지 오른쪽으로 옮김 = 화면 왼쪽 절반의 가운데 세로 절반, 1~3초 구간
            let framing = CutFraming(scale: 2, offset: CGSize(width: 5, height: 0)).clamped(media: geometry.displaySize)
            let crop = framing.cropRect(media: geometry.displaySize)
            guard abs(crop.minX) < 0.5, abs(crop.width - 180) < 0.5, abs(crop.minY - 160) < 0.5 else { return "video crop \(crop)" }
            let output = try await MediaFraming.exportFramedVideo(from: source, start: 1, length: 2, framing: framing)
            baked = output
            let bakedAsset = AVURLAsset(url: output)
            let info = try await MediaImporter.videoInfo(of: bakedAsset)
            guard info.displaySize == CGSize(width: 180, height: 320) else { return "baked size \(info.displaySize)" }
            guard let bakedTrack = try await bakedAsset.loadTracks(withMediaType: .video).first else { return "baked video track" }
            let bakedTransform = try await bakedTrack.load(.preferredTransform)
            guard bakedTransform.isIdentity else { return "baked video should carry no rotation: \(bakedTransform)" }
            guard abs(info.duration - 2) < 0.2 else { return "baked duration \(info.duration)" }
            guard info.hasAudio else { return "audio track lost" }

            // 방향 · 자리: 구운 화면 = 원본 화면 왼쪽 (밝기가 같고, 오른쪽과는 다르다)
            let bakedFrame = try await frame(of: bakedAsset, at: 0.5)
            let bakedCenter = bakedFrame.pixel(bakedFrame.width / 2, bakedFrame.height / 2).r
            guard abs(bakedCenter - refLeft) < 40, abs(bakedCenter - refRight) > 80 else {
                return "baked frame shows the wrong area or orientation: \(bakedCenter) (left \(refLeft), right \(refRight))"
            }

            // 구운 영상을 그대로 저장하면 9:16 · 소리 있는 컷
            let store = CutStore(repository: try JSONCutRepository(rootURL: root))
            let cut = try await store.save(CutDraft(
                day: CutDay.today(), source: .video(url: output, start: 0, length: 2), category: nil, stamps: []
            ))
            guard cut.media.pixelWidth == 180, cut.media.pixelHeight == 320 else {
                return "saved clip \(cut.media.pixelWidth)x\(cut.media.pixelHeight)"
            }
            guard cut.media.hasAudio else { return "saved clip lost audio" }
            guard abs(cut.media.duration - 2) < 0.2 else { return "saved clip duration \(cut.media.duration)" }
            print(String(format: "[selftest] framed video %.2fs %@", cut.media.duration, "\(info.displaySize)"))
            return nil
        } catch {
            return "error \(error)"
        }
    }

    // MARK: - 도우미

    private static func frame(of asset: AVAsset, at seconds: Double) async throws -> SelfTestPixels {
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = CMTime(seconds: 0.1, preferredTimescale: 600)
        let (image, _) = try await generator.image(at: CMTime(seconds: seconds, preferredTimescale: 600))
        guard let pixels = SelfTestPixels(image) else { throw VideoWriteError(description: "frame unreadable") }
        return pixels
    }

    private static func splitImage(width: CGFloat, height: CGFloat) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width / 2, height: height))
            UIColor.blue.setFill()
            context.fill(CGRect(x: width / 2, y: 0, width: width / 2, height: height))
        }
    }

    /// 90도 회전 정보가 붙은 영상: 원본 위쪽 절반은 밝고(220) 아래쪽 절반은 어둡다(30). 조용한 AAC 소리 트랙을 함께 쓴다.
    private static func writeSplitVideoWithAudio(to url: URL, seconds: Int, width: Int, height: Int) async throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let video = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
        ])
        video.expectsMediaDataInRealTime = false
        video.transform = CGAffineTransform(rotationAngle: .pi / 2)
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: video, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: width,
            kCVPixelBufferHeightKey as String: height,
        ])
        let sampleRate = 44_100
        let audio = AVAssetWriterInput(mediaType: .audio, outputSettings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: sampleRate,
            AVNumberOfChannelsKey: 1,
            AVEncoderBitRateKey: 64_000,
        ])
        audio.expectsMediaDataInRealTime = false
        writer.add(video)
        writer.add(audio)
        guard writer.startWriting() else { throw writer.error ?? VideoWriteError(description: "startWriting") }
        writer.startSession(atSourceTime: .zero)

        var asbd = AudioStreamBasicDescription(
            mSampleRate: Float64(sampleRate), mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kLinearPCMFormatFlagIsSignedInteger | kLinearPCMFormatFlagIsPacked,
            mBytesPerPacket: 2, mFramesPerPacket: 1, mBytesPerFrame: 2, mChannelsPerFrame: 1, mBitsPerChannel: 16, mReserved: 0
        )
        var audioFormat: CMAudioFormatDescription?
        CMAudioFormatDescriptionCreate(
            allocator: nil, asbd: &asbd, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil,
            extensions: nil, formatDescriptionOut: &audioFormat
        )
        guard let audioFormat else { throw VideoWriteError(description: "audio format") }

        // 영상 · 소리를 각자 받을 수 있을 때 넣는다. 한쪽만 기다리면 writer 가 다른 쪽을 기다려 멈춘다
        // (PR #43 첫 실행: "writer input stuck"). 둘 다 받을 수 없을 때만 잠깐 쉰다.
        let fps = 30
        let samplesPerFrame = sampleRate / fps
        let frameCount = seconds * fps
        func appendVideoFrame(_ frame: Int) throws {
            guard let pool = adaptor.pixelBufferPool else { throw VideoWriteError(description: "no pixel buffer pool") }
            var buffer: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
            guard let buffer else { throw VideoWriteError(description: "no pixel buffer") }
            CVPixelBufferLockBaseAddress(buffer, [])
            if let base = CVPixelBufferGetBaseAddress(buffer) {
                let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
                for row in 0..<height {
                    memset(base + row * rowBytes, row < height / 2 ? 220 : 30, rowBytes)
                }
            }
            CVPixelBufferUnlockBaseAddress(buffer, [])
            guard adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: CMTimeScale(fps))) else {
                throw writer.error ?? VideoWriteError(description: "append frame \(frame)")
            }
        }

        // 영상 한 장 길이만큼 조용한 소리
        func appendAudioChunk(_ frame: Int) throws {
            let bytes = samplesPerFrame * 2
            var block: CMBlockBuffer?
            CMBlockBufferCreateWithMemoryBlock(
                allocator: nil, memoryBlock: nil, blockLength: bytes, blockAllocator: nil, customBlockSource: nil,
                offsetToData: 0, dataLength: bytes, flags: kCMBlockBufferAssureMemoryNowFlag, blockBufferOut: &block
            )
            guard let block else { throw VideoWriteError(description: "audio block") }
            CMBlockBufferFillDataBytes(with: 0, blockBuffer: block, offsetIntoDestination: 0, dataLength: bytes)
            var sample: CMSampleBuffer?
            CMAudioSampleBufferCreateReadyWithPacketDescriptions(
                allocator: nil, dataBuffer: block, formatDescription: audioFormat, sampleCount: samplesPerFrame,
                presentationTimeStamp: CMTime(value: CMTimeValue(frame * samplesPerFrame), timescale: CMTimeScale(sampleRate)),
                packetDescriptions: nil, sampleBufferOut: &sample
            )
            guard let sample, audio.append(sample) else {
                throw writer.error ?? VideoWriteError(description: "append audio \(frame)")
            }
        }
        var nextVideo = 0
        var nextAudio = 0
        var idle = 0
        while nextVideo < frameCount || nextAudio < frameCount {
            var progressed = false
            if nextVideo < frameCount, video.isReadyForMoreMediaData {
                try appendVideoFrame(nextVideo)
                nextVideo += 1
                progressed = true
                if nextVideo == frameCount { video.markAsFinished() }
            }
            if nextAudio < frameCount, audio.isReadyForMoreMediaData {
                try appendAudioChunk(nextAudio)
                nextAudio += 1
                progressed = true
                if nextAudio == frameCount { audio.markAsFinished() }
            }
            if progressed {
                idle = 0
            } else {
                idle += 1
                guard idle < 4_000, writer.status == .writing else {
                    throw writer.error ?? VideoWriteError(description: "writer input stuck (video \(nextVideo), audio \(nextAudio))")
                }
                try await Task.sleep(nanoseconds: 5_000_000)
            }
        }

        await writer.finishWriting()
        guard writer.status == .completed else {
            throw writer.error ?? VideoWriteError(description: "finishWriting status \(writer.status.rawValue)")
        }
    }
}
#endif
