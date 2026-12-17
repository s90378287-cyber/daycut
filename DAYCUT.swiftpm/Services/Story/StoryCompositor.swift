import AVFoundation
import CoreImage
import Metal

/// 한 화면 지시 구간 (StoryComposer 가 만든다).
///
/// 아래 `StoryCompositor` 가 이 지시대로 프레임마다 그린다:
/// 검은 바탕 → 레이어(아래부터) 위치 · 불투명도 → 그 시각의 오버레이(스탬프 · 날짜).
final class StoryInstruction: NSObject, AVVideoCompositionInstructionProtocol {
    struct Layer {
        let trackID: CMPersistentTrackID
        /// 원본 프레임(위가 y = 0) → 캔버스(위가 y = 0). 구간 처음 → 끝으로 선형 보간
        let fromTransform: CGAffineTransform
        let toTransform: CGAffineTransform
        let fromOpacity: Float
        let toOpacity: Float
    }

    /// 캔버스 크기 투명 그림. [start, end) 초 동안 얹는다
    struct Overlay {
        let image: CIImage
        let start: Double
        let end: Double
    }

    var timeRange: CMTimeRange
    let enablePostProcessing = false
    let containsTweening = true
    let requiredSourceTrackIDs: [NSValue]?
    let passthroughTrackID = kCMPersistentTrackID_Invalid

    /// 첫 번째가 맨 위
    let layers: [Layer]
    let overlays: [Overlay]

    init(timeRange: CMTimeRange, layers: [Layer], overlays: [Overlay]) {
        self.timeRange = timeRange
        self.layers = layers
        self.overlays = overlays
        let trackIDs = Array(Set(layers.map(\.trackID))).sorted()
        self.requiredSourceTrackIDs = trackIDs.map { NSNumber(value: $0) }
        super.init()
    }

    /// 구간 안에서 0 ~ 1
    func progress(at time: CMTime) -> CGFloat {
        let duration = timeRange.duration.seconds
        guard duration > 0 else { return 0 }
        return CGFloat(min(max(CMTimeSubtract(time, timeRange.start).seconds / duration, 0), 1))
    }
}

/// 9:16 영상 합성기 (Core Image).
///
/// AVFoundation 기본 합성기 + `AVVideoCompositionCoreAnimationTool` 대신 쓴다.
/// 시뮬레이터(GPU 없는 CI 러너)에서도 같은 결과가 나오도록 그리기를 직접 한다.
/// 실기기는 Metal, 시뮬레이터는 CPU 렌더러를 쓴다.
final class StoryCompositor: NSObject, AVVideoCompositing {
    private static let context: CIContext = {
        #if targetEnvironment(simulator)
        return CIContext(options: [.useSoftwareRenderer: true, .cacheIntermediates: false])
        #else
        if let device = MTLCreateSystemDefaultDevice() {
            return CIContext(mtlDevice: device, options: [.cacheIntermediates: false])
        }
        return CIContext(options: [.cacheIntermediates: false])
        #endif
    }()

    private static let outputColorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

    private let queue = DispatchQueue(label: "com.hanwool.daycut.compositor")
    private let lock = NSLock()
    private var cancelGeneration = 0

    var sourcePixelBufferAttributes: [String: any Sendable]? {
        [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferIOSurfacePropertiesKey as String: [String: String](),
        ]
    }

    var requiredPixelBufferAttributesForRenderContext: [String: any Sendable] {
        [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferIOSurfacePropertiesKey as String: [String: String](),
        ]
    }

    func renderContextChanged(_ newRenderContext: AVVideoCompositionRenderContext) {}

    func startRequest(_ request: AVAsynchronousVideoCompositionRequest) {
        lock.lock()
        let generation = cancelGeneration
        lock.unlock()
        queue.async { [self] in
            lock.lock()
            let cancelled = generation != cancelGeneration
            lock.unlock()
            if cancelled {
                request.finishCancelledRequest()
                return
            }
            autoreleasepool {
                do {
                    request.finish(withComposedVideoFrame: try render(request))
                } catch {
                    request.finish(with: error)
                }
            }
        }
    }

