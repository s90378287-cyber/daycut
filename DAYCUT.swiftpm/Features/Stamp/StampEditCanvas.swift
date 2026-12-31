import SwiftUI

/// 스탬프 편집 캔버스 (9:16): 사진/영상 위에 붙인 스탬프를 하나씩 얹고 손으로 바꾼다.
///
/// - 탭: 그 스탬프 선택 (선택 테두리 · 순서 번호 · × 삭제 버튼)
/// - 한 손가락 드래그: 자유 위치로 이동 (중심을 이미지 영역 기준 0~1 비율로 저장)
/// - 두 손가락 핀치 · 회전: 선택한 스탬프의 크기 · 각도
///
/// 스탬프 그림은 `StampRenderer.piece` (저장 · 영상 · 월간 영상과 같은 조각 이미지)를
/// 같은 중심 · 크기 · 회전으로 얹어서, 여기서 보이는 그대로 저장된다. 배열 뒤쪽이 위 레이어다.
/// 무료 버전 워터마크는 내보내기와 같은 자리에 맨 위로 고정해 보여 준다 (끌기 · 삭제 대상 아님).
/// 프레임 스탬프(화면 전체 템플릿)는 사진/영상 바로 위 · 다른 스탬프 아래에 화면 전체로 깔고 손으로 옮기지 않는다
/// (자체 DAYCUT 표기가 있어 이때는 기본 워터마크를 보이지 않는다 — 내보내기와 같다).
struct StampEditCanvas: View {
    let media: StampCanvas.Media
    @Binding var stamps: [StampSelection]
    @Binding var selectedID: UUID?
    let context: StampContext
    let height: CGFloat

    @Environment(\.displayScale) private var displayScale
    @State private var dragStart: DragStart?
    @State private var pinchStart: PinchStart?

    private struct DragStart {
        var id: UUID
        var x: Double
        var y: Double
        /// 이 시작점을 잡을 때까지 이미 끈 거리 (핀치가 끝난 뒤 다시 끌 때 튀지 않게)
        var baseline: CGSize
    }

    private struct PinchStart {
        var id: UUID
        var scale: Double
        var rotation: Double
    }

    private static let space = "stampEditCanvas"

