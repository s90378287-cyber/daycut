import SwiftUI

/// Apple 건강 카드 (1.2, 선택). 컷 상세와 스탬프 편집기가 함께 쓴다.
///
/// - 불러온 값이 있으면 "1시간 30분 · 612 kcal · 평균 148 BPM" 한 줄을 보여 준다.
/// - 1.4: 큰 카드 대신 한 줄 행 — 값이 없으면 행 전체가 [Apple 건강에서 운동 불러오기],
///   값이 있으면 하트 + 요약 한 줄 + 오른쪽 작은 아이콘 버튼(다른 운동 불러오기 · 지우기).
/// - [Apple 건강에서 운동 불러오기]를 눌렀을 때만 읽기 권한을 요청하고, 그날 운동을 가까운 순으로 보여 준다.
///   하나 고르면 `onImport` — 컷 상세는 `CutStore.updateHealthMetrics` 로 바로 저장, 스탬프 편집기는 편집 중인 값만 바꾸고
///   [저장] 때 스탬프와 함께 저장한다. 어느 쪽이든 프레임 스탬프(스포츠 데이터 등) 데이터 행이 바로 채워진다.
/// - [지우기] · [다른 운동 불러오기] 동작은 두 화면에서 같다.
/// - 거부 · 기록 없음 · 쓸 수 없는 빌드면 안내만 하고 다른 기능은 그대로 쓸 수 있다.
/// - 접근성 ID: `<idPrefix>.healthImport` · `.healthClear` · `.healthMetrics` · `.healthMessage`
///   (컷 상세 `detail.*`, 스탬프 편집기 `stamp.*`), 운동 고르기 시트는 둘 다 `health.candidate.<n>` · `health.cancel`.
struct CutHealthCard: View {
    /// 운동을 찾을 날
    let day: CutDay
    /// 가까운 순으로 정렬할 기준 시각 (컷을 기록한 시각, 모르면 nil)
    let referenceTime: Date?
    /// 지금 불러와 있는 값 (없으면 nil)
    let metrics: WorkoutMetrics?
    /// 접근성 ID 앞부분 (`detail` · `stamp`)
    var idPrefix: String = "detail"
    /// 제목 아래 짧은 안내 (스탬프 편집기: 프레임에 바로 보인다는 안내)
    var note: String? = nil
    /// 고른 운동 반영 (실패하면 throw → 안내)
    let onImport: (HealthWorkoutImporter.Candidate) throws -> Void
    /// 불러온 값 지우기
    let onClear: () throws -> Void

    @State private var isLoading = false
    @State private var message: String?
    @State private var candidates: [HealthWorkoutImporter.Candidate] = []
    @State private var showsPicker = false

    /// 컷 상세: 저장된 컷의 날짜 · 기록 시각 · 운동 값
    init(
        cut: WorkoutCut,
        onImport: @escaping (HealthWorkoutImporter.Candidate) throws -> Void,
        onClear: @escaping () throws -> Void
    ) {
        self.init(day: cut.day, referenceTime: cut.recordedTime, metrics: cut.metrics, onImport: onImport, onClear: onClear)
    }

