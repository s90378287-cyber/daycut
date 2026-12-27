import Foundation
import UserNotifications

/// "오늘의 컷" 리마인더 설정 (UserDefaults). 기본은 꺼짐 · 20:00.
enum ReminderSettings {
    static let enabledKey = "reminder.enabled"
    static let hourKey = "reminder.hour"
    static let minuteKey = "reminder.minute"
    static let defaultHour = 20
    static let defaultMinute = 0

    static var isEnabled: Bool { UserDefaults.standard.bool(forKey: enabledKey) }

    static var hour: Int {
        (UserDefaults.standard.object(forKey: hourKey) as? Int).map { min(max($0, 0), 23) } ?? defaultHour
    }

    static var minute: Int {
        (UserDefaults.standard.object(forKey: minuteKey) as? Int).map { min(max($0, 0), 59) } ?? defaultMinute
    }
}

/// "오늘의 컷" 리마인더 알림 (기기 안 로컬 알림, 서버 없음).
///
/// - 권한은 설정 시트에서 토글을 켤 때만 묻는다 (`requestAuthorization`). 켜지 않으면 아무것도 묻지 않고 예약하지 않는다.
/// - 앞으로 7일치를 날짜별로 미리 예약한다 (`daycut.daily-reminder.yyyy-MM-dd`). 이미 컷이 있는 날 · 이미 지난 시각은 건너뛴다.
/// - 앱이 활성화될 때 · 컷을 저장/삭제한 뒤 · 설정을 바꿀 때 `reschedule` 로 처음부터 다시 맞춘다.
enum ReminderScheduler {
    static let identifierPrefix = "daycut.daily-reminder."
    static let daysAhead = 7

    /// 예약할 알림 하나 (계산 결과, 점검용으로도 쓴다)
    struct Plan: Equatable {
        let day: CutDay
        let fireDate: Date

        var identifier: String { ReminderScheduler.identifierPrefix + day.key }
    }

    /// 예약 계획: 오늘부터 7일 중 컷이 없는 날의 hour:minute, 이미 지난 시각은 뺀다.
    static func plans(
        recordedDays: Set<CutDay>, hour: Int, minute: Int, now: Date, calendar: Calendar = .daycut
    ) -> [Plan] {
        let today = CutDay(date: now, calendar: calendar)
        let start = today.date(calendar: calendar)
        return (0..<daysAhead).compactMap { offset -> Plan? in
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            let day = CutDay(date: date, calendar: calendar)
            guard !recordedDays.contains(day),
                  let fire = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: date),
                  fire > now
            else { return nil }
            return Plan(day: day, fireDate: fire)
        }
    }

    /// 알림 권한 상태
    static func authorizationStatus() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    /// 알림 권한을 묻는다 (설정 시트에서 토글을 켤 때만). 이미 정해졌으면 그 결과를 돌려준다.
    static func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        switch await authorizationStatus() {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        @unknown default:
            return false
        }
    }

    /// 예약을 처음부터 다시 맞춘다. 꺼져 있거나 권한이 없으면 예약을 지우기만 한다 (권한을 묻지 않는다).
    static func reschedule(recordedDays: Set<CutDay>, now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let ours = pending.map(\.identifier).filter { $0.hasPrefix(identifierPrefix) }
        if !ours.isEmpty { center.removePendingNotificationRequests(withIdentifiers: ours) }

        guard ReminderSettings.isEnabled else { return }
        switch await authorizationStatus() {
        case .authorized, .provisional, .ephemeral:
            break
        default:
            return
        }

        let calendar = Calendar.daycut
        for plan in plans(recordedDays: recordedDays, hour: ReminderSettings.hour, minute: ReminderSettings.minute, now: now, calendar: calendar) {
            let content = UNMutableNotificationContent()
            content.title = L10n.s("오늘의 컷 남길 시간이에요")
            content.body = L10n.s("오늘 운동한 순간을 1~3초로 남겨 보세요.")
            content.sound = .default
            let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: plan.fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            do {
                try await center.add(UNNotificationRequest(identifier: plan.identifier, content: content, trigger: trigger))
            } catch {
                print("[reminder] schedule \(plan.identifier) failed: \(error)")
            }
        }
    }
}
