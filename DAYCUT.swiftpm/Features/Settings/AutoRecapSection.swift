import SwiftUI
import UIKit

/// 설정의 "자동 리캡" 칸 (1.3).
///
/// - 기본 꺼짐. 켤 때만 알림 권한을 묻는다(오늘의 컷 알림과 같은 권한). 거부되면 꺼진 채로 설정 앱 열기를 안내한다.
/// - 주기: 매주(기본) · 2주마다 · 매월. 무료는 매주만 고를 수 있고, 나머지는 잠금 + "준비 중" 안내(`FeatureFlags.autoRecapExtendedCadence`).
/// - 켜 두면 기간이 끝난 다음 날 21:00(매주면 월요일 오후 9시, `AutoRecapScheduler.notifyHour`)에 알림 하나(`daycut.weekly-recap`) → 누르면 그 기간 리캡을 바로 만든다.
/// - [지난 기간 리캡 보기]: 알림을 놓쳐도 막 끝난 기간 리캡을 연다.
struct AutoRecapSection: View {
    @Environment(CutStore.self) private var store

    @AppStorage(AutoRecapSettings.enabledKey) private var isEnabled = false
    @AppStorage(AutoRecapSettings.cadenceKey) private var cadenceRaw = RecapCadence.weekly.rawValue

    @State private var showsDeniedNotice = false
    @State private var isRequesting = false
    @State private var openedPeriod: RecapPeriod?

    private var cadence: RecapCadence { AutoRecapSettings.effectiveCadence(raw: cadenceRaw) }

    /// 막 끝난 기간
    private var lastPeriod: RecapPeriod {
        RecapPeriod.containing(CutDay.today(), cadence: cadence).previous
    }

    private var lastPeriodCutCount: Int {
        store.cuts.filter { lastPeriod.contains($0.day) }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.m) {
            Toggle(isOn: toggleBinding) {
                VStack(alignment: .leading, spacing: DCSpacing.xxs) {
                    Text(L10n.s("자동 리캡"))
                        .font(DCFont.bodyStrong)
                        .foregroundStyle(DCColor.textPrimary)
                    Text(L10n.s("매주 월요일 오후 9시에 지난주 컷을 9:16 영상으로 이어 보라고 알려 드려요"))
                        .font(DCFont.caption)
                        .foregroundStyle(DCColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .disabled(isRequesting)
            .accessibilityIdentifier("settings.autoRecapToggle")

            if isEnabled {
                cadencePicker
                openLastButton
            }

            if showsDeniedNotice {
                VStack(alignment: .leading, spacing: DCSpacing.s) {
                    Text(L10n.s("설정 앱에서 알림을 허용해 주세요"))
                        .font(DCFont.caption)
                        .foregroundStyle(DCColor.warning)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("settings.autoRecapDeniedNotice")
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label(L10n.s("설정 열기"), systemImage: "gearshape")
                            .font(DCFont.bodyStrong)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("settings.autoRecapOpenSystemSettings")
                }
            }
        }
        .padding(DCSpacing.m)
        .background(
            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                .fill(DCColor.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                .strokeBorder(DCColor.line, lineWidth: 1)
        )
        .task {
            // 켜 둔 뒤 설정 앱에서 알림을 끈 경우: 끄고 안내한다
            if isEnabled, await ReminderScheduler.authorizationStatus() == .denied {
                isEnabled = false
                showsDeniedNotice = true
                await reschedule()
            }
        }
        .fullScreenCover(item: $openedPeriod) { period in
            ThemedRoot { RecapView(period: period, autoMake: true) }
                .environment(store)
        }
    }

    // MARK: - 주기

    private var cadencePicker: some View {
        VStack(alignment: .leading, spacing: DCSpacing.s) {
            Text(L10n.s("주기"))
                .font(DCFont.body)
                .foregroundStyle(DCColor.textPrimary)
            ForEach(RecapCadence.allCases) { option in
                cadenceRow(option)
            }
            if RecapCadence.allCases.contains(where: { !$0.isUnlocked }) {
                Text(L10n.s("2주마다 · 매월 리캡은 준비 중이에요. 지금은 매주만 고를 수 있어요."))
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("settings.autoRecapLockedNotice")
            }
        }
    }

    private func cadenceRow(_ option: RecapCadence) -> some View {
        let isSelected = cadence == option
        return Button {
            guard option.isUnlocked, option != cadence else { return }
            cadenceRaw = option.rawValue
            Task { await reschedule() }
        } label: {
            HStack(spacing: DCSpacing.s) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(isSelected ? DCColor.accentInk : DCColor.textTertiary)
                Text(option.title)
                    .font(DCFont.body)
                    .foregroundStyle(option.isUnlocked ? DCColor.textPrimary : DCColor.textTertiary)
                Spacer(minLength: 0)
                if !option.isUnlocked {
                    Label(L10n.s("준비 중"), systemImage: "lock.fill")
                        .font(DCFont.caption)
                        .foregroundStyle(DCColor.textTertiary)
                }
            }
            .frame(minHeight: 36)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!option.isUnlocked)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier("settings.autoRecapCadence.\(option.rawValue)")
    }

    // MARK: - 지난 기간 리캡

    private var openLastButton: some View {
        let count = lastPeriodCutCount
        return VStack(alignment: .leading, spacing: DCSpacing.xxs) {
            Button {
                openedPeriod = lastPeriod
            } label: {
                Label(L10n.s("지난 기간 리캡 보기"), systemImage: "film.stack")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(DCSecondaryButtonStyle())
            .disabled(count == 0)
            .accessibilityIdentifier("settings.autoRecapOpenLast")
            Text(verbatim: "\(lastPeriod.title) · " + (count == 0 ? L10n.s("남긴 컷이 없어요") : L10n.f("%lld컷", count)))
                .font(DCFont.caption.monospacedDigit())
                .foregroundStyle(DCColor.textTertiary)
        }
    }

    // MARK: - 켜기 · 끄기

    /// 켜면 권한을 묻고(처음 한 번), 거부되면 꺼진 채로 되돌린다
    private var toggleBinding: Binding<Bool> {
        Binding {
            isEnabled
        } set: { newValue in
            guard newValue else {
                isEnabled = false
                Task { await reschedule() }
                return
            }
            isRequesting = true
            Task {
                let granted = await ReminderScheduler.requestAuthorization()
                isRequesting = false
                isEnabled = granted
                showsDeniedNotice = !granted
                await reschedule()
            }
        }
    }

    private func reschedule() async {
        await AutoRecapScheduler.reschedule(recordedDays: Set(store.cuts.map(\.day)))
    }
}
