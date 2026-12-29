import AVFoundation
import SwiftUI
import UIKit

/// 화면 3. DAYCUT 스탬프 편집 (9:16 인증 카드)
///
/// 9:16 캔버스 위에 사진/영상과 스탬프들을 얹어 바로 보여 준다. 스탬프는 여러 개 붙일 수 있고,
/// 캔버스에서 끌어 옮기고 두 손가락으로 크기 · 각도를 바꾼다 (`StampEditCanvas`).
/// 캔버스는 위에 고정하고 아래 고르기 칸만 스크롤한다 (끌기가 스크롤에 뺏기지 않게).
/// [저장] 은 달력에 기록하고, [9:16 바로 저장/공유] 는 스탬프를 얹은 1080×1920 사진/영상을 만들어 공유 시트를 연다
/// (공유 시트에서 사진 앱 저장 · 인스타 스토리 공유).
///
/// 스와이프 뒤로가기는 끄고(`InteractivePopDisabler`, 캔버스 왼쪽 끝 스탬프를 옮기다 화면을 떠나지 않게),
/// 위 [뒤로] 는 바뀐 내용이 있을 때만 "저장하지 않고 나갈까요?" 를 물어본다.
///
/// 1.2: 스탬프 고르기 칸 아래에 한 줄 메모 · Apple 건강에서 운동 불러오기(`StampEditorExtras`)가 있다.
/// 불러온 운동 값은 캔버스의 데이터 프레임에 바로 보이고, [저장] 때 스탬프와 함께 넘긴다 (`onSave(stamps, extras)`).
/// 새 컷은 스탬프 없이(선택 없음) 시작하고, 저장한 컷을 고칠 때는 저장된 값 그대로 시작한다 (`StampEditorSeed`).
struct StampEditorView: View {
    let source: StoryExporter.CardSource
    let context: StampContext
    let saveTitle: String
    let onSave: ([StampSelection], CutExtras) async throws -> Void

    @State private var stamps: [StampSelection]
    /// 편집 중인 한 줄 메모 · 불러온 운동 데이터
    @State private var extras: CutExtras
    /// 편집을 시작할 때의 메모 · 운동 데이터 (이것과 다르면 바뀐 내용이 있다)
    @State private var baselineExtras: CutExtras
    /// 키보드가 올라와 있는지 (메모 · 문구 입력 중). 이때는 미리보기를 줄이고 아래 버튼을 숨겨
    /// 고르기 칸(입력칸)이 키보드 위에 보일 자리를 남긴다.
    @State private var isKeyboardVisible = false
    /// 키보드가 없을 때의 미리보기 높이. 키보드가 올라와 있는 동안은 이 높이로 그린 채 화면에서만 줄인다
    @State private var restingCanvasHeight: CGFloat?
    /// 커서가 있는 입력칸의 스크롤 위치 (문구 칸 · 한 줄 메모). 키보드가 다 올라온 뒤 이 칸을 키보드 위로 올린다
    @State private var focusedAnchor: String?
    @State private var selectedID: UUID?
    @State private var group: StampPreset.Group
    @State private var player: TrimLoopPlayer?
    @State private var busyMessage: String?
    @State private var errorMessage: String?
    @State private var shareOutput: StoryExporter.Output?
    /// 편집을 시작할 때의 스탬프 (이것과 다르면 바뀐 내용이 있다)
    @State private var baseline: [StampSelection]
    @State private var isConfirmingLeave = false
    @Environment(\.dismiss) private var dismiss

    init(
        source: StoryExporter.CardSource,
        context: StampContext,
        initialStamps: [StampSelection],
        initialExtras: CutExtras = .empty,
        saveTitle: String,
        onSave: @escaping ([StampSelection], CutExtras) async throws -> Void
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
        _baseline = State(initialValue: resolved)
        _extras = State(initialValue: initialExtras)
        _baselineExtras = State(initialValue: initialExtras.cleaned)
        _selectedID = State(initialValue: resolved.last?.id)
        _group = State(initialValue: resolved.last.flatMap { StampPreset.preset(id: $0.presetID)?.group } ?? .english)
    }

