import Foundation

/// 스탬프 한 종류. 글자가 날짜·누적 횟수에 따라 바뀌는 것도 있고, 그림 스티커도 있다.
///
/// `id` 는 저장 파일(JSON)에 들어가므로 바꾸지 않는다. 새 스탬프는 새 id 로 덧붙인다.
struct StampPreset: Identifiable, Hashable {
    /// 스탬프 편집 화면의 탭. rawValue 는 UI 테스트 식별자(`stamp.group.<rawValue>`)에 쓰이므로 바꾸지 않는다.
    enum Group: String, CaseIterable, Identifiable {
        /// 감성 그래픽 스티커 (픽셀 · 네온 · 배지)
        case graphic
        /// 운동 종목 스티커
        case sport
        /// 날짜 (기록하는 그날 자동)
        case dateSport
        /// 한글 텍스트
        case korean
        /// 영어 텍스트
        case english

        var id: String { rawValue }

        var title: String {
            switch self {
            case .graphic: return "스티커"
            case .sport: return "종목"
            case .dateSport: return "날짜"
            case .korean: return "한글"
            case .english: return "ENGLISH"
            }
        }

        /// 그림 스티커 묶음인지 (편집 화면에서 글자 칩 대신 그림 타일로 보여 준다)
        var isSticker: Bool { self == .graphic || self == .sport }
    }

    enum Content: Hashable {
        /// 늘 같은 글자
        case fixed(String)
        /// "이번 달 N번째"
        case monthCountKorean
        /// "day N" (N = 이번 달 몇 번째 기록)
        case dayCount
        /// "NN / DD" (이번 달 몇 번째 기록 / 오늘 날짜)
        case progress
        /// "2026.12.17 THU" + 종목 아이콘
        case dateWithSport
        /// "2026.12.17 THU" 만 (아이콘 없음)
        case dateOnly
        /// "12월 18일"
        case dateKorean
        /// "DEC 18"
        case dateEnglishShort
        /// "FRI, DEC 18"
        case dateEnglishWeekday
        /// 감성 그래픽 스티커 (벡터)
        case graphic(GraphicSticker)
        /// 운동 종목 스티커 (벡터)
        case sport(WorkoutCategory)
    }

    let id: String
    let group: Group
    let content: Content

    /// 스탬프 글자. 고정 글자는 그대로, 바뀌는 글자는 그날·그달 정보로 만든다.
    /// 그림 스티커는 그림 안에 들어가는 글자(없으면 이름)를 돌려준다 — 칩 · 접근성 이름으로 쓴다.
    func text(for context: StampContext) -> String {
        switch content {
        case .fixed(let text):
            return text
        case .monthCountKorean:
            return "이번 달 \(context.countInMonth)번째"
        case .dayCount:
            return "day \(context.countInMonth)"
        case .progress:
            return String(format: "%02d / %02d", context.countInMonth, context.day.day)
        case .dateWithSport, .dateOnly:
            return StampFormat.dateLine(context.day)
        case .dateKorean:
            return StampFormat.koreanDate(context.day)
        case .dateEnglishShort:
            return StampFormat.englishShortDate(context.day)
        case .dateEnglishWeekday:
            return StampFormat.englishWeekdayDate(context.day)
        case .graphic(let sticker):
            return sticker.label
        case .sport(let category):
            return category.englishTitle
        }
    }

    /// 화면에 보이는 이름 (그림 스티커 타일 아래 · VoiceOver)
    func displayName(for context: StampContext) -> String {
        switch content {
        case .graphic(let sticker): return sticker.title
        case .sport(let category): return category.title
        default: return text(for: context)
        }
    }

    /// 종목 아이콘을 함께 그리는지
    var showsSportIcon: Bool { content == .dateWithSport }

    /// 그림 스티커인지 (글자 스탬프가 아니라 `StickerArt` 로 그린다)
    var isSticker: Bool {
        switch content {
        case .graphic, .sport: return true
        default: return false
        }
    }
}

/// 감성 그래픽 스티커 종류. rawValue 는 프리셋 id(`gfx.<rawValue>`)에 들어가므로 바꾸지 않는다.
enum GraphicSticker: String, CaseIterable, Identifiable {
    /// 방전 배터리 1% (라임 픽셀 테두리)
    case battery
    /// 8비트 픽셀 하트
    case pixelHeart
    /// 8비트 픽셀 불꽃
    case pixelFlame
    /// 글리터 · 스파클 별
    case sparkles
    /// 반짝이 테두리 하트
    case sparkleHeart
    /// 100% 완료 게이지 배지
    case complete
    /// SOUND ON 배지
    case soundOn
    /// 땀방울 + 번개 배지
    case sweatBolt
    /// 심박수 BPM 그래픽
    case heartRate
    /// 에너지 웨이브
    case energyWave

    var id: String { rawValue }

    var title: String {
        switch self {
        case .battery: return "방전 1%"
        case .pixelHeart: return "픽셀 하트"
        case .pixelFlame: return "픽셀 불꽃"
        case .sparkles: return "반짝 별"
        case .sparkleHeart: return "반짝 하트"
        case .complete: return "100% 완료"
        case .soundOn: return "SOUND ON"
        case .sweatBolt: return "땀 · 번개"
        case .heartRate: return "심박수"
        case .energyWave: return "에너지 웨이브"
        }
    }

    /// 그림 안에 쓰는 글자 (없으면 빈 문자열이 아니라 이름)
    var label: String {
        switch self {
        case .battery: return "1%"
        case .complete: return "100%"
        case .soundOn: return "SOUND ON"
        case .heartRate: return "BPM"
        case .sparkleHeart, .pixelHeart, .pixelFlame, .sparkles, .sweatBolt, .energyWave: return title
        }
    }
}

