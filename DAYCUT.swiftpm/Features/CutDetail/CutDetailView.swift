import SwiftUI

/// 캘린더에서 기록이 있는 날을 누르면 보이는 화면:
/// 그날의 9:16 컷(스탬프 포함), 종목, 한 줄 메모, Apple 건강 운동 데이터, 스탬프 바꾸기, 9:16 저장/공유, 다시 남기기, 삭제
///
/// 1.4: 9:16 미디어가 주인공 — 미리보기를 크게 두고, 메모 · Apple 건강은 한 줄 행으로 줄였다.
/// 아래에는 [스탬프 바꾸기] · [9:16 저장/공유] 두 버튼만, 다시 남기기 · 삭제는 오른쪽 위 `···` 메뉴(`detail.more`)에 있다.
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
    /// 키보드가 떠 있는 동안(한 줄 메모 고치기)은 아래 고정 버튼을 숨긴다 — 안 그러면 버튼 막대가 키보드 위로 올라와
    /// 메모 [저장] · [취소] 를 가린다 (PR #35 CI: 메모 저장을 누르니 9:16 저장/공유가 눌림)
    @State private var isKeyboardVisible = false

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

    /// 키보드가 뜰 때 맞춰 보일 메모 카드 자리
    private static let memoAnchor = "detail.memoCard"

    /// 미리보기 오버레이를 다시 그릴 조건 (스탬프 · 불러온 운동 데이터 · 종목)
    private struct OverlayKey: Equatable {
        let stamps: [StampSelection]
        let context: StampContext
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: DCSpacing.m) {
                    StampCanvas(media: canvasMedia, overlay: overlay, height: DCLayout.detailCanvasHeight)
                        .accessibilityIdentifier("detail.canvas")

                    info
                        .padding(.top, DCSpacing.xs)
                    CutMemoCard(memo: current.memo) { text in
                        try store.updateMemo(text, for: current)
                    }
                    .id(Self.memoAnchor)
                    CutHealthCard(
                        cut: current,
                        onImport: { candidate in
                            try store.updateHealthMetrics(candidate.metrics, category: candidate.category, for: current)
                        },
                        onClear: {
                            try store.updateHealthMetrics(nil, for: current)
                        }
                    )
                }
                .padding(.horizontal, DCSpacing.screen)
                .padding(.top, DCSpacing.s)
                .padding(.bottom, DCSpacing.l)
            }
            .scrollIndicators(.hidden)
            .background(DCColor.background.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) {
                if !isKeyboardVisible { actions }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                isKeyboardVisible = true
                // 메모 입력칸과 그 아래 [취소] · [저장] 이 키보드 위에 다 보이게 메모 카드 아래 끝을 맞춘다
                withAnimation(.easeOut(duration: 0.25)) {
                    proxy.scrollTo(Self.memoAnchor, anchor: .bottom)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                isKeyboardVisible = false
            }
            }
            .navigationTitle(L10n.monthDay(cut.day))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DCColor.background, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.s("닫기")) { dismiss() }
                        .accessibilityIdentifier("detail.close")
                }
                ToolbarItem(placement: .primaryAction) {
                    moreMenu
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

    /// 날짜 한 줄 + 종목 · 이번 달 N번째 · 영상 길이를 작은 글자 한 줄로 (배지 · 칩 없이)
    private var info: some View {
        VStack(alignment: .leading, spacing: DCSpacing.xs) {
            Text(StampFormat.dateLine(current.day))
                .font(DCFont.bodyStrong.monospacedDigit())
                .tracking(0.6)
                .foregroundStyle(DCColor.textPrimary)
                .accessibilityIdentifier("detail.date")
            HStack(spacing: DCSpacing.xs) {
                if let category = current.category {
                    Image(systemName: category.symbolName)
                        .font(DCFont.caption)
                        .foregroundStyle(DCColor.accentInk)
                        .accessibilityHidden(true)
                    Text(category.title)
                        .foregroundStyle(DCColor.textPrimary)
                    separator
                }
                Text(L10n.f("이번 달 %lld번째", store.countInMonth(upTo: current.day)))
                if current.media.kind == .video {
                    separator
                    Text(L10n.f("%.1f초", current.media.duration))
                }
            }
            .font(DCFont.caption.monospacedDigit())
            .foregroundStyle(DCColor.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var separator: some View {
        Text("·")
            .foregroundStyle(DCColor.textTertiary)
            .accessibilityHidden(true)
    }

    /// 아래 고정 버튼 두 개: [스탬프 바꾸기] (보조) · [9:16 저장/공유] (주)
    private var actions: some View {
        HStack(spacing: DCSpacing.s) {
            Button {
                showsStampEditor = true
            } label: {
                Label(L10n.s("스탬프 바꾸기"), systemImage: "seal")
            }
            .buttonStyle(DCSecondaryButtonStyle(height: DCLayout.primaryButtonHeight))
            .disabled(editorSource == nil || !store.canSave)
            .accessibilityIdentifier("detail.editStamp")

            Button {
                Task { await share() }
            } label: {
                Label(L10n.s("9:16 저장/공유"), systemImage: "square.and.arrow.up")
            }
            .buttonStyle(DCPrimaryButtonStyle())
            .disabled(editorSource == nil || busyMessage != nil)
            .accessibilityIdentifier("detail.share")
        }
        .padding(.horizontal, DCSpacing.screen)
        .padding(.top, DCSpacing.s)
        .padding(.bottom, DCSpacing.xs)
        .background(DCColor.background.ignoresSafeArea(edges: .bottom))
    }

    /// 오른쪽 위 `···`: 이 날 다시 남기기 · 삭제 (자주 쓰지 않는 동작)
    private var moreMenu: some View {
        Menu {
            Button {
                onRetake()
            } label: {
                Label(L10n.s("다시 남기기"), systemImage: "arrow.triangle.2.circlepath")
            }
            .disabled(!store.canSave)
            .accessibilityIdentifier("detail.retake")

            Button(role: .destructive) {
                confirmsDelete = true
            } label: {
                Label(L10n.s("삭제"), systemImage: "trash")
            }
            .disabled(!store.canSave)
            .accessibilityIdentifier("detail.delete")
        } label: {
            Image(systemName: "ellipsis")
                .font(DCFont.bodyStrong)
                .frame(width: 36, height: 36)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(L10n.s("더 보기"))
        .accessibilityIdentifier("detail.more")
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
