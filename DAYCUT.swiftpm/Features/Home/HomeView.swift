import SwiftUI

/// 화면 1. 홈 — 월간 캘린더 & 대시보드
struct HomeView: View {
    @Environment(CutStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase

    @State private var month = CutMonth.current()
    /// 이 날짜로 기록 추가 화면을 연다
    @State private var addTarget: CutDay?
    @State private var detailCut: WorkoutCut?
    /// 이 달의 월간 결산 화면을 연다
    @State private var recapMonth: CutMonth?
    /// 자동 리캡 기간 화면 (알림을 눌렀을 때, 1.3)
    @State private var recapPeriod: RecapPeriod?
    /// 자동 리캡 알림을 눌렀을 때 열 기간을 받는다
    private var recapRouter: RecapRouter { .shared }
    /// 상세 화면에서 "이 날 다시 남기기"를 누르면, 상세가 닫힌 뒤 기록 추가를 연다
    @State private var pendingRetake: CutDay?
    /// 캡처용 실행 인자(-openAddCut)는 한 번만 처리한다
    @State private var handledLaunchOptions = false
    /// 테마 고르기 시트
    @State private var isThemeOpen = false
    /// 설정 시트 (오늘의 컷 알림)
    @State private var isSettingsOpen = false

    /// 컷이 있는 날 (연속 기록 · 알림 예약)
    private var recordedDays: Set<CutDay> { Set(store.cuts.map(\.day)) }

    // MARK: - 달 이동 (화살표 · 스와이프 공용)

    /// 이전 달로
    private func showPreviousMonth() {
        month = month.adding(months: -1)
    }

    /// 다음 달로 — 이번 달보다 뒤로는 가지 않는다. 옮겼으면 true
    @discardableResult
    private func showNextMonth() -> Bool {
        guard month < CutMonth.current() else { return false }
        month = month.adding(months: 1)
        return true
    }

    /// 달력 좌우 스와이프: 가로로 50pt 이상, 세로보다 1.5배 넘게 밀었을 때만.
    /// 오른쪽 = 이전 달, 왼쪽 = 다음 달(이번 달까지만). 실제로 옮길 때만 짧은 애니메이션 + 가벼운 햅틱
    private func handleCalendarSwipe(_ value: DragGesture.Value) {
        let dx = value.translation.width
        let dy = value.translation.height
        guard abs(dx) >= 50, abs(dx) > abs(dy) * 1.5 else { return }
        if dx > 0 {
            withAnimation(.easeInOut(duration: 0.2)) { showPreviousMonth() }
        } else {
            guard month < CutMonth.current() else { return }
            withAnimation(.easeInOut(duration: 0.2)) { showNextMonth() }
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    var body: some View {
        let monthCuts = store.cuts(in: month)

        ScrollView {
            VStack(alignment: .leading, spacing: DCSpacing.l) {
                MonthHeader(
                    month: month,
                    cutCount: monthCuts.count,
                    canGoForward: month < CutMonth.current(),
                    onPrevious: { showPreviousMonth() },
                    onNext: { showNextMonth() },
                    onTheme: { isThemeOpen = true },
                    onSettings: { isSettingsOpen = true }
                )

                StreakBadge(summary: StreakCalculator.summary(days: recordedDays, today: CutDay.today()))

                if let problem = store.storageProblem {
                    StorageProblemCard(message: problem)
                }

                MonthCalendarGrid(month: month) { day in
                    if let cut = store.cut(on: day) {
                        detailCut = cut
                    } else if day <= CutDay.today() {
                        addTarget = day
                    }
                }
                // 좌우로 밀어 이전/다음 달 — 세로 스크롤 · 날짜 칸 누르기와 함께 쓰이도록 simultaneousGesture
                .simultaneousGesture(
                    DragGesture(minimumDistance: 20)
                        .onEnded(handleCalendarSwipe)
                )

                if monthCuts.isEmpty {
                    EmptyMonthHint(isCurrentMonth: month == CutMonth.current())
                }

                RecapPreviewBanner(month: month, cutCount: monthCuts.count) {
                    recapMonth = month
                }
            }
            .padding(.horizontal, DCSpacing.screen)
            .padding(.top, DCSpacing.s)
            .padding(.bottom, DCSpacing.xl)
        }
        .scrollIndicators(.hidden)
        .background(DCColor.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            Button {
                addTarget = CutDay.today()
            } label: {
                Label(L10n.s("오늘의 컷 남기기"), systemImage: "plus")
            }
            .buttonStyle(DCPrimaryButtonStyle())
            .disabled(!store.canSave)
            .accessibilityIdentifier("home.addCutButton")
            .padding(.horizontal, DCSpacing.screen)
            .padding(.top, DCSpacing.s)
            .padding(.bottom, DCSpacing.s)
            .background(DCColor.background.ignoresSafeArea(edges: .bottom))
        }
        .fullScreenCover(item: $addTarget) { day in
            ThemedRoot { AddCutView(initialDay: day) }
        }
        .fullScreenCover(item: $recapMonth) { month in
            ThemedRoot { RecapView(month: month) }
        }
        // 자동 리캡: 알림에서 열면 그 기간 영상을 바로 만든다 (캡처용 실행 인자는 만들지 않고 보기만)
        .fullScreenCover(item: $recapPeriod) { period in
            ThemedRoot { RecapView(period: period, autoMake: !LaunchOptions.opensWeeklyRecap) }
        }
        .sheet(isPresented: $isThemeOpen) {
            ThemeSheet()
                .presentationDetents([.large])
        }
        .sheet(isPresented: $isSettingsOpen) {
            SettingsSheet()
                .presentationDetents([.medium, .large])
        }
        .sheet(item: $detailCut, onDismiss: {
            if let day = pendingRetake {
                pendingRetake = nil
                addTarget = day
            }
        }) { cut in
            ThemedRoot {
                CutDetailView(cut: cut) {
                    pendingRetake = cut.day
                    detailCut = nil
                }
            }
        }
        // 오늘의 컷 알림: 앱이 활성화될 때 · 컷을 저장/삭제한 뒤 다시 맞춘다 (꺼져 있으면 지우기만, 권한은 묻지 않는다)
        // 자동 리캡 알림도 같이 맞춘다 (꺼져 있으면 지우기만)
        .task(id: recordedDays) {
            await ReminderScheduler.reschedule(recordedDays: recordedDays)
            await AutoRecapScheduler.reschedule(recordedDays: recordedDays)
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task {
                await ReminderScheduler.reschedule(recordedDays: recordedDays)
                await AutoRecapScheduler.reschedule(recordedDays: recordedDays)
            }
        }
        .onChange(of: recapRouter.pendingPeriod, initial: true) { _, period in
            guard let period else { return }
            recapRouter.pendingPeriod = nil
            openRecap(period)
        }
        // 위젯이 여는 주소: daycut://add (오늘의 컷 남기기) · daycut://today (오늘 컷 상세, 없으면 남기기)
        .onOpenURL { url in
            guard let link = DaycutLink(url: url) else { return }
            openLink(link)
        }
        .task {
            guard !handledLaunchOptions else { return }
            handledLaunchOptions = true
            guard LaunchOptions.opensAddCut || LaunchOptions.opensRecap || LaunchOptions.opensTheme || LaunchOptions.opensSettings
                || LaunchOptions.opensWeeklyRecap else { return }
            // 첫 화면이 다 뜬 뒤에 띄운다 (첫 onAppear 에서 바로 띄우면 빈 화면으로 남을 수 있다)
            try? await Task.sleep(nanoseconds: 500_000_000)
            if LaunchOptions.opensAddCut {
                addTarget = CutDay.today()
            } else if LaunchOptions.opensRecap {
                recapMonth = month
            } else if LaunchOptions.opensTheme {
                isThemeOpen = true
            } else if LaunchOptions.opensSettings {
                isSettingsOpen = true
            } else if LaunchOptions.opensWeeklyRecap {
                recapPeriod = RecapPeriod.containing(CutDay.today(), cadence: .weekly)
            }
        }
    }
}

extension HomeView {
    /// 위젯 주소로 화면을 연다. 다른 화면이 떠 있으면 닫고 나서 연다 (이미 남기기 화면이면 그대로 둔다).
    private func openLink(_ link: DaycutLink) {
        guard addTarget == nil else { return }
        let today = CutDay.today()
        let wasPresenting = detailCut != nil || recapMonth != nil || recapPeriod != nil || isThemeOpen || isSettingsOpen
        detailCut = nil
        recapMonth = nil
        recapPeriod = nil
        isThemeOpen = false
        isSettingsOpen = false
        pendingRetake = nil
        month = today.cutMonth
        Task { @MainActor in
            // 닫는 애니메이션 · 앱을 막 켠 첫 화면이 끝난 뒤에 띄운다 (겹치면 새 화면이 무시될 수 있다)
            try? await Task.sleep(nanoseconds: wasPresenting ? 700_000_000 : 400_000_000)
            guard addTarget == nil else { return }
            switch link {
            case .today:
                if let cut = store.cut(on: today) {
                    detailCut = cut
                    return
                }
                fallthrough
            case .add:
                guard store.canSave else { return }
                addTarget = today
            }
        }
    }
}

extension HomeView {
    /// 자동 리캡 알림으로 그 기간 화면을 연다. 기록 추가 중이면 그대로 두고, 다른 화면이 떠 있으면 닫고 나서 연다.
    private func openRecap(_ period: RecapPeriod) {
        guard addTarget == nil else { return }
        if recapPeriod == period { return }
        let wasPresenting = detailCut != nil || recapMonth != nil || recapPeriod != nil || isThemeOpen || isSettingsOpen
        detailCut = nil
        recapMonth = nil
        recapPeriod = nil
        isThemeOpen = false
        isSettingsOpen = false
        pendingRetake = nil
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: wasPresenting ? 700_000_000 : 400_000_000)
            guard addTarget == nil else { return }
            recapPeriod = period
        }
    }
}

/// 상단: 워드마크, 연/월 이동, 이번 달 컷 수 배지
private struct MonthHeader: View {
    let month: CutMonth
    let cutCount: Int
    let canGoForward: Bool
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onTheme: () -> Void
    let onSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.s) {
            HStack {
                Text("DAYCUT.")
                    .font(DCFont.wordmark)
                    .tracking(1.2)
                    .foregroundStyle(DCColor.textPrimary)
                Spacer()
                Text("RECORD DAILY. RELIVE MONTHLY.")
                    .font(DCFont.caption)
                    .tracking(0.8)
                    .foregroundStyle(DCColor.textTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Button(action: onTheme) {
                    Image(systemName: "paintpalette.fill")
                        .font(DCFont.bodyStrong)
                        .foregroundStyle(DCColor.accentInk)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(DCColor.surface))
                }
                .accessibilityLabel(L10n.s("테마 바꾸기"))
                .accessibilityIdentifier("home.theme")
                Button(action: onSettings) {
                    Image(systemName: "gearshape.fill")
                        .font(DCFont.bodyStrong)
                        .foregroundStyle(DCColor.accentInk)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(DCColor.surface))
                }
                .accessibilityLabel(L10n.s("설정"))
                .accessibilityIdentifier("home.settings")
            }