    init(
        day: CutDay,
        referenceTime: Date?,
        metrics: WorkoutMetrics?,
        idPrefix: String = "detail",
        note: String? = nil,
        onImport: @escaping (HealthWorkoutImporter.Candidate) throws -> Void,
        onClear: @escaping () throws -> Void
    ) {
        self.day = day
        self.referenceTime = referenceTime
        self.metrics = metrics
        self.idPrefix = idPrefix
        self.note = note
        self.onImport = onImport
        self.onClear = onClear
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.xs) {
            Group {
                if let line = metrics?.summaryLine {
                    HStack(spacing: DCSpacing.s) {
                        heartIcon
                        Text(line)
                            .font(DCFont.body.monospacedDigit())
                            .foregroundStyle(DCColor.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .accessibilityLabel(L10n.s("Apple 건강") + ", " + line)
                            .accessibilityIdentifier("\(idPrefix).healthMetrics")
                        Spacer(minLength: 0)
                        Button {
                            Task { await load() }
                        } label: {
                            rowIcon(isLoading ? nil : "arrow.triangle.2.circlepath")
                        }
                        .buttonStyle(.plain)
                        .disabled(isLoading)
                        .accessibilityLabel(L10n.s("다른 운동 불러오기"))
                        .accessibilityIdentifier("\(idPrefix).healthImport")
                        Button {
                            clear()
                        } label: {
                            rowIcon("xmark")
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L10n.s("지우기"))
                        .accessibilityIdentifier("\(idPrefix).healthClear")
                    }
                } else {
                    Button {
                        Task { await load() }
                    } label: {
                        HStack(spacing: DCSpacing.s) {
                            heartIcon
                            Text(L10n.s("Apple 건강에서 운동 불러오기"))
                                .font(DCFont.body)
                                .foregroundStyle(DCColor.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Spacer(minLength: 0)
                            if isLoading {
                                ProgressView()
                            } else {
                                Image(systemName: "chevron.right")
                                    .font(DCFont.caption)
                                    .foregroundStyle(DCColor.textTertiary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(isLoading)
                    .accessibilityIdentifier("\(idPrefix).healthImport")
                }
            }
            .padding(.horizontal, DCSpacing.m)
            .frame(minHeight: DCLayout.compactRowHeight)
            .background(
                RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                    .fill(DCColor.cellSurface)
            )

            if let note {
                Text(note)
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, DCSpacing.xs)
            }

            if let message {
                Text(message)
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, DCSpacing.xs)
                    .accessibilityIdentifier("\(idPrefix).healthMessage")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sheet(isPresented: $showsPicker) {
            ThemedRoot {
                HealthWorkoutPicker(day: day, candidates: candidates) { candidate in
                    choose(candidate)
                }
            }
            .presentationDetents([.medium, .large])
        }
    }

    private var heartIcon: some View {
        Image(systemName: "heart.fill")
            .font(DCFont.caption)
            .foregroundStyle(DCColor.accentInk)
            .frame(width: 20)
            .accessibilityHidden(true)
    }

    /// 행 오른쪽 작은 아이콘 버튼 모양 (nil = 불러오는 중)
    private func rowIcon(_ symbol: String?) -> some View {
        Group {
            if let symbol {
                Image(systemName: symbol)
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textSecondary)
            } else {
                ProgressView()
            }
        }
        .frame(width: 32, height: 32)
        .contentShape(Rectangle())
    }

    /// 버튼을 눌렀을 때만: 읽기 권한 요청 → 그날 운동 읽기
    private func load() async {
        message = nil
        guard HealthWorkoutImporter.isAvailable else {
            message = HealthWorkoutImporter.ImportError.unavailable.errorDescription
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            try await HealthWorkoutImporter.requestReadAccess()
            let found = try await HealthWorkoutImporter.workouts(on: day, near: referenceTime)
            if found.isEmpty {
                // 읽기를 거부해도 HealthKit 은 빈 목록을 준다 → 두 경우를 함께 안내한다
                message = L10n.s("이 날 Apple 건강에 운동 기록이 없어요. 건강 앱에서 DAYCUT 읽기 권한을 허용했는지도 확인해 주세요.")
            } else {
                candidates = found
                showsPicker = true
            }
        } catch {
            message = error.localizedDescription
        }
    }

    private func choose(_ candidate: HealthWorkoutImporter.Candidate) {
        showsPicker = false
        do {
            try onImport(candidate)
            message = candidate.metrics.cleaned?.hasNumbers != true ? L10n.s("이 운동에는 시간 · 칼로리 · 심박 기록이 없어요.") : nil
        } catch {
            message = L10n.s("운동 데이터를 저장하지 못했어요. 잠시 후 다시 시도해 주세요.")
        }
    }

    private func clear() {
        do {
            try onClear()
            message = nil
        } catch {
            message = L10n.s("운동 데이터를 저장하지 못했어요. 잠시 후 다시 시도해 주세요.")
        }
    }
}

/// 그날 Apple 건강 운동 고르기 (가까운 순)
private struct HealthWorkoutPicker: View {
    @Environment(\.dismiss) private var dismiss

    let day: CutDay
    let candidates: [HealthWorkoutImporter.Candidate]
    let onChoose: (HealthWorkoutImporter.Candidate) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DCSpacing.s) {
                    ForEach(Array(candidates.enumerated()), id: \.element.id) { index, candidate in
                        Button {
                            onChoose(candidate)
                        } label: {
                            row(candidate)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("health.candidate.\(index)")
                    }
                }
                .padding(.horizontal, DCSpacing.screen)
                .padding(.vertical, DCSpacing.l)
            }
            .background(DCColor.background.ignoresSafeArea())
            .navigationTitle(L10n.f("%@ 운동", L10n.monthDay(day)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.s("취소")) { dismiss() }
                        .accessibilityIdentifier("health.cancel")
                }
            }
        }
    }

    private func row(_ candidate: HealthWorkoutImporter.Candidate) -> some View {
        HStack(alignment: .top, spacing: DCSpacing.m) {
            Image(systemName: candidate.category?.symbolName ?? "figure.mixed.cardio")
                .font(DCFont.bodyStrong)
                .foregroundStyle(DCColor.accentInk)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: DCSpacing.xxs) {
                Text(candidate.category?.title ?? L10n.s("기타 운동"))
                    .font(DCFont.bodyStrong)
                    .foregroundStyle(DCColor.textPrimary)
                Text(timeRange(candidate))
                    .font(DCFont.caption.monospacedDigit())
                    .foregroundStyle(DCColor.textSecondary)
                if let line = candidate.metrics.cleaned?.summaryLine {
                    Text(line)
                        .font(DCFont.caption.monospacedDigit())
                        .foregroundStyle(DCColor.textSecondary)
                }
                if let source = candidate.sourceName, !source.isEmpty {
                    Text(source)
                        .font(DCFont.caption)
                        .foregroundStyle(DCColor.textTertiary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(DCFont.caption)
                .foregroundStyle(DCColor.textTertiary)
        }
        .padding(DCSpacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                .fill(DCColor.surface)
        )
        .contentShape(Rectangle())
    }

    /// "07:10 – 08:05" (화면 언어 · 기기 12/24시간 설정)
    private func timeRange(_ candidate: HealthWorkoutImporter.Candidate) -> String {
        let formatter = DateIntervalFormatter()
        formatter.locale = L10n.locale
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter.string(from: candidate.start, to: candidate.end)
    }
}
