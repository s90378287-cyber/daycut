import AVFoundation
import SwiftUI

/// 화면 3. DAYCUT 스탬프 편집 (9:16 인증 카드)
///
/// 9:16 캔버스 위에 사진/영상과 스탬프들을 얹어 바로 보여 준다. 스탬프는 여러 개 붙일 수 있고,
/// 캔버스에서 끌어 옮기고 두 손가락으로 크기 · 각도를 바꾼다 (`StampEditCanvas`).
/// 캔버스는 위에 고정하고 아래 고르기 칸만 스크롤한다 (끌기가 스크롤에 뺏기지 않게).
/// [저장] 은 달력에 기록하고, [9:16 바로 저장/공유] 는 스탬프를 얹은 1080×1920 사진/영상을 만들어 공유 시트를 연다
/// (공유 시트에서 사진 앱 저장 · 인스타 스토리 공유).
struct StampEditorView: View {
    let source: StoryExporter.CardSource
    let context: StampContext
    let saveTitle: String
    let onSave: ([StampSelection]) async throws -> Void

    @State private var stamps: [StampSelection]
    @State private var selectedID: UUID?
    @State private var group: StampPreset.Group
    @State private var player: TrimLoopPlayer?
    @State private var busyMessage: String?
    @State private var errorMessage: String?
    @State private var shareOutput: StoryExporter.Output?

    init(
        source: StoryExporter.CardSource,
        context: StampContext,
        initialStamps: [StampSelection],
        saveTitle: String,
        onSave: @escaping ([StampSelection]) async throws -> Void
    ) {
        self.source = source
        self.context = context
        self.saveTitle = saveTitle
        self.onSave = onSave
        // 예전 모서리 위치 스탬프는 지금 보이는 자리 그대로 자유 위치(0~1 비율)로 바꿔 둔다
        let resolved = initialStamps.map { stamp -> StampSelection in
            guard !stamp.hasFreePosition, let center = StampRenderer.normalizedCenter(of: stamp, context: context) else { return stamp }
            var free = stamp
            free.x = Double(center.x)
            free.y = Double(center.y)
            return free
        }
        _stamps = State(initialValue: resolved)
        _selectedID = State(initialValue: resolved.last?.id)
        _group = State(initialValue: resolved.last.flatMap { StampPreset.preset(id: $0.presetID)?.group } ?? .english)
    }

    var body: some View {
        // 캔버스(고정) → 고르기 칸(스크롤) → 아래 버튼 순서로 쌓는다.
        // 아래 버튼을 safeAreaInset 으로 얹으면 스크롤 칸이 그 밑까지 이어져 색 · 위치 버튼이 버튼 뒤에 가려진다.
        VStack(spacing: 0) {
            GeometryReader { proxy in
                VStack(spacing: DCSpacing.m) {
                    StampEditCanvas(
                        media: canvasMedia,
                        stamps: $stamps,
                        selectedID: $selectedID,
                        context: context,
                        height: canvasHeight(available: proxy.size.height)
                    )
                    .padding(.top, DCSpacing.s)

                    ScrollView {
                        StampControls(stamps: $stamps, selectedID: $selectedID, group: $group, context: context)
                            .padding(.horizontal, DCSpacing.screen)
                            .padding(.bottom, DCSpacing.l)
                    }
                    .scrollIndicators(.hidden)
                    .accessibilityIdentifier("stamp.controls")
                }
                .frame(maxWidth: .infinity)
            }
            bottomBar
        }
        .background(DCColor.background.ignoresSafeArea())
        .navigationTitle("스탬프")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(DCColor.background, for: .navigationBar)
        .overlay {
            if let busyMessage {
                DCBusyOverlay(message: busyMessage)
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

    /// 캔버스 높이: 화면이 작으면 아래 고르기 칸이 보이도록 줄인다
    private func canvasHeight(available: CGFloat) -> CGFloat {
        min(DCLayout.stampCanvasHeight, max(DCLayout.stampEditorMinCanvasHeight, available * DCLayout.stampEditorCanvasShare))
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
        .background(DCColor.background.ignoresSafeArea(edges: .bottom))
    }

    private func save() async {
        busyMessage = "저장하는 중…"
        player?.player.pause()
        do {
            try await onSave(stamps)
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
            shareOutput = try await StoryExporter.exportCard(source, stamps: stamps, context: context)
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
                        ProgressView().tint(DCColor.accentInk)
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
