import AVKit
import SwiftUI

/// 화면 4. 월간 결산 (MONTHLY RECAP) · 자동 리캡 (WEEKLY / 2-WEEK RECAP, 1.3)
///
/// 기간(`RecapPeriod`: 그달 · 지난주 · 지난 2주)의 컷을 날짜순으로 이어 1080×1920 MP4 를 만들고 바로 재생해 본다.
/// 월간은 홈 배너에서 `init(month:)` 로 열고(화면 · 접근성 ID 그대로), 자동 리캡은 알림 · 설정에서 `init(period:autoMake: true)` 로 연다
/// — 열자마자 영상을 만들고, 그 기간을 "마지막으로 본 기간"으로 남긴다(같은 기간을 다시 알리지 않게).
/// 옵션(`recap.*` 저장 값)은 월간 · 자동 리캡이 같이 쓴다.
/// 옵션: 인트로 타이틀 카드 · 붙였던 스티커 그대로 표시(기본 켬, 각 컷의 스탬프 배열 · 위치 · 크기 · 회전 · 색) · 컷마다 날짜 스탬프 · 전환(컷/크로스디졸브) · 오디오(원본 현장 소리/무음).
/// 월말을 기다리지 않고 지금까지 모인 컷으로 언제든 만들 수 있다.
/// 만들기 · 사진첩 저장은 `RecapExportJob` 이 화면 스레드 밖에서 하고, 그동안 진행률 · 취소 버튼을 보여 준다.
struct RecapView: View {
    @Environment(CutStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let period: RecapPeriod
    /// 열자마자 영상을 만든다 (자동 리캡 알림 · 설정에서 연 경우). 이때 그 기간을 "본 기간"으로 남긴다.
    let autoMake: Bool

    init(month: CutMonth) {
        self.period = RecapPeriod(month: month)
        self.autoMake = false
    }

    init(period: RecapPeriod, autoMake: Bool = false) {
        self.period = period
        self.autoMake = autoMake
    }

    @AppStorage("recap.includeIntro") private var includeIntro = true
    @AppStorage("recap.showStamps") private var showStamps = true
    @AppStorage("recap.transition") private var transitionRaw = StoryComposer.Transition.crossfade.rawValue
    @AppStorage("recap.audio") private var audioRaw = RecapAudioMode.original.rawValue

    @State private var result: StoryExporter.Output?
    @State private var player: LoopingPlayer?
    @State private var job = RecapExportJob()
    @State private var errorMessage: String?
    @State private var noticeMessage: String?
    @State private var shareOutput: StoryExporter.Output?
    /// 자동으로 한 번만 만든다
    @State private var didAutoMake = false

    private var settings: StoryExporter.RecapSettings {
        StoryExporter.RecapSettings(
            includeIntro: includeIntro,
            showStamps: showStamps,
            transition: StoryComposer.Transition(rawValue: transitionRaw) ?? .crossfade,
            audio: RecapAudioMode(rawValue: audioRaw) ?? .original
        )
    }

    /// 이 기간의 컷 (날짜순)
    private var periodCuts: [WorkoutCut] {
        let cuts = period.month.map { store.cuts(in: $0) } ?? store.cuts.filter { period.contains($0.day) }
        return cuts.sorted { $0.day < $1.day }
    }

    private var items: [StoryExporter.RecapItem] {
        StoryExporter.recapItems(for: periodCuts) { store.fileURL($0) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DCSpacing.xl) {
                    header
                    preview
                        .frame(maxWidth: .infinity)
                    RecapOptionsCard(
                        introDetail: period.month == nil ? L10n.s("기간 · 컷 수 · DAYCUT.") : L10n.s("월 · 컷 수 · DAYCUT."),
                        includeIntro: $includeIntro,
                        showStamps: $showStamps,
                        transitionRaw: $transitionRaw,
                        audioRaw: $audioRaw
                    )
                }
                .padding(.horizontal, DCSpacing.screen)
                .padding(.vertical, DCSpacing.l)
            }
            .scrollIndicators(.hidden)
            .background(DCColor.background.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) { bottomBar }
            .navigationTitle(period.navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DCColor.background, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.s("닫기")) { close() }
                        .accessibilityIdentifier("recap.close")
                }
            }
            .overlay {
                switch job.phase {
                case .idle:
                    EmptyView()
                case .making(let cutCount):
                    RecapProgressOverlay(
                        message: L10n.f("%lld컷을 9:16 영상으로 잇는 중…", cutCount),
                        fraction: job.fraction,
                        onCancel: { job.cancel() }
                    )
                case .saving:
                    RecapProgressOverlay(message: L10n.s("사진첩에 저장하는 중…"), fraction: nil)
                }
            }
        }
        .preferredColorScheme(.dark)
        // 시트를 쓸어 내려 닫아도 만들던 영상은 멈춘다
        .onDisappear { job.cancel() }
        // 옵션을 바꾸면 만든 영상은 지우고 다시 만들게 한다
        .onChange(of: includeIntro) { _, _ in discardResult() }
        .onChange(of: showStamps) { _, _ in discardResult() }
        .onChange(of: transitionRaw) { _, _ in discardResult() }
        .onChange(of: audioRaw) { _, _ in discardResult() }
        .task {
            guard autoMake, !didAutoMake else { return }
            didAutoMake = true
            AutoRecapSettings.markSeen(period)
            await AutoRecapScheduler.reschedule(recordedDays: Set(store.cuts.map(\.day)))
            // 화면이 다 뜬 뒤에 만든다
            try? await Task.sleep(nanoseconds: 400_000_000)
            if result == nil, !job.isBusy { await make() }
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
        .alert(noticeMessage ?? "", isPresented: Binding(
            get: { noticeMessage != nil },
            set: { if !$0 { noticeMessage = nil } }
        )) {
            Button(L10n.s("확인"), role: .cancel) {}
        }
    }

    // MARK: - 머리글

    private var header: some View {
        let count = items.count
        let seconds = StoryExporter.estimatedSeconds(items, settings: settings)
        return VStack(alignment: .leading, spacing: DCSpacing.s) {
            if let month = period.month {
                Text(month.title)
                    .font(DCFont.monthTitle)
                    .foregroundStyle(DCColor.textPrimary)
                    .accessibilityValue(L10n.monthYear(month))
                    .accessibilityIdentifier("recap.month")
            } else {
                Text(period.title)
                    .font(DCFont.monthTitle)
                    .foregroundStyle(DCColor.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .accessibilityIdentifier("recap.period")
            }
            // 1.4: 배지 두 개 대신 작은 인라인 글자 한 줄
            HStack(spacing: DCSpacing.s) {
                Text(count == 1 ? "1 CUT" : "\(count) CUTS")
                    .font(DCFont.label)
                    .tracking(0.8)
                    .foregroundStyle(count == 0 ? DCColor.textTertiary : DCColor.accentInk)
                Text(L10n.f("약 %.0f초 · 9:16", seconds.rounded(.up)))
                    .font(DCFont.label)
                    .foregroundStyle(DCColor.textSecondary)
            }
            if let month = period.month {
                if month == CutMonth.current() {
                    Text(L10n.s("지금까지 모인 컷으로 만들어요. 월말에 다시 만들면 새 컷까지 들어가요."))
                        .font(DCFont.caption)
                        .foregroundStyle(DCColor.textTertiary)
                }
            } else if period.contains(CutDay.today()) {
                Text(L10n.s("지금까지 모인 컷으로 만들어요. 기간이 끝난 뒤 다시 만들면 새 컷까지 들어가요."))
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textTertiary)
            } else if count == 0 {
                Text(L10n.s("이 기간에는 남긴 컷이 없어요."))
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textTertiary)
                    .accessibilityIdentifier("recap.emptyPeriod")
            }
        }
    }

    // MARK: - 미리보기

    private var preview: some View {
        let height = DCLayout.stampCanvasHeight
        let width = height * DCLayout.storyAspect
        return RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
            .fill(DCColor.surface)
            .frame(width: width, height: height)
            .overlay {
                if let player {
                    VideoPlayer(player: player.player)
                        .accessibilityIdentifier("recap.player")
                } else if collageCuts.isEmpty {
                    VStack(spacing: DCSpacing.s) {
                        Image(systemName: "film.stack")
                            .font(.system(size: 30, weight: .light))
                        Text(L10n.s("영상 만들기를 누르면\n여기서 미리 볼 수 있어요"))
                            .font(DCFont.caption)
                            .multilineTextAlignment(.center)
                    }
                    .foregroundStyle(DCColor.textTertiary)
                } else {
                    RecapCollagePreview(
                        thumbnailURLs: collageCuts.compactMap { store.fileURL($0.media.thumbnailPath) },
                        cutCount: items.count,
                        seconds: StoryExporter.estimatedSeconds(items, settings: settings)
                    )
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous))
    }

    /// 만들기 전 미리보기 콜라주에 쓸 컷: 가장 최근 4컷 (날짜순)
    private var collageCuts: [WorkoutCut] {
        Array(periodCuts.suffix(4))
    }

    // MARK: - 버튼

    private var bottomBar: some View {
        VStack(spacing: DCSpacing.s) {
            if let result {
                HStack(spacing: DCSpacing.s) {
                    Button {
                        Task { await saveToPhotos(result) }
                    } label: {
                        Label(L10n.s("사진첩에 저장"), systemImage: "square.and.arrow.down")
                    }
                    .buttonStyle(DCPrimaryButtonStyle())
                    .accessibilityIdentifier("recap.saveToPhotos")

                    Button {
                        shareOutput = result
                    } label: {
                        Label(L10n.s("SNS 공유"), systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(DCPrimaryButtonStyle())
                    .accessibilityIdentifier("recap.share")
                }
            } else {
                Button {
                    Task { await make() }
                } label: {
                    Label(L10n.s("영상 만들기"), systemImage: "film")
                }
                .buttonStyle(DCPrimaryButtonStyle())
                .disabled(items.isEmpty)
                .accessibilityIdentifier("recap.make")
            }
        }
        .disabled(job.isBusy)
        .padding(.horizontal, DCSpacing.screen)
        .padding(.vertical, DCSpacing.s)
        .background(DCColor.background.ignoresSafeArea(edges: .bottom))
    }

    // MARK: - 동작

    /// 앱은 늘 원래 품질로 만든다. DEBUG 빌드에서 UI 테스트가 `-fastRecapExport YES` 를 넘길 때만 가벼운 경로.
    private var quality: StoryExporter.RecapQuality {
        LaunchOptions.fastRecapExport ? .fastPreview : .full
    }

    private func make() async {
        let items = self.items
        guard !items.isEmpty, !job.isBusy else { return }
        discardResult()
        do {
            let output = try await job.makeRecap(period: period, items: items, settings: settings, quality: quality)
            result = output
            let looping = LoopingPlayer(url: output.url)
            player = looping
            looping.play()
        } catch is CancellationError {
            // 사용자가 취소했다: 알림 없이 만들기 전 화면으로
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func saveToPhotos(_ output: StoryExporter.Output) async {
        guard !job.isBusy else { return }
        do {
            try await job.saveToPhotos(output)
            noticeMessage = L10n.s("사진첩에 저장했어요.")
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func discardResult() {
        player?.stop()
        player = nil
        if let result {
            try? FileManager.default.removeItem(at: result.url)
        }
        result = nil
    }

    private func close() {
        job.cancel()
        discardResult()
        dismiss()
    }
}
