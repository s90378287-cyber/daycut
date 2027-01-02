import AVFoundation
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// 화면 2. 기록 추가 & 1~3초 구간 선택
///
/// 사진첩(PhotosPicker) 또는 카메라에서 사진 1장 / 영상 1개를 고른다.
/// 영상은 1초 · 2초 · 3초 중 길이를 고르고 시작 위치를 옮겨 하이라이트 구간을 자른다.
/// 운동 종목은 골라도 되고 안 골라도 된다. [다음] 을 누르면 스탬프 편집(화면 3)으로 넘어가 거기서 저장한다.
/// 스탬프 편집은 스탬프 없이 시작하고, 한 줄 메모 · Apple 건강 운동 데이터도 거기서 함께 쓴다 (1.2).
///
/// 1.5 구도 맞추기: 9:16 미리보기에서 두 손가락으로 확대하고 끌어서 위치를 맞춘다 (회전 없음, `CutFraming`).
/// [다음] 을 누를 때 맞춘 구도대로 9:16 으로 굽는다 — 사진은 바로 잘라 두고, 영상은 고른 구간만 잘라 임시 파일로 내보낸다
/// (`MediaFraming`). 스탬프 편집 · 저장은 구운 사진 · 영상을 원본처럼 쓴다. 기본 구도면 예전처럼 원본 그대로.
/// [초기화] (확대 · 이동했을 때만 보임) 로 원래 구도로 돌아간다.
struct AddCutView: View {
    @Environment(CutStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var day: CutDay
    /// 이 화면을 연 시각 (오늘 컷이면 프레임 스탬프의 기록 시각으로 쓴다 — 저장 시각과 거의 같다)
    @State private var openedAt = Date()
    @State private var pickerItem: PhotosPickerItem?
    @State private var media: PickedMedia?
    @State private var trimStart: Double = 0
    @State private var trimLength: Double = 2
    @State private var trimPlayer: TrimLoopPlayer?
    @State private var category: WorkoutCategory?
    @State private var isLoadingMedia = false
    @State private var errorMessage: String?
    @State private var showsCamera = false
    @State private var confirmsReplace = false
    @State private var showsStampEditor = false
    /// 1.5 구도 (저장 전 한 번). 고른 사진 · 영상이 바뀌면 기본 구도로 돌아간다
    @State private var framing = CutFraming.identity
    /// 핀치 · 끌기를 시작할 때의 구도
    @State private var gestureBase: CutFraming?
    /// 고른 사진 · 영상의 화면 크기 (회전 반영). 모르면 구도를 맞출 수 없다
    @State private var mediaSize: CGSize?
    /// [다음] 때 구운 사진 (구도를 맞췄을 때만)
    @State private var framedPhoto: UIImage?
    /// [다음] 때 구운 영상 — 어떤 구도 · 구간으로 구웠는지 함께 둬서 그대로면 다시 굽지 않는다
    @State private var framedVideo: FramedVideo?
    @State private var isFramingMedia = false

    private struct FramedVideo {
        struct Key: Equatable {
            let framing: CutFraming
            let start: Double
            let length: Double
        }
        let key: Key
        let url: URL
    }

    init(initialDay: CutDay) {
        _day = State(initialValue: initialDay)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DCSpacing.xl) {
                    dateSection
                    mediaSection
                    CategoryPicker(selection: $category)
                }
                .padding(.horizontal, DCSpacing.screen)
                .padding(.vertical, DCSpacing.l)
            }
            .scrollIndicators(.hidden)
            .background(DCColor.background.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) { nextBar }
            .navigationTitle(day == CutDay.today() ? L10n.s("오늘의 컷") : L10n.f("%@의 컷", L10n.monthDay(day)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DCColor.background, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.s("닫기")) { close() }
                        .accessibilityIdentifier("addCut.close")
                }
            }
            .overlay {
                if isLoadingMedia {
                    DCBusyOverlay(message: L10n.s("불러오는 중…"))
                } else if isFramingMedia {
                    DCBusyOverlay(message: L10n.s("맞춘 구도로 자르는 중…"))
                }
            }
            .navigationDestination(isPresented: $showsStampEditor) {
                if let editorSource {
                    // 새 컷은 스탬프 없이(선택 없음) 시작한다. 같은 날 컷을 바꾸는 중이면 그날 메모 · 운동 데이터는 이어서 보인다
                    let seed = StampEditorSeed.newCut(replacing: store.cut(on: day))
                    StampEditorView(
                        source: editorSource,
                        context: StampContext(
                            day: day, countInMonth: store.countInMonth(upTo: day), category: category,
                            // 같은 날 컷을 바꾸면 처음 기록한 시각이 남는다 (CutStore 가 createdAt 을 지킨다)
                            time: store.cut(on: day)?.recordedTime ?? (day == CutDay.today() ? openedAt : nil)
                        ),
                        initialStamps: seed.stamps,
                        initialExtras: seed.extras,
                        saveTitle: L10n.s("저장"),
                        onSave: { stamps, extras in try await save(stamps: stamps, extras: extras) }
                    )
                }
            }
        }
        .preferredColorScheme(.dark)
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task { await loadPicked(item) }
        }
        .onChange(of: trimStart) { _, _ in
            trimPlayer?.update(start: trimStart, length: trimLength)
        }
        .onChange(of: framing) { _, _ in
            // 구도를 바꾸면 구워 둔 사진은 버린다 (영상은 키가 달라져 [다음] 때 다시 굽는다)
            framedPhoto = nil
        }
        .onChange(of: trimLength) { _, newLength in
            if case .video(_, let duration) = media {
                trimStart = TrimMath.clampedStart(trimStart, length: newLength, duration: duration)
            }
            trimPlayer?.update(start: trimStart, length: newLength)
        }
        .fullScreenCover(isPresented: $showsCamera) {
            CameraPicker { capture in
                showsCamera = false
                handle(capture)
            }
            .ignoresSafeArea()
        }
        .onChange(of: showsStampEditor) { _, isShown in
            // 스탬프 편집 화면이 자기 미리보기를 재생하는 동안 여기 영상은 멈춘다
            if isShown {
                trimPlayer?.player.pause()
            } else {
                trimPlayer?.restart()
            }
        }
        .confirmationDialog(L10n.s("이 날의 컷을 바꿀까요?"), isPresented: $confirmsReplace, titleVisibility: .visible) {
            Button(L10n.s("바꾸기"), role: .destructive) {
                Task { await openStampEditor() }
            }
            Button(L10n.s("취소"), role: .cancel) {}
        } message: {
            Text(L10n.s("이전에 남긴 사진·영상은 지워져요."))
        }
        .alert(L10n.s("문제가 생겼어요"), isPresented: errorBinding) {
            Button(L10n.s("확인"), role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: - 날짜

    private var dateSection: some View {
        VStack(alignment: .leading, spacing: DCSpacing.s) {
            HStack {
                Text(L10n.s("날짜"))
                    .font(DCFont.bodyStrong)
                    .foregroundStyle(DCColor.textPrimary)
                Spacer()
                DatePicker(L10n.s("날짜"), selection: dateBinding, in: ...Date(), displayedComponents: .date)
                    .labelsHidden()
                    .environment(\.locale, L10n.locale)
                    .accessibilityIdentifier("addCut.date")
            }
            if store.cut(on: day) != nil {
                Text(L10n.s("이 날에는 이미 컷이 있어요. 저장하면 새 컷으로 바뀌어요."))
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.warning)
                    .accessibilityIdentifier("addCut.replaceNotice")
            }
        }
    }

    private var dateBinding: Binding<Date> {
        Binding(
            get: { day.date() },
            set: { day = CutDay(date: $0) }
        )
    }

    // MARK: - 사진 · 영상

    private var mediaSection: some View {
        VStack(spacing: DCSpacing.m) {
            mediaCanvas
                .frame(maxWidth: .infinity)

            if canFrame {
                Label(L10n.s("두 손가락으로 벌려 확대하고, 끌어서 위치를 맞춰요"), systemImage: "arrow.up.left.and.arrow.down.right")
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("addCut.framingHint")
            }

            switch media {
            case .video(_, let duration):
                VideoTrimControls(duration: duration, start: $trimStart, length: $trimLength)
            case .photo:
                Text(L10n.s("사진은 월간 영상에서 약 1.5초 동안 천천히 움직이며 보여요."))
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            case nil:
                EmptyView()
            }

            sourceButtons
        }
    }

    /// 9:16 미리보기 칸 크기
    private var canvasSize: CGSize {
        CGSize(width: DCLayout.addCanvasHeight * DCLayout.storyAspect, height: DCLayout.addCanvasHeight)
    }

    /// 고른 사진 · 영상이 있고 크기를 알 때만 구도를 맞출 수 있다
    private var canFrame: Bool { media != nil && mediaSize != nil }

    private var mediaCanvas: some View {
        RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
            .fill(DCColor.surface)
            .frame(width: canvasSize.width, height: canvasSize.height)
            .overlay {
                switch media {
                case .photo(let image):
                    framed(Image(uiImage: image).resizable().scaledToFill())
                case .video:
                    if let trimPlayer {
                        framed(PlayerLayerView(player: trimPlayer.player))
                    }
                case nil:
                    VStack(spacing: DCSpacing.s) {
                        Image(systemName: "camera.viewfinder")
                            .font(.system(size: 34, weight: .light))
                        Text(L10n.s("사진 1장 또는\n짧은 영상 1개"))
                            .font(DCFont.caption)
                            .multilineTextAlignment(.center)
                    }
                    .foregroundStyle(DCColor.textTertiary)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous))
            .overlay(alignment: .topTrailing) {
                Text("9:16")
                    .font(DCFont.badge)
                    .foregroundStyle(DCColor.textSecondary)
                    .padding(DCSpacing.s)
            }
            .contentShape(Rectangle())
            .gesture(framingGesture, including: canFrame ? .all : .subviews)
            // 칸 하나를 한 요소로 (UI 테스트가 칸 전체를 핀치 · 끈다). 값 = 지금 구도
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(L10n.s("9:16 미리보기"))
            .accessibilityValue(framingDescription)
            .accessibilityAdjustableAction { direction in
                guard canFrame, let mediaSize else { return }
                let step: CGFloat = direction == .increment ? 1.25 : 0.8
                framing = CutFraming(scale: framing.scale * step, offset: framing.offset).clamped(media: mediaSize)
            }
            .accessibilityIdentifier("addCut.canvas")
            .overlay(alignment: .topLeading) {
                if canFrame && !framing.isIdentity {
                    framingResetButton
                }
            }
    }

    /// 맞춘 구도대로 사진 · 영상을 놓는다 (기본 구도 = 예전과 같은 꽉 채우기 가운데)
    private func framed<Content: View>(_ content: Content) -> some View {
        let rect = framing.displayRect(media: mediaSize ?? canvasSize, frame: canvasSize)
        return content
            .frame(width: rect.width, height: rect.height)
            .position(x: rect.midX, y: rect.midY)
            .frame(width: canvasSize.width, height: canvasSize.height)
            .clipped()
            .allowsHitTesting(false)
    }

    /// 두 손가락 확대 + 끌어 옮기기 (동시에). 빈 곳이 생기지 않는 만큼만 움직인다
    private var framingGesture: some Gesture {
        MagnifyGesture()
            .simultaneously(with: DragGesture(minimumDistance: 4))
            .onChanged { value in
                guard let mediaSize else { return }
                let base = gestureBase ?? framing
                if gestureBase == nil { gestureBase = framing }
                framing = base.adjusted(
                    magnification: value.first?.magnification ?? 1,
                    translation: value.second?.translation ?? .zero,
                    frame: canvasSize,
                    media: mediaSize
                )
            }
            .onEnded { _ in
                gestureBase = nil
            }
    }

    private var framingDescription: String {
        guard canFrame else { return media == nil ? L10n.s("사진·영상 없음") : "" }
        if framing.isIdentity { return L10n.s("기본 구도") }
        return L10n.f("확대 %lld%%, 위치 옮김", Int((framing.scale * 100).rounded()))
    }

    private var framingResetButton: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                framing = .identity
            }
        } label: {
            Label(L10n.s("초기화"), systemImage: "arrow.counterclockwise")
                .font(DCFont.badge)
                .foregroundStyle(Color.white)
                .padding(.horizontal, DCSpacing.s)
                .padding(.vertical, DCSpacing.xs)
                .background(Capsule().fill(DCColor.scrim))
        }
        .buttonStyle(.plain)
        .padding(DCSpacing.s)
        .accessibilityLabel(L10n.s("구도 초기화"))
        .accessibilityIdentifier("addCut.framingReset")
    }

    private var sourceButtons: some View {
        VStack(alignment: .leading, spacing: DCSpacing.s) {
            HStack(spacing: DCSpacing.s) {
                PhotosPicker(
                    selection: $pickerItem,
                    matching: .any(of: [.images, .videos]),
                    preferredItemEncoding: .current
                ) {
                    Label(media == nil ? L10n.s("사진첩에서 고르기") : L10n.s("다시 고르기"), systemImage: "photo.on.rectangle")
                }
                .buttonStyle(DCSecondaryButtonStyle())
                .accessibilityIdentifier("addCut.pickFromLibrary")

                Button {
                    showsCamera = true
                } label: {
                    Label(L10n.s("카메라로 찍기"), systemImage: "camera")
                }
                .buttonStyle(DCSecondaryButtonStyle())
                .disabled(!CameraPicker.isAvailable)
                .accessibilityIdentifier("addCut.camera")
            }
            if !CameraPicker.isAvailable {
                Text(L10n.s("이 기기에서는 카메라를 쓸 수 없어요. 사진첩에서 골라 주세요."))
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textTertiary)
            }
        }
    }

    // MARK: - 저장

    private var nextBar: some View {
        Button {
            if store.cut(on: day) != nil {
                confirmsReplace = true
            } else {
                Task { await openStampEditor() }
            }
        } label: {
            Label(L10n.s("다음: 스탬프"), systemImage: "arrow.right")
        }
        .buttonStyle(DCPrimaryButtonStyle())
        .disabled(media == nil || isLoadingMedia || isFramingMedia || !store.canSave)
        .accessibilityIdentifier("addCut.next")
        .padding(.horizontal, DCSpacing.screen)
        .padding(.vertical, DCSpacing.s)
        .background(DCColor.background.ignoresSafeArea(edges: .bottom))
    }

    /// [다음]: 구도를 맞췄으면 9:16 으로 구운 뒤 스탬프 편집으로 (기본 구도면 바로)
    private func openStampEditor() async {
        guard !isFramingMedia else { return }
        do {
            try await prepareFramedMedia()
            showsStampEditor = true
        } catch {
            print("[addCut] framing failed: \(error)")
            trimPlayer?.restart()
            errorMessage = L10n.s("맞춘 구도로 자르지 못했어요. [초기화] 후 다시 해 주세요.")
        }
    }

    /// 맞춘 구도대로 굽는다. 사진은 바로 잘라 두고, 영상은 고른 구간만 잘라 임시 파일로 (같은 구도 · 구간이면 다시 굽지 않는다)
    private func prepareFramedMedia() async throws {
        guard !framing.isIdentity, let mediaSize else {
            framedPhoto = nil
            discardFramedVideo()
            return
        }
        let target = self.framing.clamped(media: mediaSize)
        switch media {
        case .photo(let image):
            if framedPhoto == nil {
                framedPhoto = MediaFraming.croppedPhoto(image, framing: target)
            }
        case .video(let url, let duration):
            let length = min(trimLength, duration)
            let key = FramedVideo.Key(
                framing: target,
                start: TrimMath.clampedStart(trimStart, length: trimLength, duration: duration),
                length: length
            )
            guard framedVideo?.key != key else { return }
            isFramingMedia = true
            defer { isFramingMedia = false }
            trimPlayer?.player.pause()
            let output = try await MediaFraming.exportFramedVideo(
                from: url, start: key.start, length: key.length, framing: target
            )
            discardFramedVideo()
            framedVideo = FramedVideo(key: key, url: output)
        case nil:
            break
        }
    }

    private func discardFramedVideo() {
        MediaTempFiles.remove(framedVideo?.url)
        framedVideo = nil
    }

    /// 스탬프 편집 화면에 넘길 원본 (영상은 고른 구간). 구도를 맞췄으면 [다음] 때 구운 9:16 사진 · 영상
    private var editorSource: StoryExporter.CardSource? {
        switch media {
        case .photo(let image):
            return .photo(framing.isIdentity ? image : (framedPhoto ?? image))
        case .video(let url, let duration):
            if !framing.isIdentity, let framedVideo {
                // 구운 영상은 고른 구간만 담고 있다 → 처음부터 그 길이만큼
                return .video(url: framedVideo.url, start: 0, length: framedVideo.key.length)
            }
            return .video(
                url: url,
                start: TrimMath.clampedStart(trimStart, length: trimLength, duration: duration),
                length: min(trimLength, duration)
            )
        case nil:
            return nil
        }
    }

    /// 스탬프 편집 화면의 [저장]: 달력에 기록하고 기록 추가 화면을 닫는다 (실패하면 편집 화면이 알린다)
    private func save(stamps: [StampSelection], extras: CutExtras) async throws {
        guard let editorSource else { return }
        let source: CutDraft.Source
        switch editorSource {
        case .photo(let image):
            source = .photo(image)
        case .video(let url, let start, let length):
            source = .video(url: url, start: start, length: length)
        }
        try await store.save(CutDraft(day: day, source: source, category: category, stamps: stamps, extras: extras))
        close()
    }

    /// 닫거나 저장한 뒤: 재생을 멈추고 임시 원본 영상을 지운다.
    /// (onDisappear 에서 하지 않는다 — 카메라 전체 화면을 띄울 때도 불려 고른 영상이 지워진다)
    private func close() {
        trimPlayer?.stop()
        trimPlayer = nil
        MediaTempFiles.remove(media?.temporaryVideoURL)
        discardFramedVideo()
        dismiss()
    }

    // MARK: - 불러오기

    private enum LoadError: Error {
        case unreadable
    }

    private func loadPicked(_ item: PhotosPickerItem) async {
        isLoadingMedia = true
        defer {
            isLoadingMedia = false
            pickerItem = nil
        }
        do {
            if item.supportedContentTypes.contains(where: { $0.conforms(to: .movie) }) {
                guard let movie = try await item.loadTransferable(type: PickedMovie.self) else {
                    throw LoadError.unreadable
                }
                await setVideo(movie.url)
            } else {
                guard let data = try await item.loadTransferable(type: Data.self),
                      let image = ImageDownsampler.downsample(data, maxPixel: MediaImporter.photoMaxLongSide)
                else { throw LoadError.unreadable }
                setPhoto(image)
            }
        } catch {
            print("[addCut] load failed: \(error)")
            errorMessage = L10n.s("사진·영상을 불러오지 못했어요. 다른 것을 골라 주세요.")
        }
    }

    private func handle(_ capture: CameraPicker.PickedCapture?) {
        switch capture {
        case .photo(let image):
            setPhoto(MediaImporter.resized(image, maxLongSide: MediaImporter.photoMaxLongSide))
        case .video(let url):
            Task { await setVideo(url) }
        case nil:
            break
        }
    }

    private func clearMedia() {
        trimPlayer?.stop()
        trimPlayer = nil
        MediaTempFiles.remove(media?.temporaryVideoURL)
        media = nil
        mediaSize = nil
        framing = .identity
        gestureBase = nil
        framedPhoto = nil
        discardFramedVideo()
    }

    private func setPhoto(_ image: UIImage) {
        clearMedia()
        media = .photo(image)
        mediaSize = MediaFraming.pixelSize(of: image)
    }

    private func setVideo(_ url: URL) async {
        let duration = await AVURLAsset(url: url).durationSeconds()
        guard duration > 0.05 else {
            MediaTempFiles.remove(url)
            errorMessage = L10n.s("영상 길이를 읽지 못했어요. 다른 영상을 골라 주세요.")
            return
        }
        // 회전을 반영한 화면 크기 (구도 맞추기). 읽지 못하면 구도 없이 예전처럼 꽉 채우기만
        let displaySize = try? await MediaFraming.displaySize(of: url)
        clearMedia()
        mediaSize = displaySize.flatMap { $0.width > 0 && $0.height > 0 ? $0 : nil }
        let length = TrimMath.defaultLength(forDuration: duration)
        trimLength = length
        trimStart = 0
        let player = TrimLoopPlayer(url: url)
        trimPlayer = player
        media = .video(url: url, duration: duration)
        player.update(start: 0, length: length)
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )
    }
}
