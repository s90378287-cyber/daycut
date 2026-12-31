import SwiftUI
import UIKit

/// 설정 (홈 오른쪽 위 톱니 버튼): 오늘의 컷 알림 켜기 · 시각, 자동 리캡(1.3, `AutoRecapSection`).
///
/// - 알림은 기본 꺼짐. 토글을 켤 때만 알림 권한을 묻는다. 거부되면 토글을 끄고 설정 앱 열기를 안내한다.
/// - 켜면 앞으로 7일 중 아직 컷이 없는 날, 고른 시각에 알림이 온다 (`ReminderScheduler`).
struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(CutStore.self) private var store

    @AppStorage(ReminderSettings.enabledKey) private var isEnabled = false
    @AppStorage(ReminderSettings.hourKey) private var hour = ReminderSettings.defaultHour
    @AppStorage(ReminderSettings.minuteKey) private var minute = ReminderSettings.defaultMinute

    /// 알림 권한이 거부돼 있어 켤 수 없을 때 안내
    @State private var showsDeniedNotice = false
    @State private var isRequesting = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DCSpacing.xl) {
                    reminderSection
                    AutoRecapSection()
                }
                .padding(.horizontal, DCSpacing.screen)
                .padding(.vertical, DCSpacing.l)
            }
            .scrollIndicators(.hidden)
            .background(DCColor.background.ignoresSafeArea())
            .navigationTitle(L10n.s("설정"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DCColor.background, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.s("완료")) { dismiss() }
                        .accessibilityIdentifier("settings.done")
                }
            }
        }
        .preferredColorScheme(DCColor.colorScheme)
        .tint(DCColor.accentInk)
        .task {
            // 켜 둔 뒤 설정 앱에서 알림을 끈 경우: 토글을 끄고 안내한다
            if isEnabled, await ReminderScheduler.authorizationStatus() == .denied {
                isEnabled = false
                showsDeniedNotice = true
                await reschedule()
            }
        }
    }

    private var reminderSection: some View {
        VStack(alignment: .leading, spacing: DCSpacing.m) {
            Toggle(isOn: toggleBinding) {
                VStack(alignment: .leading, spacing: DCSpacing.xxs) {
                    Text(L10n.s("오늘의 컷 알림"))
                        .font(DCFont.bodyStrong)
                        .foregroundStyle(DCColor.textPrimary)
                    Text(L10n.s("오늘 컷을 남겼으면 울리지 않아요"))
                        .font(DCFont.caption)
                        .foregroundStyle(DCColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .disabled(isRequesting)
            .accessibilityIdentifier("settings.reminderToggle")

            DatePicker(selection: timeBinding, displayedComponents: .hourAndMinute) {
                Text(L10n.s("알림 시각"))
                    .font(DCFont.body)
                    .foregroundStyle(DCColor.textPrimary)
            }
            .disabled(!isEnabled)
            .opacity(isEnabled ? 1 : 0.4)
            .accessibilityIdentifier("settings.reminderTime")

            if showsDeniedNotice {
                VStack(alignment: .leading, spacing: DCSpacing.s) {
                    Text(L10n.s("설정 앱에서 알림을 허용해 주세요"))
                        .font(DCFont.caption)
                        .foregroundStyle(DCColor.warning)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("settings.deniedNotice")
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label(L10n.s("설정 열기"), systemImage: "gearshape")
                            .font(DCFont.bodyStrong)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("settings.openSystemSettings")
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
    }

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

    /// 시:분 (날짜는 쓰지 않는다)
    private var timeBinding: Binding<Date> {
        Binding {
            Calendar.daycut.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date()
        } set: { newValue in
            let parts = Calendar.daycut.dateComponents([.hour, .minute], from: newValue)
            hour = parts.hour ?? ReminderSettings.defaultHour
            minute = parts.minute ?? ReminderSettings.defaultMinute
            Task { await reschedule() }
        }
    }

    private func reschedule() async {
        await ReminderScheduler.reschedule(recordedDays: Set(store.cuts.map(\.day)))
    }
}