            HStack(alignment: .center, spacing: DCSpacing.s) {
                Button(action: onPrevious) {
                    Image(systemName: "chevron.left")
                        .font(DCFont.bodyStrong)
                        .frame(width: 32, height: 32)
                }
                .accessibilityLabel(L10n.s("이전 달"))
                .accessibilityIdentifier("home.previousMonth")

                Text(month.title)
                    .font(DCFont.monthTitle)
                    .foregroundStyle(DCColor.textPrimary)
                    .accessibilityValue(L10n.monthYear(month))
                    .accessibilityIdentifier("home.monthTitle")

                Button(action: onNext) {
                    Image(systemName: "chevron.right")
                        .font(DCFont.bodyStrong)
                        .frame(width: 32, height: 32)
                }
                .disabled(!canGoForward)
                .accessibilityLabel(L10n.s("다음 달"))
                .accessibilityIdentifier("home.nextMonth")

                Spacer()

                DCBadge(text: cutCount == 1 ? "1 CUT" : "\(cutCount) CUTS")
                    .accessibilityIdentifier("home.cutCount")
            }
            .foregroundStyle(DCColor.textPrimary)
        }
    }
}

/// 연속 기록 배지: "12일 연속" (가장 긴 기록이 더 길면 함께). 0이면 숨긴다.
private struct StreakBadge: View {
    let summary: StreakSummary

