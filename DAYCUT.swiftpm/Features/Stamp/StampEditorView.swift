import AVFoundation
import SwiftUI

/// 화면 3. DAYCUT 스탬프 편집 (9:16 인증 카드)
///
/// 9:16 캔버스 위에 사진/영상과 스탬프를 얹어 바로 보여 준다.
/// [저장] 은 달력에 기록하고, [9:16 바로 저장/공유] 는 스탬프를 얹은 1080×1920 사진/영상을 만들어 공유 시트를 연다
/// (공유 시트에서 사진 앱 저장 · 인스타 스토리 공유).
struct StampEditorView: View {
    let source: StoryExporter.CardSource
    let context: StampContext
    let saveTitle: String
    let onSave: (StampSelection?) async throws -> Void

    @State private var stamp: StampSelection?
    @State private var group: StampPreset.Group
    @State private var overlay: UIImage?
    @State private var player: TrimLoopPlayer?
    @State private var busyMessage: String?
    @State private var errorMessage: String?
    @State private var shareOutput: StoryExporter.Output?

    init(
        source: StoryExporter.CardSource,
        context: StampContext,
        initialStamp: StampSelection?,
        saveTitle: String,
        onSave: @escaping (StampSelection?) async throws -> Void
    ) {
        self.source = source
        self.context = context
        self.saveTitle = saveTitle
        self.onSave = onSave
        _stamp = State(initialValue: initialStamp)
        _group = State(initialValue: initialStamp.flatMap { StampPreset.preset(id: $0.presetID)?.group } ?? .english)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: DCSpacing.xl) {
                StampCanvas(media: canvasMedia, overlay: overlay, height: DCLayout.stampCanvasHeight)
                StampControls(stamp: $stamp, group: $group, context: context)
            }
            .padding(.horizontal, DCSpacing.screen)
            .padding(.vertical, DCSpacing.l)
        }
        .scrollIndicators(.hidden)
        .background(DCColor.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) { bottomBar }
        .navigationTitle("스탬프")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(DCColor.background, for: .navigationBar)
        .overlay {
            if let busyMessage {
                DCBusyOverlay(message: busyMessage)
            }
        }
        .task(id: stamp) {
            overlay = stamp.map {
                StampRenderer.overlayImage($0, context: context, canvasSize: DCLayout.stampPreviewRenderSize)
            }
        }
        .onAppear {
            if case .video(let url, let start, let length) = source, player == nil {
                let loop = TrimLoopPlayer(url: url)
                player = loop
                loop.update(start: start, length: length)
            } else {
                player?.restart()
            }
        }
        .onDisappear {
            player?.player.pause()
        }
        .sheet(item: $shareOutput) { output in
            DCShareSheet(items: [output.url])
                .ignoresSafeArea()
        }
        .alert("문제가 생겼어요", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var canvasMedia: StampCanvas.Media {
        switch source {
        case .photo(let image):
            return .photo(image)
        case .video:
            return .video(player?.player)
        }
    }

    private var bottomBar: some View {
        VStack(spacing: DCSpacing.s) {
            Button {
                Task { await save() }
            } label: {
                Text(saveTitle)
            }
            .buttonStyle(DCPrimaryButtonStyle())
            .accessibilityIdentifier("stamp.save")

            Button {
                Task { await share() }
            } label: {
                Label("9:16 바로 저장/공유", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(DCSecondaryButtonStyle())
            .accessibilityIdentifier("stamp.share")
        }
        .disabled(busyMessage != nil)
        .padding(.horizontal, DCSpacing.screen)
        .padding(.vertical, DCSpacing.s)
        .background(DCColor.background.opacity(0.94).ignoresSafeArea(edges: .bottom))
    }

    private func save() async {
        busyMessage = "저장하는 중…"
        player?.player.pause()
        do {
            try await onSave(stamp)
        } catch {
            errorMessage = error.localizedDescription
            player?.restart()
        }
        busyMessage = nil
    }

    private func share() async {
        let isVideo: Bool
        if case .video = source { isVideo = true } else { isVideo = false }
        busyMessage = isVideo ? "9:16 영상을 만드는 중…" : "9:16 카드를 만드는 중…"
        do {
            shareOutput = try await StoryExporter.exportCard(source, stamp: stamp, context: context)
        } catch {
            errorMessage = error.localizedDescription
        }
        busyMessage = nil
    }
}

/// 9:16 미리보기: 사진(꽉 채움) 또는 영상 + 스탬프 오버레이
struct StampCanvas: View {
    enum Media {
        case photo(UIImage)
        case video(AVPlayer?)
    }

    let media: Media
    let overlay: UIImage?
    let height: CGFloat

    var body: some View {
        let width = height * DCLayout.storyAspect
        RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
            .fill(Color.black)
            .frame(width: width, height: height)
            .overlay {
                switch media {
                case .photo(let image):
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: width, height: height)
                        .clipped()
                case .video(let player):
                    if let player {
                        PlayerLayerView(player: player)
                    } else {
                        ProgressView().tint(DCColor.accent)
                    }
                }
            }
            .overlay {
                if let overlay {
                    Image(uiImage: overlay)
                        .resizable()
                        .frame(width: width, height: height)
                        .allowsHitTesting(false)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("9:16 미리보기")
            .accessibilityIdentifier("stamp.canvas")
    }
}
