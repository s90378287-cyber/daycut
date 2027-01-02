import Foundation
import UIKit

#if DEBUG
/// 자체 점검 (DEBUG 전용) — 1.3 자동 리캡: 기간 계산(주간 · 2주 · 매월 경계, 해 넘김 · 윤년) · 키 · 알림 계획
/// (같은 기간 중복 알림 방지 · 마지막으로 본 기간) · 잠긴 주기 · 알림 글 ko/en · 기간 인트로 카드 글자 넘침 ·
/// 1.4 인트로 카드(대표 컷 배경 · 요약 한 줄).
/// 실제 알림 예약 · 권한 요청은 하지 않는다.
extension DebugSelfTest {
    static func recapPeriodChecks() -> String? {
        func day(_ y: Int, _ m: Int, _ d: Int) -> CutDay { CutDay(year: y, month: m, day: d) }

        // MARK: 날 번호 (시간대 없는 계산)
        guard day(1970, 1, 1).dayNumber == 0, day(2000, 3, 1).dayNumber - day(2000, 2, 28).dayNumber == 2,
              day(2100, 3, 1).dayNumber - day(2100, 2, 28).dayNumber == 1
        else { return "day number basics" }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul") ?? .current
        calendar.firstWeekday = 1
        var walker = day(2023, 12, 1)
        for _ in 0..<800 {
            let number = walker.dayNumber
            guard CutDay(dayNumber: number) == walker else { return "day number round trip \(walker.key)" }
            // 월요일 0 … 일요일 6 이 달력 요일(1 = 일요일)과 맞는다
            guard walker.mondayIndex == (walker.weekday(calendar: calendar) + 5) % 7 else { return "monday index \(walker.key)" }
            let next = CutDay(dayNumber: number + 1)
            guard let expected = calendar.date(byAdding: .day, value: 1, to: walker.date(calendar: calendar)),
                  CutDay(date: expected, calendar: calendar) == next
            else { return "day number next \(walker.key)" }
            walker = next
        }

        // MARK: 매주 (월~일)
        func weekly(_ d: CutDay) -> RecapPeriod { RecapPeriod.containing(d, cadence: .weekly) }
        let week = weekly(day(2026, 12, 27))   // 일요일
        guard week.start == day(2026, 12, 21), week.end == day(2026, 12, 27), week.dayCount == 7,
              weekly(day(2026, 12, 21)) == week, weekly(day(2026, 12, 24)) == week,
              week.title == "12.21 – 12.27", week.key == "weekly:2026-12-21"
        else { return "weekly basic \(week.start.key)~\(week.end.key)" }
        let newYearWeek = weekly(day(2027, 1, 1))
        guard newYearWeek.start == day(2026, 12, 28), newYearWeek.end == day(2027, 1, 3),
              newYearWeek.title == "2026.12.28 – 2027.01.03", newYearWeek == week.next, newYearWeek.previous == week
        else { return "weekly year boundary \(newYearWeek.title)" }
        let leapWeek = weekly(day(2028, 2, 29))
        guard leapWeek.start == day(2028, 2, 28), leapWeek.end == day(2028, 3, 5) else { return "weekly leap" }

        // MARK: 2주 (2024-01-01 월요일 기준 14일씩)
        func biweekly(_ d: CutDay) -> RecapPeriod { RecapPeriod.containing(d, cadence: .biweekly) }
        let firstBlock = biweekly(day(2024, 1, 1))
        guard firstBlock.start == day(2024, 1, 1), firstBlock.end == day(2024, 1, 14), firstBlock.dayCount == 14,
              biweekly(day(2024, 1, 14)) == firstBlock, biweekly(day(2024, 1, 15)).start == day(2024, 1, 15),
              biweekly(day(2023, 12, 31)).start == day(2023, 12, 18), biweekly(day(2023, 12, 18)).end == day(2023, 12, 31)
        else { return "biweekly anchor" }
        let block = biweekly(day(2026, 12, 27))
        guard block.start.mondayIndex == 0, block.end.mondayIndex == 6, block.contains(day(2026, 12, 27)),
              (block.start.dayNumber - RecapPeriod.biweeklyAnchor.dayNumber) % 14 == 0,
              block.next.start.dayNumber == block.end.dayNumber + 1, block.next.previous == block
        else { return "biweekly 2026 \(block.start.key)" }

        // MARK: 매월
        func monthly(_ d: CutDay) -> RecapPeriod { RecapPeriod.containing(d, cadence: .monthly) }
        guard monthly(day(2028, 2, 10)).end == day(2028, 2, 29), monthly(day(2026, 2, 10)).end == day(2026, 2, 28),
              monthly(day(2026, 12, 31)).end == day(2026, 12, 31), monthly(day(2027, 1, 1)).previous == monthly(day(2026, 12, 5)),
              monthly(day(2026, 12, 5)).dayCount == 31
        else { return "monthly boundaries" }
        // 월간 결산(예전 화면)과 같은 제목 · 파일 이름
        let december = RecapPeriod(month: CutMonth(year: 2026, month: 12))
        guard december == monthly(day(2026, 12, 17)), december.title == "2026.12", december.fileKey == "2026-12",
              december.navigationTitle == "MONTHLY RECAP", december.month == CutMonth(year: 2026, month: 12),
              week.fileKey == "2026-12-21_2026-12-27", week.month == nil
        else { return "monthly period vs month" }

        // MARK: 키
        for period in [week, newYearWeek, firstBlock, block, december] where RecapPeriod(key: period.key) != period {
            return "key round trip \(period.key)"
        }
        guard RecapPeriod(key: "weekly:2026-12-22") == nil, RecapPeriod(key: "monthly:2026-12-02") == nil,
              RecapPeriod(key: "yearly:2026-01-01") == nil, RecapPeriod(key: "oops") == nil, RecapPeriod(key: "") == nil
        else { return "bad keys should not parse" }

        // MARK: 알릴 시각 = 다음 기간 첫날 21:00 (기기 시간대, 1.5 — 매주면 월요일 오후 9시, 오늘의 컷 알림 20:00 과 1시간 간격)
        func at(_ d: CutDay, _ hour: Int, _ minute: Int = 0) -> Date {
            calendar.date(from: DateComponents(year: d.year, month: d.month, day: d.day, hour: hour, minute: minute)) ?? Date()
        }
        guard AutoRecapScheduler.notifyHour == 21, AutoRecapScheduler.notifyHour != ReminderSettings.defaultHour else {
            return "auto recap hour \(AutoRecapScheduler.notifyHour)"
        }
        guard week.notificationDate(hour: 21, calendar: calendar) == at(day(2026, 12, 28), 21),
              december.notificationDate(hour: 21, calendar: calendar) == at(day(2027, 1, 1), 21)
        else { return "notification date" }

        // MARK: 알림 계획 · 같은 기간 중복 방지
        func plan(_ days: [CutDay], lastSeen: String?, now: Date, cadence: RecapCadence = .weekly) -> AutoRecapScheduler.Plan? {
            AutoRecapScheduler.plan(
                cadence: cadence, recordedDays: Set(days), lastSeenKey: lastSeen, now: now, calendar: calendar
            )
        }
        // 이번 주에 컷이 있으면 다음 주 월요일 21:00 에 이번 주를 알린다 (기본 시각 그대로)
        let midWeek = at(day(2026, 12, 23), 12)
        guard plan([day(2026, 12, 22)], lastSeen: nil, now: midWeek) == AutoRecapScheduler.Plan(period: week, fireDate: at(day(2026, 12, 28), 21)) else {
            return "plan current week"
        }
        // 다시 맞춰도 같은 계획 (식별자 하나라 바꿔 넣기만 한다)
        guard plan([day(2026, 12, 22)], lastSeen: nil, now: at(day(2026, 12, 26), 22)) == plan([day(2026, 12, 22)], lastSeen: nil, now: midWeek),
              AutoRecapScheduler.identifier == "daycut.weekly-recap"
        else { return "plan should be stable" }
        // 컷이 없는 기간은 알리지 않는다
        guard plan([], lastSeen: nil, now: midWeek) == nil, plan([day(2026, 12, 14)], lastSeen: nil, now: midWeek) == nil else {
            return "no cuts → no plan"
        }
        // 이미 본 기간은 알리지 않는다
        guard plan([day(2026, 12, 22)], lastSeen: week.key, now: midWeek) == nil else { return "seen period should not notify" }
        // 다음 주 월요일 20:59 (알릴 시각 전): 막 끝난 주를 그대로 알린다
        let mondayEarly = at(day(2026, 12, 28), 20, 59)
        guard plan([day(2026, 12, 22)], lastSeen: nil, now: mondayEarly)?.period == week else { return "previous week before fire time" }
        // 월요일 21:00 이 지나면 지난주는 다시 알리지 않는다 (이미 알렸다) → 이번 주 컷이 없으면 계획 없음
        let mondayLate = at(day(2026, 12, 28), 21, 1)
        guard plan([day(2026, 12, 22)], lastSeen: nil, now: mondayLate) == nil else { return "passed period should not notify twice" }
        // 이번 주에도 컷이 있으면 이번 주(다음 월요일)를 알린다
        guard plan([day(2026, 12, 22), day(2026, 12, 28)], lastSeen: nil, now: mondayLate)?.period == newYearWeek,
              plan([day(2026, 12, 22), day(2026, 12, 28)], lastSeen: week.key, now: mondayEarly)?.period == newYearWeek
        else { return "next period plan" }
        // 매월: 12월 31일 밤 → 1월 1일 21:00 에 12월을 알린다
        guard plan([day(2026, 12, 3)], lastSeen: nil, now: at(day(2026, 12, 31), 23), cadence: .monthly)
                == AutoRecapScheduler.Plan(period: december, fireDate: at(day(2027, 1, 1), 21))
        else { return "monthly plan" }

        // MARK: 마지막으로 본 기간 (더 예전 기간을 열어도 최근 것을 덮지 않는다)
        guard AutoRecapSettings.updatedLastSeen(current: nil, seen: week) == week.key,
              AutoRecapSettings.updatedLastSeen(current: week.key, seen: newYearWeek) == newYearWeek.key,
              AutoRecapSettings.updatedLastSeen(current: newYearWeek.key, seen: week) == newYearWeek.key,
              AutoRecapSettings.updatedLastSeen(current: week.key, seen: week) == week.key,
              AutoRecapSettings.updatedLastSeen(current: december.key, seen: week) == week.key,
              AutoRecapSettings.updatedLastSeen(current: "oops", seen: week) == week.key
        else { return "last seen update" }

        // MARK: 잠긴 주기 (무료는 매주만)
        guard RecapCadence.weekly.isUnlocked, AutoRecapSettings.effectiveCadence(raw: nil) == .weekly,
              AutoRecapSettings.effectiveCadence(raw: "garbage") == .weekly
        else { return "cadence default" }
        if !FeatureFlags.autoRecapExtendedCadence {
            guard !RecapCadence.biweekly.isUnlocked, !RecapCadence.monthly.isUnlocked,
                  AutoRecapSettings.effectiveCadence(raw: "biweekly") == .weekly,
                  AutoRecapSettings.effectiveCadence(raw: "monthly") == .weekly
            else { return "locked cadence should fall back to weekly" }
        }

        // MARK: 알림 글 ko / en
        let saved = L10n.overrideLanguage
        defer { L10n.overrideLanguage = saved }
        L10n.overrideLanguage = "ko"
        let ko = AutoRecapScheduler.content(for: week)
        guard ko.title == "지난주 데이컷이 모였어요", ko.body == "7일의 운동을 9:16 영상으로 이어 보세요." else { return "notification ko" }
        L10n.overrideLanguage = "en"
        for period in [week, block, december] {
            let en = AutoRecapScheduler.content(for: period)
            guard !en.title.isEmpty, !en.body.isEmpty,
                  en.title.range(of: "\\p{Hangul}", options: .regularExpression) == nil,
                  en.body.range(of: "\\p{Hangul}", options: .regularExpression) == nil
            else { return "notification en \(period.cadence.rawValue): \(en.title)" }
        }

        // MARK: 기간 인트로 카드: 긴 제목도 오른쪽 여백(96px) 안에 들어온다
        let card = StoryRenderer.titleCard(title: newYearWeek.title, cutCount: 7)
        guard let pixels = SelfTestPixels(card), pixels.width == 1080, pixels.height == 1920 else { return "period title card size" }
        let titleTop = Int(1920 * 0.42)
        for y in stride(from: titleTop, to: titleTop + 220, by: 4) {
            for x in stride(from: 1080 - 90, to: 1080, by: 3) where pixels.pixel(x, y).r > 120 {
                return "period title overflows at \(x),\(y)"
            }
        }
        // 제목은 그려져 있다 (왼쪽 여백 뒤에 흰 글자)
        var hasTitleInk = false
        for y in stride(from: titleTop, to: titleTop + 220, by: 4) where !hasTitleInk {
            for x in stride(from: 96, to: 600, by: 3) where pixels.pixel(x, y).r > 200 {
                hasTitleInk = true
                break
            }
        }
        guard hasTitleInk else { return "period title not drawn" }

        // MARK: 1.4 인트로 카드: 대표 컷 배경(흐림 + 딤) · 요약 한 줄
        if let failure = introCardChecks() { return failure }
        return nil
    }