    var body: some View {
        let size = CGSize(width: height * DCLayout.storyAspect, height: height)
        ZStack {
            StampCanvas(media: media, overlay: nil, height: height)
                .accessibilityHidden(true)
            if let frameStamp = stamps.first(where: StampRenderer.isFrame) {
                frameLayer(frameStamp, index: stamps.firstIndex(of: frameStamp) ?? 0, canvasSize: size)
            }
            ForEach(Array(stamps.enumerated()), id: \.element.id) { index, stamp in
                if !StampRenderer.isFrame(stamp) {
                    piece(stamp, index: index, canvasSize: size)
                }
            }
            // 내보내기처럼 스탬프 위 겹에 고정 (손가락 입력은 아래 스탬프로 통과)
            if FeatureFlags.exportWatermark && StampRenderer.showsDefaultWatermark(stamps) {
                WatermarkPreviewLayer()
                    .frame(width: size.width, height: size.height)
            }
            // × 는 스탬프 위가 아니라 맨 위에 따로 얹는다 (끌기 제스처와 겹치지 않게)
            if let selected = stamps.first(where: { $0.id == selectedID }), !StampRenderer.isFrame(selected) {
                deleteButton(for: selected, canvasSize: size)
            }
        }
        .frame(width: size.width, height: size.height)
        .coordinateSpace(.named(Self.space))
        .clipShape(RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous))
        .contentShape(Rectangle())
        .simultaneousGesture(pinchAndRotate)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.s("9:16 미리보기"))
        .accessibilityIdentifier("stamp.canvas")
    }

    // MARK: - 프레임 (화면 전체)

    /// 프레임 스탬프: 캔버스 크기 그대로 그린 투명 그림. 손가락 입력은 아래 사진 · 위 스탬프로 통과시킨다.
    private func frameLayer(_ stamp: StampSelection, index: Int, canvasSize: CGSize) -> some View {
        let title = StampPreset.preset(id: stamp.presetID)?.text(for: context) ?? stamp.presetID
        return Group {
            if let image = StampFrameCache.image(for: stamp, context: context, canvasSize: canvasSize, pixelScale: displayScale) {
                Image(uiImage: image)
                    .resizable()
                    .interpolation(.high)
            } else {
                Color.clear
            }
        }
        .frame(width: canvasSize.width, height: canvasSize.height)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.f("%lld번 스탬프 %@", index + 1, title))
        .accessibilityIdentifier("stamp.frame")
    }

    // MARK: - 스탬프 하나

    private func cachedPiece(_ stamp: StampSelection, canvasSize: CGSize) -> StampRenderer.Piece? {
        let canvasScale = canvasSize.width / StampRenderer.referenceSize.width
        // 키운 스탬프도 흐리지 않게 배율 단계(1 · 2 · 3 · 4배)마다 촘촘히 그린다
        let pixelScale = displayScale * max(1, ceil(CGFloat(stamp.scale)))
        return StampPieceCache.piece(for: stamp, context: context, canvasScale: canvasScale, pixelScale: pixelScale)
    }

    private func centerPoint(of stamp: StampSelection, canvasSize: CGSize) -> CGPoint {
        CGPoint(x: CGFloat(stamp.x ?? 0.5) * canvasSize.width, y: CGFloat(stamp.y ?? 0.5) * canvasSize.height)
    }

    /// 선택 테두리 크기 (스탬프 + 여백, 크기 배율 반영)
    private func selectionSize(_ stamp: StampSelection, piece: StampRenderer.Piece?) -> CGSize {
        let scale = CGFloat(stamp.scale)
        let block = piece.map { CGSize(width: $0.blockSize.width * scale, height: $0.blockSize.height * scale) }
            ?? CGSize(width: 32, height: 32)
        return CGSize(width: block.width + DCSpacing.m * 2, height: block.height + DCSpacing.m * 2)
    }

    private func piece(_ stamp: StampSelection, index: Int, canvasSize: CGSize) -> some View {
        let piece = cachedPiece(stamp, canvasSize: canvasSize)
        let scale = CGFloat(stamp.scale)
        let imageSize = piece.map { CGSize(width: $0.image.size.width * scale, height: $0.image.size.height * scale) }
            ?? CGSize(width: 44, height: 44)
        let center = centerPoint(of: stamp, canvasSize: canvasSize)
        let isSelected = stamp.id == selectedID
        let title = StampPreset.preset(id: stamp.presetID)?.text(for: context, custom: stamp.customText) ?? stamp.presetID

        return ZStack {
            Group {
                if let piece {
                    Image(uiImage: piece.image)
                        .resizable()
                        .interpolation(.high)
                } else {
                    Color.clear
                }
            }
            .frame(width: imageSize.width, height: imageSize.height)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(L10n.f("%lld번 스탬프 %@", index + 1, title))
            .accessibilityValue(Self.describe(stamp))
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityIdentifier("stamp.item.\(index)")
            .accessibilityAction { selectedID = stamp.id }

            if isSelected {
                selectionFrame(selectionSize(stamp, piece: piece), order: index + 1)
            }
        }
        .frame(width: imageSize.width, height: imageSize.height)
        .contentShape(Rectangle())
        .rotationEffect(.radians(stamp.rotation))
        .gesture(drag(stamp.id, canvasSize: canvasSize))
        .position(center)
    }

    /// 선택 테두리(점선) + 오른쪽 위 순서 번호 (× 삭제는 `deleteButton` 이 왼쪽 위 모서리에 얹는다)
    private func selectionFrame(_ frame: CGSize, order: Int) -> some View {
        RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
            .strokeBorder(DCColor.accent, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
            .frame(width: frame.width, height: frame.height)
            .allowsHitTesting(false)
            .overlay(alignment: .topTrailing) {
                Text("\(order)")
                    .font(DCFont.badge)
                    .foregroundStyle(DCColor.accent)
                    .frame(minWidth: 20, minHeight: 20)
                    .background(Circle().fill(DCColor.background))
                    .offset(x: 10, y: -10)
                    .accessibilityHidden(true)
            }
    }

    /// 선택 테두리 왼쪽 위 모서리(회전 반영)에 얹는 × 삭제 버튼
    private func deleteButton(for stamp: StampSelection, canvasSize: CGSize) -> some View {
        let frame = selectionSize(stamp, piece: cachedPiece(stamp, canvasSize: canvasSize))
        let center = centerPoint(of: stamp, canvasSize: canvasSize)
        let angle = stamp.rotation
        let dx = -frame.width / 2
        let dy = -frame.height / 2
        let corner = CGPoint(
            x: center.x + dx * CGFloat(cos(angle)) - dy * CGFloat(sin(angle)),
            y: center.y + dx * CGFloat(sin(angle)) + dy * CGFloat(cos(angle))
        )
        return Button {
            remove(stamp.id)
        } label: {
            Image(systemName: "xmark")
                .font(DCFont.badge)
                .foregroundStyle(DCColor.onAccent)
                .frame(width: 26, height: 26)
                .background(Circle().fill(DCColor.accent))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .position(
            x: min(max(corner.x, 22), canvasSize.width - 22),
            y: min(max(corner.y, 22), canvasSize.height - 22)
        )
        .accessibilityLabel(L10n.s("선택한 스탬프 삭제"))
        .accessibilityIdentifier("stamp.delete")
    }

    // MARK: - 제스처

    /// 한 손가락: 누르면 선택, 끌면 이동 (캔버스 좌표 → 0~1 비율)
    private func drag(_ id: UUID, canvasSize: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space))
            .onChanged { value in
                // 두 손가락 핀치 · 회전 중에는 옮기지 않는다
                guard pinchStart == nil else { return }
                if selectedID != id { selectedID = id }
                guard let index = stamps.firstIndex(where: { $0.id == id }) else { return }
                if dragStart?.id != id {
                    dragStart = DragStart(id: id, x: stamps[index].x ?? 0.5, y: stamps[index].y ?? 0.5, baseline: value.translation)
                }
                guard let start = dragStart, canvasSize.width > 0, canvasSize.height > 0 else { return }
                let dx = value.translation.width - start.baseline.width
                let dy = value.translation.height - start.baseline.height
                stamps[index].x = Self.clampUnit(start.x + Double(dx / canvasSize.width))
                stamps[index].y = Self.clampUnit(start.y + Double(dy / canvasSize.height))
            }
            .onEnded { _ in
                dragStart = nil
            }
    }

    /// 두 손가락: 선택한 스탬프 크기(핀치) · 각도(회전)
    private var pinchAndRotate: some Gesture {
        MagnifyGesture()
            .simultaneously(with: RotateGesture())
            .onChanged { value in
                // 프레임은 늘 화면 전체 (크기 · 회전 없음)
                guard let id = selectedID, let index = stamps.firstIndex(where: { $0.id == id }),
                      !StampRenderer.isFrame(stamps[index]) else { return }
                if pinchStart?.id != id {
                    pinchStart = PinchStart(id: id, scale: stamps[index].scale, rotation: stamps[index].rotation)
                    dragStart = nil
                }
                guard let start = pinchStart else { return }
                let magnification = Double(value.first?.magnification ?? 1)
                let rotation = value.second?.rotation.radians ?? 0
                stamps[index].scale = Self.clampScale(start.scale * magnification)
                stamps[index].rotation = start.rotation + rotation
            }
            .onEnded { _ in
                if let id = pinchStart?.id, let index = stamps.firstIndex(where: { $0.id == id }) {
                    stamps[index].rotation = Self.tidyRotation(stamps[index].rotation)
                }
                pinchStart = nil
            }
    }

    private func remove(_ id: UUID) {
        guard let index = stamps.firstIndex(where: { $0.id == id }) else { return }
        stamps.remove(at: index)
        // 지운 자리 바로 아래 레이어(없으면 맨 위)를 이어서 고른다
        selectedID = stamps.isEmpty ? nil : stamps[min(max(index - 1, 0), stamps.count - 1)].id
    }

    // MARK: - 값 정리

    static func clampUnit(_ value: Double) -> Double {
        value.isFinite ? min(max(value, 0), 1) : 0.5
    }

    static func clampScale(_ value: Double) -> Double {
        guard value.isFinite else { return 1 }
        return min(max(value, StampSelection.scaleRange.lowerBound), StampSelection.scaleRange.upperBound)
    }

    /// -180°~180° 로 맞추고, 0° 가까이(±3°)면 똑바로 붙인다
    static func tidyRotation(_ radians: Double) -> Double {
        guard radians.isFinite else { return 0 }
        var angle = radians.truncatingRemainder(dividingBy: 2 * .pi)
        if angle > .pi { angle -= 2 * .pi }
        if angle < -.pi { angle += 2 * .pi }
        return abs(angle) < 3 * .pi / 180 ? 0 : angle
    }

    /// 접근성 값 · UI 테스트용: "가로 52% · 세로 31% · 크기 100% · 회전 0°"
    static func describe(_ stamp: StampSelection) -> String {
        let x = Int(((stamp.x ?? 0.5) * 100).rounded())
        let y = Int(((stamp.y ?? 0.5) * 100).rounded())
        let scale = Int((stamp.scale * 100).rounded())
        let degrees = Int((stamp.rotation * 180 / .pi).rounded())
        return L10n.f("가로 %lld%% · 세로 %lld%% · 크기 %lld%% · 회전 %lld°", x, y, scale, degrees)
    }
}

