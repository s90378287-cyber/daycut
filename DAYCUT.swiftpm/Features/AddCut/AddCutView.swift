import AVFoundation
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// 화면 2. 기록 추가 & 1~3초 구간 선택
///
/// 사진첩(PhotosPicker) 또는 카메라에서 사진 1장 / 영상 1개를 고른다.
/// 영상은 1초 · 2초 · 3초 중 길이를 고르고 시작 위치를 옮겨 하이라이트 구간을 자른다.
/// 운동 종목은 골라도 되고 안 골라도 된다.
struct AddCutView: View {
    @Environment(CutStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var day: CutDay
    @State private var pickerItem: PhotosPickerItem?
    @State private var media: PickedMedia?
    @State private var trimStart: Double = 0
    @State private var trimLength: Double = 2
    @State private var trimPlayer: TrimLoopPlayer?
    @State private var category: WorkoutCategory?
    @State private var isLoadingMedia = false
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showsCamera = false
    @State private var confirmsReplace = false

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
                    stampRow
                }
                .padding(.horizontal, DCSpacing.screen)
                .padding(.vertical, DCSpacing.l)
            }
            .scrollIndicators(.hidden)
            .background(DCColor.background.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) { saveBar }
            .navigationTitle(day == CutDay.today() ? "오늘의 컷" : "\(day.month)월 \(day.day)일의 컷")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DCColor.background, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { close() }
                        .accessibilityIdentifier("addCut.close")
                }
            }
            .overlay {
                if isSaving || isLoadingMedia {
                    BusyOverlay(message: isSaving ? "저장하는 중…" : "불러오는 중…")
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
        .confirmationDialog("이 날의 컷을 바꿀까요?", isPresented: $confirmsReplace, titleVisibility: .visible) {
            Button("바꾸기", role: .destructive) {
                Task { await save() }
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("이전에 남긴 사진·영상은 지워져요.")
        }
        .alert("문제가 생겼어요", isPresented: errorBinding) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: - 날짜

    private var dateSection: some View {
        VStack(alignment: .leading, spacing: DCSpacing.s) {
            HStack {
                Text("날짜")
                    .font(DCFont.bodyStrong)
                    .foregroundStyle(DCColor.textPrimary)
                Spacer()
                DatePicker("날짜", selection: dateBinding, in: ...Date(), displayedComponents: .date)
                    .labelsHidden()
                    .environment(\.locale, Locale(identifier: "ko_KR"))
                    .accessibilityIdentifier("addCut.date")
            }
            if store.cut(on: day) != nil {
                Text("이 날에는 이미 컷이 있어요. 저장하면 새 컷으로 바뀌어요.")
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
                Text("사진은 월간 영상에서 약 1.5초 동안 천천히 움직이며 보여요.")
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
                        Text("사진 1장 또는\n짧은 영상 1개")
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
                    Label(media == nil ? "사진첩에서 고르기" : "다시 고르기", systemImage: "photo.on.rectangle")
                }
                .buttonStyle(DCSecondaryButtonStyle())
                .accessibilityIdentifier("addCut.pickFromLibrary")

                Button {
                    showsCamera = true
                } label: {
                    Label("카메라로 찍기", systemImage: "camera")
                }
                .buttonStyle(DCSecondaryButtonStyle())
                .disabled(!CameraPicker.isAvailable)
                .accessibilityIdentifier("addCut.camera")
            }
            if !CameraPicker.isAvailable {
                Text("이 기기에서는 카메라를 쓸 수 없어요. 사진첩에서 골라 주세요.")
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textTertiary)
            }
        }
    }

    // MARK: - 스탬프 (다음 단계)

    private var stampRow: some View {
        HStack(spacing: DCSpacing.m) {
            Image(systemName: "seal")
                .font(DCFont.bodyStrong)
            VStack(alignment: .leading, spacing: DCSpacing.xxs) {
                Text("스탬프 꾸미기")
                    .font(DCFont.bodyStrong)
                Text("한글 · 영어 미니멀 스탬프를 얹는 9:16 카드")
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textTertiary)
            }
            Spacer()
            if !FeatureFlags.stampEditor {
                DCComingSoonBadge()
            }
        }
        .foregroundStyle(DCColor.textSecondary)
        .padding(DCSpacing.m)
        .background(RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous).fill(DCColor.surface))
        .accessibilityIdentifier("addCut.stamp")
    }

    // MARK: - 저장

    private var saveBar: some View {
        Button {
            if store.cut(on: day) != nil {
                confirmsReplace = true
            } else {
                Task { await save() }
            }
        } label: {
            Text("저장")
        }
        .buttonStyle(DCPrimaryButtonStyle())
        .disabled(media == nil || isSaving || isLoadingMedia || !store.canSave)
        .accessibilityIdentifier("addCut.save")
        .padding(.horizontal, DCSpacing.screen)
        .padding(.vertical, DCSpacing.s)
        .background(DCColor.background.opacity(0.94).ignoresSafeArea(edges: .bottom))
    }

    private func save() async {
        guard let media else { return }
        isSaving = true
        trimPlayer?.player.pause()

        let source: CutDraft.Source
        switch media {
        case .photo(let image):
            source = .photo(image)
        case .video(let url, let duration):
            source = .video(
                url: url,
                start: TrimMath.clampedStart(trimStart, length: trimLength, duration: duration),
                length: min(trimLength, duration)
            )
        }

        do {
            try await store.save(CutDraft(day: day, source: source, category: category, stamp: nil))
            isSaving = false
            close()
        } catch {
            isSaving = false
            errorMessage = error.localizedDescription
            trimPlayer?.restart()
        }
    }

    /// 닫거나 저장한 뒤: 재생을 멈추고 임시 원본 영상을 지운다.
    /// (onDisappear 에서 하지 않는다 — 카메라 전체 화면을 띄울 때도 불려 고른 영상이 지워진다)
    private func close() {
        trimPlayer?.stop()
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
            errorMessage = "사진·영상을 불러오지 못했어요. 다른 것을 골라 주세요."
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
            errorMessage = "영상 길이를 읽지 못했어요. 다른 영상을 골라 주세요."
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

/// 저장 · 불러오기 중 화면을 덮는 표시
private struct BusyOverlay: View {
    let message: String

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            VStack(spacing: DCSpacing.m) {
                ProgressView()
                    .tint(DCColor.accent)
                Text(message)
                    .font(DCFont.bodyStrong)
                    .foregroundStyle(DCColor.textPrimary)
            }
            .padding(DCSpacing.xl)
            .background(RoundedRectangle(cornerRadius: DCRadius.card).fill(DCColor.surface))
        }
        .accessibilityIdentifier("addCut.busy")
    }
}
