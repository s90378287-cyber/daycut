import Foundation
import Observation
import UserNotifications

/// "자동 리캡" 설정 (UserDefaults). 기본은 꺼짐 · 매주.
enum AutoRecapSettings {
    static let enabledKey = "autoRecap.enabled"
    static let cadenceKey = "autoRecap.cadence"
    /// 마지막으로 본 리캡 기간 (`RecapPeriod.key`). 이 기간은 다시 알리지 않는다.
    static let lastSeenKey = "autoRecap.lastSeenPeriod"

    static var isEnabled: Bool { UserDefaults.standard.bool(forKey: enabledKey) }

    /// 지금 쓰는 주기 (잠긴 주기가 저장돼 있으면 매주)
    static var cadence: RecapCadence {
        effectiveCadence(raw: UserDefaults.standard.string(forKey: cadenceKey))
    }

    static func effectiveCadence(raw: String?) -> RecapCadence {
        guard let raw, let cadence = RecapCadence(rawValue: raw), cadence.isUnlocked else { return .weekly }
        return cadence
    }

    static var lastSeenPeriodKey: String? { UserDefaults.standard.string(forKey: lastSeenKey) }

    /// 리캡 화면을 열면 그 기간을 "봤다"로 남긴다 (예전 기간을 다시 열어도 더 최근에 본 기간은 덮지 않는다)
    static func markSeen(_ period: RecapPeriod) {
        let next = updatedLastSeen(current: lastSeenPeriodKey, seen: period)
        UserDefaults.standard.set(next, forKey: lastSeenKey)
    }

    /// 새로 남길 "마지막으로 본 기간" 키 (순수 함수 — 자체 점검용)
    static func updatedLastSeen(current: String?, seen: RecapPeriod) -> String {
        guard let current, let old = RecapPeriod(key: current), old.cadence == seen.cadence, old.start > seen.start else {
            return seen.key
        }
        return old.key
    }
}

/// 자동 리캡 알림 (기기 안 로컬 알림 하나, 서버 없음).
///
/// - 권한은 설정에서 "자동 리캡"을 켤 때만 묻는다 (오늘의 컷 알림과 같은 알림 권한). 꺼져 있으면 아무것도 예약하지 않는다.
/// - 알림은 늘 하나(`daycut.weekly-recap`)만 예약한다 — 다시 맞출 때 같은 식별자로 바꿔 넣으니 겹치지 않는다.
/// - 예약 대상: 막 끝난 기간(아직 알릴 시각 전이면) 또는 지금 기간. 컷이 하나도 없는 기간 · 마지막으로 본 기간은 알리지 않는다.
///   알릴 시각(다음 기간 첫날 21:00 — 매주면 월요일 오후 9시)이 지난 기간은 다시 예약하지 않아 같은 기간을 두 번 알리지 않는다.
/// - 알림을 누르면 그 기간 리캡 화면이 열리고 영상을 바로 만든다 (`RecapNotificationDelegate` → `RecapRouter`).
enum AutoRecapScheduler {
    static let identifier = "daycut.weekly-recap"
    static let periodInfoKey = "period"
    /// 알림 시각 (다음 기간 첫날 hour:00). 21시 = 오후 9시:
    /// 오늘의 컷 알림(기본 오후 8시)과 1시간 떨어지고, 일요일 밤 운동까지 지난주 컷에 다 들어간 뒤에 알린다 (1.5, 예전 10시)
    static let notifyHour = 21

    struct Plan: Equatable {
        let period: RecapPeriod
        let fireDate: Date
    }

    /// 예약 계획 (순수 함수). 막 끝난 기간을 먼저 보고, 없으면 지금 기간.
    static func plan(
        cadence: RecapCadence, recordedDays: Set<CutDay>, lastSeenKey: String?, now: Date,
        hour: Int = notifyHour, calendar: Calendar = .daycut
    ) -> Plan? {
        let current = RecapPeriod.containing(CutDay(date: now, calendar: calendar), cadence: cadence)
        for period in [current.previous, current] {
            guard period.key != lastSeenKey,
                  recordedDays.contains(where: period.contains),
                  let fire = period.notificationDate(hour: hour, calendar: calendar),
                  fire > now
            else { continue }
            return Plan(period: period, fireDate: fire)
        }
        return nil
    }

    /// 알림 글 (주기마다)
    static func content(for period: RecapPeriod) -> (title: String, body: String) {
        switch period.cadence {
        case .weekly:
            return (L10n.s("지난주 데이컷이 모였어요"), L10n.s("7일의 운동을 9:16 영상으로 이어 보세요."))
        case .biweekly:
            return (L10n.s("지난 2주 데이컷이 모였어요"), L10n.s("14일의 운동을 9:16 영상으로 이어 보세요."))
        case .monthly:
            return (L10n.s("지난달 데이컷이 모였어요"), L10n.s("한 달의 운동을 9:16 영상으로 이어 보세요."))
        }
    }

    /// 예약을 다시 맞춘다. 꺼져 있거나 권한이 없으면 지우기만 한다 (권한을 묻지 않는다).
    static func reschedule(recordedDays: Set<CutDay>, now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        guard AutoRecapSettings.isEnabled else { return }
        switch await ReminderScheduler.authorizationStatus() {
        case .authorized, .provisional, .ephemeral:
            break
        default:
            return
        }
        let calendar = Calendar.daycut
        guard let plan = plan(
            cadence: AutoRecapSettings.cadence, recordedDays: recordedDays,
            lastSeenKey: AutoRecapSettings.lastSeenPeriodKey, now: now, calendar: calendar
        ) else { return }

        let text = content(for: plan.period)
        let notification = UNMutableNotificationContent()
        notification.title = text.title
        notification.body = text.body
        notification.sound = .default
        notification.userInfo = [periodInfoKey: plan.period.key]
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: plan.fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        do {
            try await center.add(UNNotificationRequest(identifier: identifier, content: notification, trigger: trigger))
        } catch {
            print("[autoRecap] schedule \(plan.period.key) failed: \(error)")
        }
    }
}

/// 알림에서 연 리캡 기간을 홈 화면에 넘긴다
@MainActor
@Observable
final class RecapRouter {
    static let shared = RecapRouter()

    /// 열어야 할 리캡 기간 (홈이 열고 나면 nil 로 되돌린다)
    var pendingPeriod: RecapPeriod?
}

/// 알림을 눌렀을 때 · 앱이 앞에 있을 때 알림 처리. 앱 시작(`DaycutApp.init`) 때 한 번 연결한다.
final class RecapNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = RecapNotificationDelegate()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let request = response.notification.request
        if request.identifier == AutoRecapScheduler.identifier,
           let key = request.content.userInfo[AutoRecapScheduler.periodInfoKey] as? String,
           let period = RecapPeriod(key: key) {
            Task { @MainActor in RecapRouter.shared.pendingPeriod = period }
        }
        completionHandler()
    }

    /// 앱을 쓰는 중에 온 자동 리캡 알림은 배너로 보여 준다 (오늘의 컷 알림은 예전처럼 띄우지 않는다)
    func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler(notification.request.identifier == AutoRecapScheduler.identifier ? [.banner, .sound] : [])
    }
}