    var body: some View {
        // 캔버스(고정) → 고르기 칸(스크롤) → 아래 버튼 순서로 쌓는다.
        // 아래 버튼을 safeAreaInset 으로 얹으면 스크롤 칸이 그 밑까지 이어져 색 · 위치 버튼이 버튼 뒤에 가려진다.
        VStack(spacing: 0) {
            GeometryReader { proxy in
                let fitted = canvasHeight(available: proxy.size.height)
                // 스탬프 그림은 캔버스 크기마다 새로 그린다(StampPieceCache) → 키보드가 오르내릴 때 캔버스 크기를 바꾸면
                // 애니메이션 내내 다시 그려 화면 스레드가 멈춘다. 키보드가 있는 동안은 원래 크기로 그린 채 화면에서만 줄인다.
                let drawn = isKeyboardVisible ? (restingCanvasHeight ?? fitted) : fitted
                let shown = isKeyboardVisible ? min(DCLayout.stampEditorTypingCanvasHeight, drawn) : drawn
                VStack(spacing: DCSpacing.m) {
                    StampEditCanvas(
                        media: canvasMedia,
                        stamps: $stamps,
                        selectedID: $selectedID,
                        context: liveContext,
                        height: drawn
                    )
                    .scaleEffect(shown / drawn, anchor: .top)
                    .frame(height: shown, alignment: .top)
                    .padding(.top, DCSpacing.s)
                    .onChange(of: fitted, initial: true) { _, newValue in
                        if !isKeyboardVisible { restingCanvasHeight = newValue }
                    }

                    ScrollViewReader { scroller in
                        ScrollView {
                            VStack(alignment: .leading, spacing: DCSpacing.l) {
                                StampControls(
                                    stamps: $stamps, selectedID: $selectedID, group: $group, context: liveContext,
                                    onCustomTextFocusChange: { focused in setFocus(StampCustomTextField.anchor, focused) }
                                )
                                StampEditorExtras(
                                    extras: $extras,
                                    day: context.day,
                                    referenceTime: context.time,
                                    onMemoFocusChange: { focused in setFocus(StampEditorExtras.memoAnchor, focused) }
                                )
                            }
                            .padding(.horizontal, DCSpacing.screen)
                            .padding(.bottom, DCSpacing.l)
                        }
                        // 키보드가 올라오면 미리보기가 줄고 아래 버튼이 숨으며 고르기 칸이 다시 배치된다. 이때 시스템의
                        // "커서 칸 보이게 하기" 스크롤이 어긋나 입력칸이 고르기 칸 위로 밀려 보이지 않을 수 있다 →
                        // 키보드가 다 올라온 뒤(배치가 정해진 뒤) 커서가 있는 칸의 아래 끝을 고르기 칸 아래 끝(키보드 바로 위)에 맞춘다.
                        .onChange(of: isKeyboardVisible ? focusedAnchor : nil) { _, anchor in
                            guard let anchor else { return }
                            Task { @MainActor in
                                try? await Task.sleep(for: .milliseconds(300))
                                guard isKeyboardVisible, focusedAnchor == anchor else { return }
                                withAnimation(.easeOut(duration: 0.2)) {
                                    scroller.scrollTo(anchor, anchor: .bottom)
                                }
                            }
                        }
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .scrollIndicators(.hidden)
                    .accessibilityIdentifier("stamp.controls")
                }
                .frame(maxWidth: .infinity)
            }
            if !isKeyboardVisible {
                bottomBar
            }
        }
        // 키보드 알림은 프레임이 바뀔 때마다(예측 막대 · 언어 전환) 여러 번 온다 → 값이 바뀔 때만 상태를 바꿔
        // 화면을 한 번만 다시 배치한다 (같은 값을 다시 넣어 애니메이션 · 배치를 되풀이하지 않는다)
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            guard !isKeyboardVisible else { return }
            withAnimation(.easeOut(duration: 0.2)) { isKeyboardVisible = true }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            guard isKeyboardVisible else { return }
            withAnimation(.easeOut(duration: 0.2)) { isKeyboardVisible = false }
        }
        .background(DCColor.background.ignoresSafeArea())
        .navigationTitle(L10n.s("스탬프"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(DCColor.background, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                backButton
            }
        }
        .background(InteractivePopDisabler().frame(width: 0, height: 0))
        // 상세(시트)에서 연 편집기는 아래로 밀어 닫기도 바뀐 내용이 있으면 막는다
        .interactiveDismissDisabled(hasChanges)
        .alert(L10n.s("저장하지 않고 나갈까요?"), isPresented: $isConfirmingLeave) {
            Button(L10n.s("계속 편집"), role: .cancel) {}
            Button(L10n.s("나가기"), role: .destructive) {
                dismiss()
            }
        } message: {
            Text(L10n.s("바꾼 스탬프 · 메모 · 운동 기록은 저장되지 않아요"))
        }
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
        .alert(L10n.s("문제가 생겼어요"), isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button(L10n.s("확인"), role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    /// 입력칸 커서 변화 → 커서가 있는 칸 기억 (빠질 때는 그 칸일 때만 지운다: 다른 칸으로 옮길 때 순서가 섞여도 맞게)
    private func setFocus(_ anchor: String, _ focused: Bool) {
        if focused {
            focusedAnchor = anchor
        } else if focusedAnchor == anchor {
            focusedAnchor = nil
        }
    }

    /// 바뀐 내용이 있는지 (스탬프 추가 · 삭제 · 색 · 자리 · 크기 · 회전 · 순서, 메모 · 운동 데이터)
    private var hasChanges: Bool {
        stamps != baseline || extras.cleaned != baselineExtras
    }

    /// 캔버스 · 고르기 칸 · 9:16 내보내기에 쓰는 값: 불러온 운동 데이터를 데이터 프레임에 바로 넣고,
    /// 종목이 비어 있으면 건강 운동 종류로 채운다 (저장할 때와 같은 규칙)
    private var liveContext: StampContext {
        var live = context
        live.metrics = extras.stampMetrics
        live.category = context.category ?? extras.healthCategory
        return live
    }

    private var backButton: some View {
        Button {
            if hasChanges {
                isConfirmingLeave = true
            } else {
                dismiss()
            }
        } label: {
            HStack(spacing: DCSpacing.xxs) {
                Image(systemName: "chevron.left")
                    .font(DCFont.bodyStrong)
                Text(L10n.s("뒤로"))
                    .font(DCFont.body)
            }
        }
        .disabled(busyMessage != nil)
        .accessibilityLabel(L10n.s("뒤로"))
        .accessibilityIdentifier("stamp.back")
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
                Label(L10n.s("9:16 바로 저장/공유"), systemImage: "square.and.arrow.up")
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
        busyMessage = L10n.s("저장하는 중…")
        player?.player.pause()
        do {
            try await onSave(stamps, extras.cleaned)
        } catch {
            errorMessage = error.localizedDescription
            player?.restart()
        }
        busyMessage = nil
    }

    private func share() async {
        let isVideo: Bool
        if case .video = source { isVideo = true } else { isVideo = false }
        busyMessage = isVideo ? L10n.s("9:16 영상을 만드는 중…") : L10n.s("9:16 카드를 만드는 중…")
        do {
            shareOutput = try await StoryExporter.exportCard(source, stamps: stamps, context: liveContext)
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
            .accessibilityLabel(L10n.s("9:16 미리보기"))
            .accessibilityIdentifier("stamp.canvas")
    }
}