    /// 인트로 요약(가장 많이 남긴 종목 · 불러온 운동 시간 합, 없으면 nil) · 사진 배경 카드 · 사진 없는 카드는 예전 어두운 바탕
    private static func introCardChecks() -> String? {
        func item(_ d: Int, _ category: WorkoutCategory?, minutes: Double? = nil) -> StoryExporter.RecapItem {
            let cutDay = CutDay(year: 2027, month: 1, day: d)
            var metrics = WorkoutMetrics.empty
            metrics.duration = minutes.map { $0 * 60 }
            return StoryExporter.RecapItem(
                day: cutDay, kind: .photo, fileURL: URL(fileURLWithPath: "/dev/null"), duration: 0,
                context: StampContext(day: cutDay, countInMonth: d, category: category, metrics: metrics)
            )
        }
        let mixed = [item(1, .tennis), item(2, .gym, minutes: 60), item(3, .gym, minutes: 20), item(4, nil)]
        guard StoryExporter.introSummary(mixed) == "GYM · TOTAL 1H 20M" else {
            return "intro summary \(StoryExporter.introSummary(mixed) ?? "nil")"
        }
        // 같은 수면 먼저 남긴 종목, 운동 시간이 없으면 종목만
        guard StoryExporter.introSummary([item(1, .tennis), item(2, .gym)]) == "TENNIS" else { return "intro summary tie" }
        // 종목 · 운동 시간이 하나도 없으면 요약 없음 (가짜 숫자 없음)
        guard StoryExporter.introSummary([item(1, nil), item(2, .other)]) == nil, StoryExporter.introSummary([]) == nil else {
            return "intro summary without data"
        }
        // 썸네일을 못 읽으면 배경 없음
        guard StoryExporter.introCover(mixed) == nil else { return "intro cover from missing file" }

        // 사진 없는 카드: 예전처럼 어두운 바탕 (모서리)
        let plain = StoryRenderer.titleCard(title: "2027.01", cutCount: 12)
        guard let plainPixels = SelfTestPixels(plain), plainPixels.pixel(20, 20).r < 30 else { return "plain intro background" }
        // 사진 배경 카드: 밝은 점검용 그림이 흐리게 · 어둡게 비친다 (완전 검정도, 원래 밝기도 아니다) + 제목 · 컷 수는 그대로
        let cover = introSampleCover()
        let card = StoryRenderer.titleCard(title: "2027.01", cutCount: 12, cover: cover, summary: "GYM · TOTAL 8H 20M")
        guard let pixels = SelfTestPixels(card), pixels.width == 1080, pixels.height == 1920 else { return "cover intro size" }
        let corner = pixels.pixel(20, 20)
        guard corner.r > 40, corner.r < 190 else { return "cover intro background not dimmed photo: \(corner)" }
        let titleTop = Int(1920 * 0.42)
        var hasTitle = false
        for y in stride(from: titleTop, to: titleTop + 200, by: 4) where !hasTitle {
            for x in stride(from: 96, to: 600, by: 3) where pixels.pixel(x, y).r > 230 && pixels.pixel(x, y).b > 230 {
                hasTitle = true
                break
            }
        }
        guard hasTitle else { return "cover intro title not drawn" }
        exportIntroPreview(card)
        return nil
    }

