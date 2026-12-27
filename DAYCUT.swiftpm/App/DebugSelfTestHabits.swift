import Foundation

#if DEBUG
/// 자체 점검 (DEBUG 전용) — 1.1 매일 기록 기본기: 한 줄 메모 · 연속 기록 · 오늘의 컷 알림 예약 계산.
/// 알림은 실제로 예약하지 않고 계획(`ReminderScheduler.plans`)만 확인한다 (권한을 묻지 않는다).
extension DebugSelfTest {
    static func habitChecks() -> String? {
        // MARK: 연속 기록 (경계 4개 + 미래 날짜)
        let today = CutDay(year: 2026, month: 12, day: 27)
        func days(_ list: [Int]) -> Set<CutDay> {
            Set(list.map { CutDay(year: 2026, month: 12, day: $0) })
        }
        let cases: [(String, Set<CutDay>, StreakSummary)] = [
            ("today included", days([25, 26, 27]), StreakSummary(current: 3, longest: 3)),
            ("until yesterday", days([24, 25, 26]), StreakSummary(current: 3, longest: 3)),
            ("gap in the middle", days([20, 21, 22, 23, 25, 26, 27]), StreakSummary(current: 3, longest: 4)),
            ("no records", [], StreakSummary(current: 0, longest: 0)),
            ("broken before yesterday", days([1, 2, 25]), StreakSummary(current: 0, longest: 2)),
            ("future ignored", days([26, 27, 28]), StreakSummary(current: 2, longest: 2)),
        ]
        for (name, set, expected) in cases {
            let got = StreakCalculator.summary(days: set, today: today)
            guard got == expected else { return "streak \(name): \(got.current)/\(got.longest) expected \(expected.current)/\(expected.longest)" }
        }
        // 달 · 해를 넘는 연속 (2026-12-31 → 2027-01-01)
        let newYear = Set([CutDay(year: 2026, month: 12, day: 30), CutDay(year: 2026, month: 12, day: 31), CutDay(year: 2027, month: 1, day: 1)])
        guard StreakCalculator.summary(days: newYear, today: CutDay(year: 2027, month: 1, day: 1)).current == 3 else { return "streak across new year" }

        // MARK: 한 줄 메모 (다듬기 · 80자 · 저장 형식)
        guard WorkoutCut.cleanedMemo("  하체 끝  \n") == "하체 끝",
              WorkoutCut.cleanedMemo("   ") == nil, WorkoutCut.cleanedMemo(nil) == nil,
              WorkoutCut.cleanedMemo(String(repeating: "가", count: 100))?.count == WorkoutCut.memoLimit
        else { return "memo trimming" }
        let media = #"{"kind":"photo","filePath":"2026-12/a.jpg","thumbnailPath":"2026-12/a-thumb.jpg","duration":0,"hasAudio":false,"pixelWidth":10,"pixelHeight":10}"#
        let oldCut = Data(#"{"id":"0F1E2D3C-4B5A-6978-8796-A5B4C3D2E1F0","day":"2026-12-17","media":\#(media),"stamps":[],"createdAt":"2026-12-17T01:00:00Z","updatedAt":"2026-12-17T01:00:00Z"}"#.utf8)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let old = try? decoder.decode(WorkoutCut.self, from: oldCut), old.memo == nil else { return "1.0 cut without memo should decode" }
        guard let oldData = try? encoder.encode(old), !(String(data: oldData, encoding: .utf8) ?? "").contains("memo") else {
            return "cut without memo should not write a memo key"
        }
        var withMemo = old
        withMemo.memo = "테니스 2시간"
        guard let data = try? encoder.encode(withMemo),
              let back = try? decoder.decode(WorkoutCut.self, from: data),
              back.memo == "테니스 2시간", back == withMemo
        else { return "memo round trip" }

        // MARK: 오늘의 컷 알림 예약 계획 (7일 · 컷 있는 날 · 지난 시각 건너뜀)
        let calendar = Calendar.daycut
        guard let morning = calendar.date(from: DateComponents(year: 2026, month: 12, day: 27, hour: 9, minute: 0)),
              let night = calendar.date(from: DateComponents(year: 2026, month: 12, day: 27, hour: 21, minute: 0))
        else { return "reminder dates" }
        let none = ReminderScheduler.plans(recordedDays: [], hour: 20, minute: 0, now: morning, calendar: calendar)
        guard none.count == 7, none.first?.day == today,
              none.map(\.identifier).first == "daycut.daily-reminder.2026-12-27",
              none.last?.day == CutDay(year: 2027, month: 1, day: 2)
        else { return "reminder 7 days: \(none.map(\.day.key))" }
        guard let first = none.first, calendar.component(.hour, from: first.fireDate) == 20, calendar.component(.minute, from: first.fireDate) == 0 else {
            return "reminder time"
        }
        let skipRecorded = ReminderScheduler.plans(recordedDays: days([27, 29]), hour: 20, minute: 0, now: morning, calendar: calendar)
        guard skipRecorded.count == 5, !skipRecorded.contains(where: { $0.day == today }) else { return "reminder should skip recorded days" }
        let afterTime = ReminderScheduler.plans(recordedDays: [], hour: 20, minute: 0, now: night, calendar: calendar)
        guard afterTime.count == 6, afterTime.first?.day == CutDay(year: 2026, month: 12, day: 28) else { return "reminder should skip a time already passed" }
        guard ReminderSettings.defaultHour == 20, ReminderSettings.defaultMinute == 0 else { return "reminder default time" }
        return nil
    }
}
#endif