    func cancelAllPendingVideoCompositionRequests() {
        lock.lock()
        cancelGeneration += 1
        lock.unlock()
    }

    // MARK: - 그리기

    struct RenderError: LocalizedError {
        let reason: String
        var errorDescription: String? { "compositor: \(reason)" }
    }

    private func render(_ request: AVAsynchronousVideoCompositionRequest) throws -> CVPixelBuffer {
        guard let instruction = request.videoCompositionInstruction as? StoryInstruction else {
            throw RenderError(reason: "unexpected instruction")
        }
        guard let output = request.renderContext.newPixelBuffer() else {
            throw RenderError(reason: "no output buffer")
        }
        let size = request.renderContext.size
        let canvas = CGRect(origin: .zero, size: size)
        let time = request.compositionTime
        let progress = instruction.progress(at: time)

        var image = CIImage(color: .black).cropped(to: canvas)
        // 아래 레이어부터 쌓는다
        for layer in instruction.layers.reversed() {
            guard let buffer = request.sourceFrame(byTrackID: layer.trackID) else { continue }
            let source = CIImage(cvPixelBuffer: buffer)
            let transform = Self.interpolate(layer.fromTransform, layer.toTransform, progress)
            var placed = source.transformed(by: Self.coreImageTransform(
                transform, sourceHeight: source.extent.height, canvasHeight: size.height
            ))
            let opacity = layer.fromOpacity + (layer.toOpacity - layer.fromOpacity) * Float(progress)
            if opacity <= 0.001 { continue }
            if opacity < 0.999 {
                placed = placed.applyingFilter("CIColorMatrix", parameters: [
                    "inputAVector": CIVector(x: 0, y: 0, z: 0, w: CGFloat(opacity)),
                ])
            }
            image = placed.composited(over: image)
        }

        let seconds = time.seconds
        for overlay in instruction.overlays where seconds >= overlay.start && seconds < overlay.end {
            image = Self.fitted(overlay.image, to: size).composited(over: image)
        }

        Self.context.render(image.cropped(to: canvas), to: output, bounds: canvas, colorSpace: Self.outputColorSpace)
        return output
    }

    /// 위가 y = 0 인 좌표의 변환을 Core Image 좌표(아래가 y = 0)로 바꾼다.
    static func coreImageTransform(_ transform: CGAffineTransform, sourceHeight: CGFloat, canvasHeight: CGFloat) -> CGAffineTransform {
        let flipSource = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: sourceHeight)
        let flipCanvas = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: canvasHeight)
        return flipSource.concatenating(transform).concatenating(flipCanvas)
    }

    static func interpolate(_ a: CGAffineTransform, _ b: CGAffineTransform, _ t: CGFloat) -> CGAffineTransform {
        guard t > 0 else { return a }
        guard t < 1 else { return b }
        func mix(_ x: CGFloat, _ y: CGFloat) -> CGFloat { x + (y - x) * t }
        return CGAffineTransform(
            a: mix(a.a, b.a), b: mix(a.b, b.b), c: mix(a.c, b.c), d: mix(a.d, b.d),
            tx: mix(a.tx, b.tx), ty: mix(a.ty, b.ty)
        )
    }

    /// 오버레이가 캔버스와 크기가 다르면 캔버스에 맞춘다
    private static func fitted(_ image: CIImage, to size: CGSize) -> CIImage {
        let extent = image.extent
        guard extent.width > 0, extent.height > 0,
              abs(extent.width - size.width) > 0.5 || abs(extent.height - size.height) > 0.5
        else { return image }
        return image
            .transformed(by: CGAffineTransform(translationX: -extent.minX, y: -extent.minY))
            .transformed(by: CGAffineTransform(scaleX: size.width / extent.width, y: size.height / extent.height))
    }
}