    var body: some View {
        if summary.current > 0 {
            HStack(spacing: DCSpacing.s) {
                Image(systemName: "flame.fill")
                    .foregroundStyle(DCColor.accentInk)
                Text(L10n.f("%lld일 연속", summary.current))
                    .font(DCFont.bodyStrong.monospacedDigit())
                    .foregroundStyle(DCColor.textPrimary)
                if summary.longest > summary.current {
                    Text(L10n.f("최고 %lld일", summary.longest))
                        .font(DCFont.caption.monospacedDigit())
                        .foregroundStyle(DCColor.textSecondary)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, DCSpacing.m)
            .padding(.vertical, DCSpacing.s)
            .background(Capsule().fill(DCColor.surface))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("home.streak")
        }
    }
}

private struct EmptyMonthHint: View {
    let isCurrentMonth: Bool

    var body: some View {
        Text(isCurrentMonth
             ? L10n.s("아직 이번 달 기록이 없어요. 운동하러 간 순간을 10초 안에 남겨 보세요.")
             : L10n.s("이 달에는 기록이 없어요."))
            .font(DCFont.body)
            .foregroundStyle(DCColor.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("home.emptyHint")
    }
}

private struct StorageProblemCard: View {
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: DCSpacing.s) {
            Image(systemName: "exclamationmark.triangle")
            Text(message)
                .font(DCFont.body)
        }
        .foregroundStyle(DCColor.warning)
        .padding(DCSpacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: DCRadius.card).fill(DCColor.surface))
        .accessibilityIdentifier("home.storageProblem")
    }
}