/// 편집 캔버스의 스탬프 조각 이미지 캐시 (옮기거나 돌릴 때마다 다시 그리지 않는다)
@MainActor
enum StampPieceCache {
    private final class Box {
        let piece: StampRenderer.Piece
        init(_ piece: StampRenderer.Piece) { self.piece = piece }
    }

    private static let cache: NSCache<NSString, Box> = {
        let cache = NSCache<NSString, Box>()
        cache.countLimit = 80
        return cache
    }()

    static func piece(for stamp: StampSelection, context: StampContext, canvasScale: CGFloat, pixelScale: CGFloat) -> StampRenderer.Piece? {
        let text = StampPreset.preset(id: stamp.presetID)?.text(for: context, custom: stamp.customText) ?? ""
        let key = [
            stamp.presetID, stamp.ink.hex, stamp.position.isLeading ? "L" : "R", text,
            context.category?.rawValue ?? "-", context.day.key, "\(context.countInMonth)",
            // 운동 기록 · 메모 스탬프: 값이 없을 때의 안내 방식도 그림을 바꾼다 (메모 글자는 위 text 에 들어 있다)
            "\(context.metricsHint)", "\(context.memoHint)",
            String(format: "%.4f", canvasScale), String(format: "%.1f", pixelScale),
        ].joined(separator: "|") as NSString
        if let cached = cache.object(forKey: key) { return cached.piece }
        guard let piece = StampRenderer.piece(for: stamp, context: context, canvasScale: canvasScale, pixelScale: pixelScale) else {
            return nil
        }
        cache.setObject(Box(piece), forKey: key)
        return piece
    }
}

