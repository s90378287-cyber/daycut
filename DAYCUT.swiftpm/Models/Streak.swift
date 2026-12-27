import Foundation

/// 연속 기록 (며칠째 이어서 컷을 남겼는지).
struct StreakSummary: Equatable {
    /// 지금 이어지는 연속 일수 (0 = 끊김)
    let current: Int
    /// 전체 기록에서 가장 길게 이어진 일수
    let longest: Int

    static let zero = StreakSummary(current: 0, longest: 0)
}

/// 연속 기록 계산. 하루에 한 컷이라 날짜 집합만 본다.
///
/// - 오늘 기록이 있으면 오늘부터, 없으면 어제부터 거슬러 센다 (오늘 아직 안 남겨도 어제까지의 연속은 살아 있다).
/// - 어제도 없으면 `current = 0`.
/// - 미래 날짜(시계를 돌린 경우 등)는 세지 않는다.
enum StreakCalculator {
    static func summary(days: Set<CutDay>, today: CutDay, calendar: Calendar = .daycut) -> StreakSummary {
        let past = days.filter { $0 <= today }
        guard !past.isEmpty else { return .zero }

        func previous(_ day: CutDay) -> CutDay? {
            calendar.date(byAdding: .day, value: -1, to: day.date(calendar: calendar))
                .map { CutDay(date: $0, calendar: calendar) }
        }

        var current = 0
        var cursor: CutDay? = past.contains(today) ? today : previous(today)
        while let day = cursor, past.contains(day) {
            current += 1
            cursor = previous(day)
        }

        // 가장 긴 연속: 날짜순으로 보며 바로 전날과 이어지면 늘린다
        var longest = 0
        var run = 0
        var last: CutDay?
        for day in past.sorted() {
            if let last, previous(day) == last {
                run += 1
            } else {
                run = 1
            }
            longest = max(longest, run)
            last = day
        }
        return StreakSummary(current: current, longest: max(longest, current))
    }
}
