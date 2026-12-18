import Foundation

/// 기록한 "날" (연·월·일). 시간대가 바뀌어도 날짜가 밀리지 않도록 Date 대신 숫자로 저장한다.
/// JSON 에는 "yyyy-MM-dd" 문자열로 들어간다.
struct CutDay: Hashable, Comparable, Codable, Identifiable {
    let year: Int
    let month: Int
    let day: Int

    var id: String { key }

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    init(date: Date, calendar: Calendar = .daycut) {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year ?? 1970, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    static func today(calendar: Calendar = .daycut) -> CutDay {
        CutDay(date: Date(), calendar: calendar)
    }

    /// "2026-12-17"
    var key: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    var cutMonth: CutMonth { CutMonth(year: year, month: month) }

    /// 그날 정오 (로컬 시간). 서머타임 경계에서도 날짜가 밀리지 않게 12시로 잡는다.
    func date(calendar: Calendar = .daycut) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? Date()
    }

    /// 1 = 일요일 … 7 = 토요일
    func weekday(calendar: Calendar = .daycut) -> Int {
        calendar.component(.weekday, from: date(calendar: calendar))
    }

    static func < (lhs: CutDay, rhs: CutDay) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    init?(key: String) {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, (1...12).contains(parts[1]), (1...31).contains(parts[2]) else { return nil }
        self.init(year: parts[0], month: parts[1], day: parts[2])
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        guard let value = CutDay(key: raw) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "잘못된 날짜: \(raw)")
        }
        self = value
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(key)
    }
}

/// 한 달 (연·월). 미디어 폴더 이름 "yyyy-MM" 과 홈 캘린더에 쓴다.
struct CutMonth: Hashable, Comparable, Identifiable {
    let year: Int
    let month: Int

    var id: String { key }

    static func current(calendar: Calendar = .daycut) -> CutMonth {
        CutDay.today(calendar: calendar).cutMonth
    }

    /// "2026-12" (폴더 이름)
    var key: String { String(format: "%04d-%02d", year, month) }

    /// "2026.12" (화면 표시)
    var title: String { String(format: "%04d.%02d", year, month) }

    var firstDay: CutDay { CutDay(year: year, month: month, day: 1) }

    func numberOfDays(calendar: Calendar = .daycut) -> Int {
        calendar.range(of: .day, in: .month, for: firstDay.date(calendar: calendar))?.count ?? 30
    }

    var days: [CutDay] {
        (1...numberOfDays()).map { CutDay(year: year, month: month, day: $0) }
    }

    func adding(months: Int) -> CutMonth {
        let index = year * 12 + (month - 1) + months
        return CutMonth(year: index / 12, month: index % 12 + 1)
    }

    static func < (lhs: CutMonth, rhs: CutMonth) -> Bool {
        (lhs.year, lhs.month) < (rhs.year, rhs.month)
    }
}

extension Calendar {
    /// 앱 전체에서 쓰는 달력: 그레고리력, 일요일 시작, 기기 시간대.
    static var daycut: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 1
        calendar.timeZone = .current
        calendar.locale = Locale(identifier: "ko_KR")
        return calendar
    }
}