/// 편집 캔버스 프레임 그림 캐시 (끌기 · 핀치로 다시 그릴 때마다 화면 전체를 새로 그리지 않는다)
@MainActor
enum StampFrameCache {
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 8
        return cache
    }()

    static func image(for stamp: StampSelection, context: StampContext, canvasSize: CGSize, pixelScale: CGFloat) -> UIImage? {
        guard let frame = StampFrame(presetID: stamp.presetID), canvasSize.width > 0, canvasSize.height > 0 else { return nil }
        let key = [
            frame.rawValue, stamp.ink.hex, context.category?.rawValue ?? "-", context.day.key, "\(context.countInMonth)",
            context.time.map { "\(Int($0.timeIntervalSince1970 / 60))" } ?? "-", "\(context.metrics.hashValue)",
            String(format: "%.1fx%.1f@%.1f", canvasSize.width, canvasSize.height, pixelScale),
        ].joined(separator: "|") as NSString
        if let cached = cache.object(forKey: key) { return cached }
        let format = UIGraphicsImageRendererFormat()
        format.scale = pixelScale
        format.opaque = false
        format.preferredRange = .standard
        let image = UIGraphicsImageRenderer(size: canvasSize, format: format).image { _ in
            StampRenderer.drawFrame(frame, ink: stamp.ink, context: context, canvasSize: canvasSize)
        }
        cache.setObject(image, forKey: key)
        return image
    }
}
