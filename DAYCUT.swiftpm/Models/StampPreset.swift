import Foundation

/// 스탬프 한 종류. 글자가 날짜·누적 횟수에 따라 바뀌는 것도 있다.
///
/// `id` 는 저장 파일(JSON)에 들어가므로 바꾸지 않는다.
struct StampPreset: Identifiable, Hashable {
    enum Group: String, CaseIterable, Identifiable {
        /// 한글 기본 · 누적
        case korean
        /// 영어 미니멀
        case english
        /// 날짜 · 종목 레이아웃
        case dateSport

        var id: String { rawValue }

        var title: String {
            switch self {
            case .korean: return "한글"
            case .english: return "ENGLISH"
            case .dateSport: return "날짜 · 종목"
            }
        }
    }

    enum Content: Hashable {
        /// 늘 같은 글자
        case fixed(String)
        /// "이번 달 N번째"
        case monthCountKorean
        /// "DAY N" (N = 이번 달 몇 번째 기록)
        case dayCount
        /// "NN / DD" (이번 달 몇 번째 기록 / 오늘 날짜)
        case progress
        /// "2026.12.17 THU" + 종목 아이콘
        case dateWithSport
        /// "2026.12.17 THU" 만 (아이콘 없음)
        case dateOnly
    }

    let id: String
    let group: Group
    let content: Content

    /// 스탬프 글자. 고정 글자는 그대로, 바뀌는 글자는 그날·그달 정보로 만든다.
    func text(for context: StampContext) -> String {
        switch content {
        case .fixed(let text):
            return text
        case .monthCountKorean:
            return "이번 달 \(context.countInMonth)번째"
        case .dayCount:
            return "DAY \(context.countInMonth)"
        case .progress:
            return String(format: "%02d / %02d", context.countInMonth, context.day.day)
        case .dateWithSport, .dateOnly:
            return StampFormat.dateLine(context.day)
        }
    }

    /// 종목 아이콘을 함께 그리는지
    var showsSportIcon: Bool { content == .dateWithSport }
}

/// 스탬프 글자를 만들 때 필요한 그날의 정보.
struct StampContext: Hashable {
    var day: CutDay
    /// 이번 달 몇 번째 기록인지 (그날 기록 포함, 1부터)
    var countInMonth: Int
    var category: WorkoutCategory?
}

extension StampPreset {
    static let korean: [StampPreset] = [
        StampPreset(id: "ko.done", group: .korean, content: .fixed("오늘도 완료")),
        StampPreset(id: "ko.ounwan", group: .korean, content: .fixed("오운완")),
        StampPreset(id: "ko.finished", group: .korean, content: .fixed("운동 끝")),
        StampPreset(id: "ko.sweat", group: .korean, content: .fixed("오늘의 땀")),
        StampPreset(id: "ko.monthCount", group: .korean, content: .monthCountKorean),
        StampPreset(id: "ko.didIt", group: .korean, content: .fixed("오늘도 해냈다")),
        StampPreset(id: "ko.plusOne", group: .korean, content: .fixed("꾸준함 +1")),
    ]

    static let english: [StampPreset] = [
        StampPreset(id: "en.done", group: .english, content: .fixed("DONE.")),
        StampPreset(id: "en.today", group: .english, content: .fixed("TODAY")),
        StampPreset(id: "en.dayCount", group: .english, content: .dayCount),
        StampPreset(id: "en.moveMore", group: .english, content: .fixed("MOVE MORE.")),
        StampPreset(id: "en.noZeroDay", group: .english, content: .fixed("NO ZERO DAY")),
        StampPreset(id: "en.progress", group: .english, content: .progress),
        StampPreset(id: "en.daycut", group: .english, content: .fixed("DAYCUT.")),
    ]

    static let dateSport: [StampPreset] = [
        StampPreset(id: "date.only", group: .dateSport, content: .dateOnly),
        StampPreset(id: "date.sport", group: .dateSport, content: .dateWithSport),
    ]

    static let all: [StampPreset] = korean + english + dateSport

    static func preset(id: String) -> StampPreset? {
        all.first { $0.id == id }
    }
}

/// 컷에 저장되는 스탬프 선택 (종류 · 색 · 위치).
struct StampSelection: Codable, Hashable {
    enum Tone: String, Codable, CaseIterable, Identifiable {
        case white
        case black
        var id: String { rawValue }
    }

    enum Position: String, Codable, CaseIterable, Identifiable {
        case topLeading
        case topTrailing
        case bottomLeading
        case bottomTrailing
        var id: String { rawValue }
    }

    var presetID: String
    var tone: Tone
    var position: Position

    static let `default` = StampSelection(presetID: "en.done", tone: .white, position: .bottomLeading)
}

/// 날짜 글자 모양 (영문 요일 · 숫자만 써서 어느 기기 언어에서도 같게 보인다).
enum StampFormat {
    private static let weekdays = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]

    /// "2026.12.17 THU"
    static func dateLine(_ day: CutDay, calendar: Calendar = .daycut) -> String {
        let weekday = weekdays[(day.weekday(calendar: calendar) - 1 + 7) % 7]
        return String(format: "%04d.%02d.%02d ", day.year, day.month, day.day) + weekday
    }
}
