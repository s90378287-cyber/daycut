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
                showsStampEditor = true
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

    private var mediaCanvas: some View {
        RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
            .fill(DCColor.surface)
            .frame(width: DCLayout.addCanvasHeight * DCLayout.storyAspect, height: DCLayout.addCanvasHeight)
            .overlay {
                switch media {
                case .photo(let image):
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: DCLayout.addCanvasHeight * DCLayout.storyAspect, height: DCLayout.addCanvasHeight)
                        .clipped()
                case .video:
                    if let trimPlayer {
                        PlayerLayerView(player: trimPlayer.player)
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
            .accessibilityIdentifier("addCut.canvas")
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
                showsStampEditor = true
            }
        } label: {
            Label(L10n.s("다음: 스탬프"), systemImage: "arrow.right")
        }
        .buttonStyle(DCPrimaryButtonStyle())
        .disabled(media == nil || isLoadingMedia || !store.canSave)
        .accessibilityIdentifier("addCut.next")
        .padding(.horizontal, DCSpacing.screen)
        .padding(.vertical, DCSpacing.s)
        .background(DCColor.background.ignoresSafeArea(edges: .bottom))
    }

    /// 스탬프 편집 화면에 넘길 원본 (영상은 고른 구간)
    private var editorSource: StoryExporter.CardSource? {
        switch media {
        case .photo(let image):
            return .photo(image)
        case .video(let url, let duration):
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
    }

    private func setPhoto(_ image: UIImage) {
        clearMedia()
        media = .photo(image)
    }

    private func setVideo(_ url: URL) async {
        let duration = await AVURLAsset(url: url).durationSeconds()
        guard duration > 0.05 else {
            MediaTempFiles.remove(url)
            errorMessage = L10n.s("영상 길이를 읽지 못했어요. 다른 영상을 골라 주세요.")
            return
        }
        clearMedia()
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