    /// 점검용 배경 그림 (사용자 기록 아님): 밝은 하늘색 → 주황 그라데이션 + 흰 원
    private static func introSampleCover() -> UIImage {
        let size = CGSize(width: 270, height: 360)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            let colors = [UIColor(red: 0.55, green: 0.78, blue: 0.95, alpha: 1).cgColor, UIColor(red: 0.98, green: 0.62, blue: 0.35, alpha: 1).cgColor]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0, 1]) {
                ctx.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
            UIColor.white.setFill()
            UIBezierPath(ovalIn: CGRect(x: 80, y: 90, width: 110, height: 110)).fill()
        }
    }

    /// recap-intro.png: 사진 배경 인트로 카드 (screenshots 브랜치에서 눈으로 확인, CI 가 DAYCUT_EXPORT_DIR 를 줄 때만)
    private static func exportIntroPreview(_ card: UIImage) {
        guard let dir = ProcessInfo.processInfo.environment["DAYCUT_EXPORT_DIR"], !dir.isEmpty else { return }
        let url = URL(fileURLWithPath: dir).appendingPathComponent("recap-intro.png")
        do {
            try card.pngData()?.write(to: url)
            print("[selftest] exported \(url.lastPathComponent)")
        } catch {
            print("[selftest] export recap-intro failed: \(error)")
        }
    }
}
#endif
