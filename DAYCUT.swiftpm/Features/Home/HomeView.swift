import SwiftUI

/// 화면 1. 홈 — 월간 캘린더 & 대시보드
struct HomeView: View {
    @Environment(CutStore.self) private var store

    @State private var month = CutMonth.current()
    /// 이 날짜로 기록 추가 화면을 연다
    @State private var addTarget: CutDay?
    @State private var detailCut: WorkoutCut?
    /// 이 달의 월간 결산 화면을 연다
    @State private var recapMonth: CutMonth?
    /// 상세 화면에서 "이 날 다시 남기기"를 누르면, 상세가 닫힌 뒤 기록 추가를 연다
    @State private var pendingRetake: CutDay?
    /// 앱 테마(바탕 · 포인트 색) 시트
    @State private var showsTheme = false
    /// 캡처용 실행 인자(-openAddCut)는 한 번만 처리한다
    @State private var handledLaunchOptions = false

    var body: some View {
        let monthCuts = store.cuts(in: month)

        ScrollView {
            VStack(alignment: .leading, spacing: DCSpacing.l) {
                MonthHeader(
                    month: month,
                    cutCount: monthCuts.count,
                    canGoForward: month < CutMonth.current(),
                    onPrevious: { month = month.adding(months: -1) },
                    onNext: { month = month.adding(months: 1) },
                    onTheme: { showsTheme = true }
                )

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
                Label("오늘의 컷 남기기", systemImage: "plus")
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
            AddCutView(initialDay: day)
                .dcThemed()
        }
        .fullScreenCover(item: $recapMonth) { month in
            RecapView(month: month)
                .dcThemed()
        }
        .sheet(isPresented: $showsTheme) {
            ThemeSheet()
                .presentationDetents([.large])
        }
        .sheet(item: $detailCut, onDismiss: {
            if let day = pendingRetake {
                pendingRetake = nil
                addTarget = day
            }
        }) { cut in
            CutDetailView(cut: cut) {
                pendingRetake = cut.day
                detailCut = nil
            }
            .dcThemed()
        }
        .task {
            guard !handledLaunchOptions else { return }
            handledLaunchOptions = true
            guard LaunchOptions.opensAddCut || LaunchOptions.opensRecap || LaunchOptions.opensTheme else { return }
            // 첫 화면이 다 뜬 뒤에 띄운다 (첫 onAppear 에서 바로 띄우면 빈 화면으로 남을 수 있다)
            try? await Task.sleep(nanoseconds: 500_000_000)
            if LaunchOptions.opensAddCut {
                addTarget = CutDay.today()
            } else if LaunchOptions.opensRecap {
                recapMonth = month
            } else if LaunchOptions.opensTheme {
                showsTheme = true
            }
        }
    }
}

/// 상단: 워드마크, 테마 버튼, 연/월 이동, 이번 달 컷 수 배지
private struct MonthHeader: View {
    let month: CutMonth
    let cutCount: Int
    let canGoForward: Bool
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onTheme: () -> Void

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
                    .minimumScaleFactor(0.7)
                Button(action: onTheme) {
                    Image(systemName: "paintpalette")
                        .font(DCFont.bodyStrong)
                        .foregroundStyle(DCColor.textPrimary)
                        .frame(width: 32, height: 32)
                }
                .accessibilityLabel("앱 테마")
                .accessibilityIdentifier("home.themeButton")
            }

            HStack(alignment: .center, spacing: DCSpacing.s) {
                Button(action: onPrevious) {
                    Image(systemName: "chevron.left")
                        .font(DCFont.bodyStrong)
                        .frame(width: 32, height: 32)
                }
                .accessibilityLabel("이전 달")
                .accessibilityIdentifier("home.previousMonth")

                Text(month.title)
                    .font(DCFont.monthTitle)
                    .foregroundStyle(DCColor.textPrimary)
                    .accessibilityIdentifier("home.monthTitle")

                Button(action: onNext) {
                    Image(systemName: "chevron.right")
                        .font(DCFont.bodyStrong)
                        .frame(width: 32, height: 32)
                }
                .disabled(!canGoForward)
                .accessibilityLabel("다음 달")
                .accessibilityIdentifier("home.nextMonth")

                Spacer()

                DCBadge(text: cutCount == 1 ? "1 CUT" : "\(cutCount) CUTS")
                    .accessibilityIdentifier("home.cutCount")
            }
            .foregroundStyle(DCColor.textPrimary)
        }
    }
}

private struct EmptyMonthHint: View {
    let isCurrentMonth: Bool

    var body: some View {
        Text(isCurrentMonth
             ? "아직 이번 달 기록이 없어요. 운동하러 간 순간을 10초 안에 남겨 보세요."
             : "이 달에는 기록이 없어요.")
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
