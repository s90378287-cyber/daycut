import SwiftUI

/// 캘린더에서 기록이 있는 날을 누르면 보이는 화면:
/// 그날의 9:16 컷(스탬프 포함), 종목, 한 줄 메모, Apple 건강 운동 데이터, 스탬프 바꾸기, 9:16 저장/공유, 다시 남기기, 삭제
struct CutDetailView: View {
    @Environment(CutStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let cut: WorkoutCut
    /// "이 날 다시 남기기"
    let onRetake: () -> Void

    @State private var loopingPlayer: LoopingPlayer?
    @State private var photo: UIImage?
    @State private var overlay: UIImage?
    @State private var showsStampEditor = false
    @State private var confirmsDelete = false
    @State private var busyMessage: String?
    @State private var errorMessage: String?
    @State private var shareOutput: StoryExporter.Output?

    /// 스탬프를 바꾸면 저장소의 최신 값을 보여 준다
    private var current: WorkoutCut {
        store.cuts.first { $0.id == cut.id } ?? cut
    }

    private var stampContext: StampContext {
        StampContext(
            day: current.day, countInMonth: store.countInMonth(upTo: current.day), category: current.category,
            time: current.recordedTime, metrics: current.stampMetrics, memo: current.stampMemo
        )
    }

    /// 미리보기 오버레이를 다시 그릴 조건 (스탬프 · 불러온 운동 데이터 · 종목)
    private struct OverlayKey: Equatable {
        let stamps: [StampSelection]
        let context: StampContext
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DCSpacing.l) {
                    StampCanvas(media: canvasMedia, overlay: overlay, height: DCLayout.detailCanvasHeight)
                        .accessibilityIdentifier("detail.canvas")

                    info
                    CutMemoCard(memo: current.memo) { text in
                        try store.updateMemo(text, for: current)
                    }
                    CutHealthCard(
                        cut: current,
                        onImport: { candidate in
                            try store.updateHealthMetrics(candidate.metrics, category: candidate.category, for: current)
                        },
                        onClear: {
                            try store.updateHealthMetrics(nil, for: current)
                        }
                    )
                    actions
                }
                .padding(.horizontal, DCSpacing.screen)
                .padding(.vertical, DCSpacing.l)
            }
            .background(DCColor.background.ignoresSafeArea())
            .navigationTitle(L10n.monthDay(cut.day))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DCColor.background, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.s("닫기")) { dismiss() }
                        .accessibilityIdentifier("detail.close")
                }
            }
            .navigationDestination(isPresented: $showsStampEditor) {
                if let editorSource {
                    // 저장된 스탬프 · 프레임 · 메모 · 운동 데이터 그대로 시작해서, [스탬프 저장] 때 함께 저장한다
                    let seed = StampEditorSeed.editing(current)
                    StampEditorView(
                        source: editorSource,
                        context: stampContext,
                        initialStamps: seed.stamps,
                        initialExtras: seed.extras,
                        saveTitle: L10n.s("스탬프 저장"),
                        onSave: { stamps, extras in
                            try store.updateDetails(of: current, stamps: stamps, extras: extras)
                            showsStampEditor = false
                        }
                    )
                }
            }
            .overlay {
                if let busyMessage {
                    DCBusyOverlay(message: busyMessage)
                }
            }
        }
        .preferredColorScheme(.dark)
        .confirmationDialog(L10n.s("이 날의 컷을 삭제할까요?"), isPresented: $confirmsDelete, titleVisibility: .visible) {
            Button(L10n.s("삭제"), role: .destructive) { delete() }
            Button(L10n.s("취소"), role: .cancel) {}
        } message: {
            Text(L10n.s("앱에 복사해 둔 사진·영상도 함께 지워져요. 사진첩 원본은 그대로예요."))
        }
        .alert(L10n.s("문제가 생겼어요"), isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button(L10n.s("확인"), role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
        .sheet(item: $shareOutput) { output in
            DCShareSheet(items: [output.url])
                .ignoresSafeArea()
        }
        .task(id: cut.id) { await loadMedia() }
        .task(id: OverlayKey(stamps: current.stamps, context: stampContext)) {
            // 내보내기와 같은 그림: 스탬프들 + (무료 버전) 오른쪽 아래 워터마크
            overlay = StampRenderer.exportOverlayImage(
                current.stamps, context: stampContext,
                watermark: FeatureFlags.exportWatermark, canvasSize: DCLayout.stampPreviewRenderSize
            )
        }
        .onChange(of: showsStampEditor) { _, isShown in
            if isShown { loopingPlayer?.stop() } else { loopingPlayer?.play() }
        }
        .onDisappear { loopingPlayer?.stop() }
    }

    // MARK: - 정보 · 버튼

    private var info: some View {
        VStack(alignment: .leading, spacing: DCSpacing.s) {
            Text(StampFormat.dateLine(current.day))
                .font(DCFont.bodyStrong.monospacedDigit())
                .foregroundStyle(DCColor.textPrimary)
                .accessibilityIdentifier("detail.date")
            HStack(spacing: DCSpacing.s) {
                DCBadge(text: L10n.f("이번 달 %lld번째", store.countInMonth(upTo: current.day)), filled: false)
                if let category = current.category {
                    DCChip(title: category.title, symbolName: category.symbolName, isSelected: false)
                }
                if current.media.kind == .video {
                    DCBadge(text: L10n.f("%.1f초", current.media.duration), filled: false)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var actions: some View {
        VStack(spacing: DCSpacing.s) {
            Button {
                Task { await share() }
            } label: {
                Label(L10n.s("9:16 저장/공유"), systemImage: "square.and.arrow.up")
            }
            .buttonStyle(DCPrimaryButtonStyle())
            .disabled(editorSource == nil || busyMessage != nil)
            .accessibilityIdentifier("detail.share")

            HStack(spacing: DCSpacing.s) {
                Button {
                    showsStampEditor = true
                } label: {
                    Label(L10n.s("스탬프 바꾸기"), systemImage: "seal")
                }
                .buttonStyle(DCSecondaryButtonStyle())
                .disabled(editorSource == nil || !store.canSave)
                .accessibilityIdentifier("detail.editStamp")

                Button {
                    onRetake()
                } label: {
                    Label(L10n.s("다시 남기기"), systemImage: "arrow.triangle.2.circlepath")
                }
                .buttonStyle(DCSecondaryButtonStyle())
                .disabled(!store.canSave)
                .accessibilityIdentifier("detail.retake")
            }

            Button(role: .destructive) {
                confirmsDelete = true
            } label: {
                Text(L10n.s("삭제"))
                    .font(DCFont.bodyStrong)
                    .foregroundStyle(DCColor.warning)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
            }
            .disabled(!store.canSave)
            .accessibilityIdentifier("detail.delete")
        }
    }

    // MARK: - 미디어

    private var canvasMedia: StampCanvas.Media {
        switch cut.media.kind {
        case .video:
            return .video(loopingPlayer?.player)
        case .photo:
            if let photo { return .photo(photo) }
            return .video(nil)
        }
    }

    /// 스탬프 편집 · 9:16 카드의 원본: 저장된 사진 전체 또는 저장된 영상 전체
    private var editorSource: StoryExporter.CardSource? {
        guard let url = store.fileURL(cut.media.filePath) else { return nil }
        switch cut.media.kind {
        case .photo:
            return photo.map { .photo($0) }
        case .video:
            return .video(url: url, start: 0, length: max(cut.media.duration, 0.1))
        }
    }

    private func loadMedia() async {
        guard let url = store.fileURL(cut.media.filePath) else { return }
        switch cut.media.kind {
        case .video:
            let player = LoopingPlayer(url: url)
            loopingPlayer = player
            player.play()
        case .photo:
            photo = await ThumbnailLoader.shared.load(url)
        }
    }

    private func share() async {
        guard let editorSource else { return }
        busyMessage = cut.media.kind == .video ? L10n.s("9:16 영상을 만드는 중…") : L10n.s("9:16 카드를 만드는 중…")
        do {
            shareOutput = try await StoryExporter.exportCard(editorSource, stamps: current.stamps, context: stampContext)
        } catch {
            errorMessage = error.localizedDescription
        }
        busyMessage = nil
    }

    private func delete() {
        do {
            loopingPlayer?.stop()
            try store.delete(cut)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
