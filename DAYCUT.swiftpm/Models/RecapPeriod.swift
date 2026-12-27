import Foundation

/// 자동 리캡 주기 (설정 "자동 리캡"). 저장 값(rawValue)은 바꾸지 않는다.
enum RecapCadence: String, CaseIterable, Identifiable {
    /// 매주 (월요일 ~ 일요일) — 무료
    case weekly
    /// 2주마다 (기준 월요일 2024-01-01 부터 14일씩) — `FeatureFlags.autoRecapExtendedCadence`
    case biweekly
    /// 매월 (1일 ~ 말일) — `FeatureFlags.autoRecapExtendedCadence`
    case monthly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .weekly: return L10n.s("매주")
        case .biweekly: return L10n.s("2주마다")
        case .monthly: return L10n.s("매월")
        }
    }

    /// 지금 고를 수 있는지 (무료는 매주만)
    var isUnlocked: Bool {
        self == .weekly || FeatureFlags.autoRecapExtendedCadence
    }
}

/// 리캡 기간 (시작일 ~ 끝일, 둘 다 포함). 월간 결산 · 자동 리캡이 같이 쓴다.
///
/// 순수 계산만 한다 (날짜 키 `yyyy-MM-dd` 기준, 시간대 · 일광 절약 시간과 무관). 경계는 `DebugSelfTestRecap` 이 점검한다.
/// - 매주: 월요일 시작 · 일요일 끝 (화면 달력의 일요일 시작과 다르다 — "지난주" = 지난 월~일)
/// - 2주: 2024-01-01(월) 부터 14일씩 끊는다
/// - 매월: 그달 1일 ~ 말일
struct RecapPeriod: Hashable, Identifiable {
    let cadence: RecapCadence
    let start: CutDay
    /// 끝일 (포함)
    let end: CutDay

    var id: String { key }

    /// 저장 · 알림에 쓰는 키: "weekly:2026-12-21", "biweekly:2026-12-14", "monthly:2026-12-01"
    var key: String { "\(cadence.rawValue):\(start.key)" }

    /// 2주 주기의 기준 월요일
    static let biweeklyAnchor = CutDay(year: 2024, month: 1, day: 1)

    /// 그달 전체 (월간 결산)
    init(month: CutMonth) {
        self.cadence = .monthly
        self.start = month.firstDay
        self.end = CutDay(dayNumber: month.firstDay.dayNumber + month.numberOfDays() - 1)
    }

    private init(cadence: RecapCadence, start: CutDay, end: CutDay) {
        self.cadence = cadence
        self.start = start
        self.end = end
    }

    /// 저장된 키에서 다시 만든다 (시작일이 그 주기의 시작이 아니면 nil)
    init?(key: String) {
        let parts = key.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2, let cadence = RecapCadence(rawValue: parts[0]), let day = CutDay(key: parts[1]) else { return nil }
        let period = RecapPeriod.containing(day, cadence: cadence)
        guard period.start == day else { return nil }
        self = period
    }

    /// 이 날이 든 기간
    static func containing(_ day: CutDay, cadence: RecapCadence) -> RecapPeriod {
        let number = day.dayNumber
        switch cadence {
        case .weekly:
            let start = number - day.mondayIndex
            return RecapPeriod(cadence: .weekly, start: CutDay(dayNumber: start), end: CutDay(dayNumber: start + 6))
        case .biweekly:
            let anchor = biweeklyAnchor.dayNumber
            let offset = number - anchor
            // 기준일보다 앞선 날도 내림으로 맞춘다
            let index = offset >= 0 ? offset / 14 : -((-offset + 13) / 14)
            let start = anchor + index * 14
            return RecapPeriod(cadence: .biweekly, start: CutDay(dayNumber: start), end: CutDay(dayNumber: start + 13))
        case .monthly:
            return RecapPeriod(month: day.cutMonth)
        }
    }

    /// 바로 앞 기간
    var previous: RecapPeriod { RecapPeriod.containing(CutDay(dayNumber: start.dayNumber - 1), cadence: cadence) }
    /// 바로 다음 기간
    var next: RecapPeriod { RecapPeriod.containing(CutDay(dayNumber: end.dayNumber + 1), cadence: cadence) }

    /// 기간 날 수 (7 · 14 · 28~31)
    var dayCount: Int { end.dayNumber - start.dayNumber + 1 }

    func contains(_ day: CutDay) -> Bool { start <= day && day <= end }

    /// 월간이면 그 달
    var month: CutMonth? { cadence == .monthly ? start.cutMonth : nil }

    /// 화면 · 인트로 카드 제목: 월간 "2026.12", 주간 · 2주 "12.21 – 12.27" (해가 바뀌면 "2026.12.28 – 2027.01.03")
    var title: String {
        if let month { return month.title }
        if start.year == end.year {
            return String(format: "%02d.%02d – %02d.%02d", start.month, start.day, end.month, end.day)
        }
        return String(format: "%04d.%02d.%02d – %04d.%02d.%02d", start.year, start.month, start.day, end.year, end.month, end.day)
    }

    /// 화면 맨 위 제목 (영문 고정, 기존 "MONTHLY RECAP" 과 같은 결)
    var navigationTitle: String {
        switch cadence {
        case .weekly: return "WEEKLY RECAP"
        case .biweekly: return "2-WEEK RECAP"
        case .monthly: return "MONTHLY RECAP"
        }
    }

    /// 내보낸 영상 이름: 월간 "DAYCUT-2026-12" (예전과 같음), 주간 · 2주 "DAYCUT-2026-12-21_2026-12-27"
    var fileKey: String {
        if let month { return month.key }
        return "\(start.key)_\(end.key)"
    }

    /// 기간이 끝났다고 알릴 시각: 다음 기간 첫날 hour:00 (기기 시간대)
    func notificationDate(hour: Int, calendar: Calendar = .daycut) -> Date? {
        let day = CutDay(dayNumber: end.dayNumber + 1)
        return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: hour, minute: 0))
    }
}

extension CutDay {
    /// 1970-01-01 부터 센 날 수 (그레고리력, 시간대 없음). 기간 계산 전용.
    var dayNumber: Int {
        // Howard Hinnant, days_from_civil
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let mp = (month + 9) % 12
        let doy = (153 * mp + 2) / 5 + day - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146_097 + doe - 719_468
    }

    /// `dayNumber` 의 반대
    init(dayNumber: Int) {
        let z = dayNumber + 719_468
        let era = (z >= 0 ? z : z - 146_096) / 146_097
        let doe = z - era * 146_097
        let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
        let mp = (5 * doy + 2) / 153
        let day = doy - (153 * mp + 2) / 5 + 1
        let month = mp < 10 ? mp + 3 : mp - 9
        self.init(year: yoe + era * 400 + (month <= 2 ? 1 : 0), month: month, day: day)
    }

    /// 월요일 0 … 일요일 6 (1970-01-01 은 목요일)
    var mondayIndex: Int {
        let value = (dayNumber + 3) % 7
        return value >= 0 ? value : value + 7
    }
}
