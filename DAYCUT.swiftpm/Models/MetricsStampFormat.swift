import Foundation

/// 운동 기록 스탬프(`metrics.*`, 1.3) 글자 모양. 화면 언어와 상관없이 고정 영문 대문자 (프레임 · 날짜 영문 스탬프와 같은 미니멀).
///
/// - 시간: 60분 이상 `1H 45M`(딱 떨어지면 `2H`), 60분 미만 `45 MIN`
/// - 칼로리 `668 KCAL` · 심박 `137 BPM` (스포츠 데이터 프레임의 BPM 칸과 같은 표기)
/// - 값이 없는 칸은 빠진다. 숫자가 하나도 없으면 종목 이름만, 그것도 없으면 아무것도 그리지 않는다 (가짜 숫자 없음).
enum MetricsStampFormat {
    /// 스탬프에 찍을 값 (있는 것만)
    struct Values: Equatable {
        /// 종목 이름 (`TENNIS` · `DANCE` · 기록 앱 이름)
        var name: String?
        var duration: String?
        var calories: String?
        var heartRate: String?
        /// 큰 숫자 양식(`metrics.kcal`)에 쓸 숫자 · 단위 (칼로리 → 심박 → 분 순서로 있는 것)
        var hero: (number: String, unit: String)?

        /// 시간 · 칼로리 · 심박 중 있는 것 (순서대로)
        var numbers: [String] { [duration, calories, heartRate].compactMap { $0 } }

        static func == (lhs: Values, rhs: Values) -> Bool {
            lhs.name == rhs.name && lhs.numbers == rhs.numbers
                && lhs.hero?.number == rhs.hero?.number && lhs.hero?.unit == rhs.hero?.unit
        }
    }

    /// `1H 45M` · `2H` · `45 MIN`
    static func duration(_ seconds: TimeInterval) -> String {
        let total = max(1, Int((seconds / 60).rounded()))
        guard total >= 60 else { return "\(total) MIN" }
        let hours = total / 60
        let minutes = total % 60
        return minutes == 0 ? "\(hours)H" : "\(hours)H \(minutes)M"
    }

    /// `668 KCAL`
    static func calories(_ kcal: Int) -> String { "\(kcal) KCAL" }

    /// `137 BPM`
    static func heartRate(_ bpm: Int) -> String { "\(bpm) BPM" }

    /// 컷에 불러온 값 → 스탬프 값. 그릴 것이 없으면 nil.
    /// 종목 이름은 건강에서 가져온 이름(`activityName`), 없으면(1.2 에 불러온 기록) 숫자가 있을 때만 컷의 종목 영문 이름.
    static func values(_ context: StampContext) -> Values? {
        guard let metrics = context.metrics.cleaned else { return nil }
        let name = metrics.activityName ?? (metrics.hasNumbers ? context.category?.englishTitle : nil)
        var values = Values(
            name: name,
            duration: metrics.duration.map(MetricsStampFormat.duration),
            calories: metrics.activeCalories.map(MetricsStampFormat.calories),
            heartRate: metrics.averageHeartRate.map(MetricsStampFormat.heartRate)
        )
        if let kcal = metrics.activeCalories {
            values.hero = ("\(kcal)", "KCAL")
        } else if let bpm = metrics.averageHeartRate {
            values.hero = ("\(bpm)", "BPM")
        } else if let seconds = metrics.duration {
            values.hero = ("\(max(1, Int((seconds / 60).rounded())))", "MIN")
        }
        guard values.name != nil || !values.numbers.isEmpty else { return nil }
        return values
    }

    /// 편집기 칩 자리표시 (값이 없는 컷에서 양식만 흐리게 보여 준다 — 숫자 대신 `--`)
    static let placeholder = Values(
        name: "WORKOUT", duration: "-- MIN", calories: "--- KCAL", heartRate: "--- BPM", hero: ("---", "KCAL")
    )

    /// 한 줄 글자: `TENNIS · 1H 45M · 668 KCAL · 137 BPM` (접근성 이름 · 칩 캐시 키). 그릴 것이 없으면 nil.
    static func summary(_ context: StampContext) -> String? {
        guard let values = values(context) else { return nil }
        return ([values.name].compactMap { $0 } + values.numbers).joined(separator: " · ")
    }
}