/// 스탬프 글자를 만들 때 필요한 그날의 정보.
struct StampContext: Hashable {
    var day: CutDay
    /// 이번 달 몇 번째 기록인지 (그날 기록 포함, 1부터)
    var countInMonth: Int
    var category: WorkoutCategory?
}

extension StampPreset {
    static let graphic: [StampPreset] = GraphicSticker.allCases.map {
        StampPreset(id: "gfx.\($0.rawValue)", group: .graphic, content: .graphic($0))
    }

    static let sport: [StampPreset] = WorkoutCategory.sports.map {
        StampPreset(id: "sport.\($0.rawValue)", group: .sport, content: .sport($0))
    }

    static let dateSport: [StampPreset] = [
        StampPreset(id: "date.only", group: .dateSport, content: .dateOnly),
        StampPreset(id: "date.sport", group: .dateSport, content: .dateWithSport),
        StampPreset(id: "date.ko", group: .dateSport, content: .dateKorean),
        StampPreset(id: "date.enShort", group: .dateSport, content: .dateEnglishShort),
        StampPreset(id: "date.enWeekday", group: .dateSport, content: .dateEnglishWeekday),
    ]

    static let korean: [StampPreset] = [
        StampPreset(id: "ko.todayCut", group: .korean, content: .fixed("오늘의 컷")),
        StampPreset(id: "ko.ounwan", group: .korean, content: .fixed("오운완.")),
        StampPreset(id: "ko.oneStep", group: .korean, content: .fixed("오늘도 한 걸음")),
        StampPreset(id: "ko.archive", group: .korean, content: .fixed("꾸준함의 기록")),
        StampPreset(id: "ko.done", group: .korean, content: .fixed("오늘도 완료")),
        StampPreset(id: "ko.finished", group: .korean, content: .fixed("운동 끝")),
        StampPreset(id: "ko.sweat", group: .korean, content: .fixed("오늘의 땀")),
        StampPreset(id: "ko.monthCount", group: .korean, content: .monthCountKorean),
        StampPreset(id: "ko.didIt", group: .korean, content: .fixed("오늘도 해냈다")),
        StampPreset(id: "ko.plusOne", group: .korean, content: .fixed("꾸준함 +1")),
    ]

    static let english: [StampPreset] = [
        StampPreset(id: "en.done", group: .english, content: .fixed("done.")),
        StampPreset(id: "en.stillMoving", group: .english, content: .fixed("still moving.")),
        StampPreset(id: "en.afterSweat", group: .english, content: .fixed("after sweat.")),
        StampPreset(id: "en.noZeroDay", group: .english, content: .fixed("no zero day")),
        StampPreset(id: "en.keepGoing", group: .english, content: .fixed("keep going.")),
        StampPreset(id: "en.today", group: .english, content: .fixed("today.")),
        StampPreset(id: "en.dayCount", group: .english, content: .dayCount),
        StampPreset(id: "en.moveMore", group: .english, content: .fixed("move more.")),
        StampPreset(id: "en.progress", group: .english, content: .progress),
        StampPreset(id: "en.daycut", group: .english, content: .fixed("daycut.")),
    ]

    static let all: [StampPreset] = graphic + sport + dateSport + korean + english

    static func preset(id: String) -> StampPreset? {
        all.first { $0.id == id }
    }

    /// 탭 하나의 스탬프. 종목 탭은 그날 고른 종목 스티커를 맨 앞에 둔다.
    static func presets(in group: Group, context: StampContext) -> [StampPreset] {
        let items = all.filter { $0.group == group }
        guard group == .sport, let category = context.category,
              let index = items.firstIndex(where: { $0.content == .sport(category) })
        else { return items }
        var sorted = items
        sorted.insert(sorted.remove(at: index), at: 0)
        return sorted
    }
}

/// 컷에 저장되는 스탬프 선택 (종류 · 색 · 위치).
struct StampSelection: Codable, Hashable {
    /// 글자 색. 그림 스티커는 스티커 테두리(다이컷) 색으로 쓴다.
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

/// 날짜 글자 모양 (영문 요일 · 숫자만 써서 어느 기기 언어에서도 같게 보인다. 한글 날짜는 숫자 + 월/일).
enum StampFormat {
    private static let weekdays = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
    private static let months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

    private static func weekday(_ day: CutDay, calendar: Calendar) -> String {
        weekdays[(day.weekday(calendar: calendar) - 1 + 7) % 7]
    }

    /// "2026.12.17 THU"
    static func dateLine(_ day: CutDay, calendar: Calendar = .daycut) -> String {
        String(format: "%04d.%02d.%02d ", day.year, day.month, day.day) + weekday(day, calendar: calendar)
    }

    /// "12월 18일"
    static func koreanDate(_ day: CutDay) -> String {
        "\(day.month)월 \(day.day)일"
    }

    /// "DEC 18"
    static func englishShortDate(_ day: CutDay) -> String {
        "\(months[(day.month - 1 + 12) % 12]) \(day.day)"
    }

    /// "FRI, DEC 18"
    static func englishWeekdayDate(_ day: CutDay, calendar: Calendar = .daycut) -> String {
        "\(weekday(day, calendar: calendar)), \(englishShortDate(day))"
    }

    /// 텍스트 스탬프 위 작은 번호 "// 012"
    static func caption(countInMonth: Int) -> String {
        String(format: "// %03d", max(countInMonth, 0))
    }
}
