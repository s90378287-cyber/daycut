import Foundation

/// 스탬프(스티커) 한 종류. 글자가 날짜 · 누적 횟수에 따라 바뀌는 것도 있다.
///
/// `id` 는 저장 파일(JSON)에 들어가므로 바꾸지 않는다. 편집기 목록에서 뺀 스탬프도
/// 예전 기록이 계속 그려지도록 `all` 에는 남겨 두고 `listed = false` 로만 숨긴다.
struct StampPreset: Identifiable, Hashable {
    /// 묶음 = 편집기 탭: 스티커(그래픽) · 종목 · 날짜 · 한글 · ENGLISH
    ///
    /// rawValue 는 화면 식별자(stamp.group.<rawValue>)에 쓰이므로 바꾸지 않는다.
    enum Group: String, CaseIterable, Identifiable {
        /// 그래픽 스티커 (픽셀 · 네온 · 배지)
        case sticker
        /// 운동 종목 스티커
        case sport
        /// 날짜 (`date.only` · `date.sport` · 한글 · 영문 날짜 스티커)
        case dateSport
        /// 한글 문구
        case korean
        /// 영어 미니멀 문구
        case english

        var id: String { rawValue }

        var title: String {
            switch self {
            case .sticker: return "스티커"
            case .sport: return "종목"
            case .dateSport: return "날짜"
            case .korean: return "한글"
            case .english: return "ENGLISH"
            }
        }
    }

    /// 글자 스탬프의 본문 글꼴 (잡지 캡션 · 미니멀 룩북 느낌)
    enum Typeface: Hashable {
        /// 얇은 산세리프 + 넓은 자간 (`d o n e`)
        case spaced
        /// 얇은 이탤릭 (한글은 기울임 글꼴이 없어 얇은 글꼴로 그린다)
        case italic
        /// 모노스페이스
        case mono
    }

    /// 글자 스탬프 위에 붙는 작은 캡션
    enum Caption: Hashable {
        /// `// 012` (이번 달 몇 번째 기록)
        case number
        /// `today's cut`
        case todayCut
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
        /// "12월 17일" 한글 날짜 스티커
        case dateKorean
        /// "DEC 17" 영문 날짜 스티커
        case dateEnglishShort
        /// "THU, DEC 17" 영문 날짜 스티커
        case dateEnglishLong
        /// 그래픽 스티커
        case graphic(GraphicSticker)
        /// 운동 종목 두들 스티커 (종목 대표 아이템 · 장비 · 소품)
        case sport(SportDoodle)
    }

    let id: String
    let group: Group
    let content: Content
    /// 편집기 목록에 보이는지 (false 여도 예전 기록은 그대로 그린다)
    var listed = true
    /// 글자 스탬프 글꼴 · 캡션 (스티커는 쓰지 않는다)
    var typeface: Typeface = .spaced
    var caption: Caption = .number

    /// 스탬프에 들어가는 글자 (그래픽 · 종목 스티커는 이름)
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
        case .dateEnglishLong:
            return StampFormat.englishLongDate(context.day)
        case .graphic(let sticker):
            return sticker.title
        case .sport(let doodle):
            return doodle.title
        }
    }

    /// 기분 스티커인지 (충격 · 엄지척 · 사랑 · 슬픔 …)
    var isMood: Bool {
        if case .graphic(let sticker) = content { return sticker.isMood }
        return false
    }

    /// 종목 아이콘을 함께 그리는지 (날짜 + 종목)
    var showsSportIcon: Bool { content == .dateWithSport }

    /// 글자 대신 그림으로 그리는 스티커인지 (그래픽 · 종목 · 한글/영문 날짜)
    var isSticker: Bool {
        switch content {
        case .graphic, .sport, .dateKorean, .dateEnglishShort, .dateEnglishLong: return true
        default: return false
        }
    }

    /// 글자 스탬프 캡션 글자 (`// 012`, `today's cut`)
    func captionText(for context: StampContext) -> String {
        switch caption {
        case .number: return String(format: "// %03d", context.countInMonth)
        case .todayCut: return "today's cut"
        }
    }
}

/// 그래픽 스티커 종류 (그림은 `StickerArtwork` 가 벡터로 그린다)
enum GraphicSticker: String, CaseIterable, Identifiable {
    /// 방전 배터리 1% (픽셀 · 라임 테두리)
    case battery
    /// 픽셀 하트
    case pixelHeart
    /// 픽셀 불꽃
    case pixelFire
    /// 글리터 · 스파클 별
    case sparkle
    /// 반짝이 테두리 하트
    case sparkleHeart
    /// 100% 완료 게이지 배지
    case complete
    /// SOUND ON 배지
    case soundOn
    /// 땀방울 + 번개 배지
    case sweatBolt
    /// 심박수(BPM) · 에너지 웨이브
    case heartRate
    // 기분 (미니 이모티콘) — 스티커 탭의 "기분" 묶음
    /// 충격
    case shock
    /// 엄지척
    case thumbsUp
    /// 사랑 (하트 눈)
    case love
    /// 슬픔 (눈물)
    case sad
    /// 웃음
    case laugh
    /// 불타오름
    case burning
    /// 뿌듯
    case proud

    var id: String { rawValue }

    /// 기분 스티커인지 (편집기 스티커 탭에서 따로 묶어 맨 위에 보여 준다)
    var isMood: Bool {
        switch self {
        case .shock, .thumbsUp, .love, .sad, .laugh, .burning, .proud: return true
        default: return false
        }
    }

    var title: String {
        switch self {
        case .battery: return "방전 1%"
        case .pixelHeart: return "픽셀 하트"
        case .pixelFire: return "픽셀 불꽃"
        case .sparkle: return "스파클"
        case .sparkleHeart: return "반짝 하트"
        case .complete: return "100% 완료"
        case .soundOn: return "SOUND ON"
        case .sweatBolt: return "땀 · 번개"
        case .heartRate: return "BPM 웨이브"
        case .shock: return "충격"
        case .thumbsUp: return "엄지척"
        case .love: return "사랑"
        case .sad: return "슬픔"
        case .laugh: return "웃음"
        case .burning: return "불타오름"
        case .proud: return "뿌듯"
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
    static let stickers: [StampPreset] = GraphicSticker.allCases.map {
        StampPreset(id: "st.\($0.rawValue)", group: .sticker, content: .graphic($0))
    }

    /// 종목 두들 스티커: 종목 대표 아이템(`sp.<종목>`) + 장비 · 소품 아이템(`sp.tennis.ball` …)
    static let sports: [StampPreset] = SportDoodle.allCases.map {
        StampPreset(id: $0.presetID, group: .sport, content: .sport($0))
    }

    static let korean: [StampPreset] = [
        StampPreset(id: "ko.todayCut", group: .korean, content: .fixed("오늘의 컷"), caption: .number),
        StampPreset(id: "ko.ounwan", group: .korean, content: .fixed("오운완"), caption: .todayCut),
        StampPreset(id: "ko.oneStep", group: .korean, content: .fixed("오늘도 한 걸음"), caption: .number),
        StampPreset(id: "ko.record", group: .korean, content: .fixed("꾸준함의 기록"), caption: .todayCut),
        StampPreset(id: "ko.monthCount", group: .korean, content: .monthCountKorean, typeface: .mono, caption: .todayCut),
        // 아래는 편집기 목록에서 뺀 문구 (예전 기록 표시용)
        StampPreset(id: "ko.done", group: .korean, content: .fixed("오늘도 완료"), listed: false),
        StampPreset(id: "ko.finished", group: .korean, content: .fixed("운동 끝"), listed: false),
        StampPreset(id: "ko.sweat", group: .korean, content: .fixed("오늘의 땀"), listed: false),
        StampPreset(id: "ko.didIt", group: .korean, content: .fixed("오늘도 해냈다"), listed: false),
        StampPreset(id: "ko.plusOne", group: .korean, content: .fixed("꾸준함 +1"), listed: false),
    ]

    static let english: [StampPreset] = [
        StampPreset(id: "en.done", group: .english, content: .fixed("done"), typeface: .spaced, caption: .number),
        StampPreset(id: "en.stillMoving", group: .english, content: .fixed("still moving"), typeface: .italic, caption: .todayCut),
        StampPreset(id: "en.afterSweat", group: .english, content: .fixed("after sweat"), typeface: .spaced, caption: .number),
        StampPreset(id: "en.noZeroDay", group: .english, content: .fixed("no zero day"), typeface: .mono, caption: .todayCut),
        StampPreset(id: "en.keepGoing", group: .english, content: .fixed("keep going"), typeface: .italic, caption: .number),
        StampPreset(id: "en.dayCount", group: .english, content: .dayCount, typeface: .mono, caption: .todayCut),
        StampPreset(id: "en.progress", group: .english, content: .progress, typeface: .mono, caption: .todayCut),
        // 아래는 편집기 목록에서 뺀 문구 (예전 기록 표시용)
        StampPreset(id: "en.today", group: .english, content: .fixed("today"), listed: false),
        StampPreset(id: "en.moveMore", group: .english, content: .fixed("move more"), listed: false, typeface: .italic),
        StampPreset(id: "en.daycut", group: .english, content: .fixed("daycut"), listed: false),
    ]

    /// 날짜 탭: 인스타 감성 날짜 스티커(한글 · 영문)를 앞에, 글자 날짜(날짜만 · 날짜 + 종목)를 뒤에
    static let dateSport: [StampPreset] = [
        StampPreset(id: "date.korean", group: .dateSport, content: .dateKorean),
        StampPreset(id: "date.enShort", group: .dateSport, content: .dateEnglishShort),
        StampPreset(id: "date.enLong", group: .dateSport, content: .dateEnglishLong),
        StampPreset(id: "date.only", group: .dateSport, content: .dateOnly),
        StampPreset(id: "date.sport", group: .dateSport, content: .dateWithSport),
    ]

    static let all: [StampPreset] = stickers + sports + dateSport + korean + english

    static func preset(id: String) -> StampPreset? {
        all.first { $0.id == id }
    }

    /// 편집기 탭에 보이는 스탬프. 숨긴 스탬프라도 지금 고른 것이면 보여 준다.
    /// 종목 탭은 이 기록의 종목 스티커(대표 아이템 먼저, 그다음 장비 · 소품)를 맨 앞에 둔다.
    static func listed(in group: StampPreset.Group, selectedID: String?, category: WorkoutCategory?) -> [StampPreset] {
        let presets = all.filter { $0.group == group && ($0.listed || $0.id == selectedID) }
        guard group == .sport, let category else { return presets }
        func doodle(_ preset: StampPreset) -> SportDoodle? {
            if case .sport(let doodle) = preset.content { return doodle }
            return nil
        }
        let mine = presets.filter { doodle($0)?.category == category }
        let lead = mine.filter { doodle($0)?.isRepresentative == true } + mine.filter { doodle($0)?.isRepresentative != true }
        return lead + presets.filter { doodle($0)?.category != category }
    }
}

/// 컷에 붙인 스탬프 하나 (종류 · 색 · 위치 · 크기 · 회전). 한 컷에 여러 개를 붙일 수 있다.
///
/// 저장 파일(JSON)에 들어간다. 예전 파일에는 `presetID` · `tone` · `position` 만 있다 →
/// 나머지는 기본값으로 읽는다 (`x` · `y` 가 없으면 `position` 모서리에 그린다).
struct StampSelection: Codable, Hashable, Identifiable {
    enum Tone: String, Codable, CaseIterable, Identifiable {
        case white
        case black
        var id: String { rawValue }
    }

    /// 네 모서리 (빠른 위치). 글자 스탬프 줄 정렬(왼쪽 · 오른쪽)의 기준도 된다.
    enum Position: String, Codable, CaseIterable, Identifiable {
        case topLeading
        case topTrailing
        case bottomLeading
        case bottomTrailing
        var id: String { rawValue }

        var isLeading: Bool { self == .topLeading || self == .bottomLeading }
        var isTop: Bool { self == .topLeading || self == .topTrailing }
    }

    /// 크기 배율 범위 (두 손가락 핀치)
    static let scaleRange: ClosedRange<Double> = 0.3...4

    var id: UUID
    var presetID: String
    var tone: Tone
    /// 모서리 위치 · 글자 줄 정렬. `x` · `y` 가 있으면 자리는 `x` · `y` 를 따른다.
    var position: Position
    /// 스탬프 중심의 가로 위치 (9:16 이미지 영역 기준 0.0~1.0). nil 이면 `position` 모서리.
    var x: Double?
    /// 스탬프 중심의 세로 위치 (0.0 = 위, 1.0 = 아래). nil 이면 `position` 모서리.
    var y: Double?
    /// 크기 배율 (1 = 기본 크기)
    var scale: Double
    /// 회전 (라디안, 화면에서 시계 방향이 +)
    var rotation: Double

    init(
        id: UUID = UUID(),
        presetID: String,
        tone: Tone,
        position: Position,
        x: Double? = nil,
        y: Double? = nil,
        scale: Double = 1,
        rotation: Double = 0
    ) {
        self.id = id
        self.presetID = presetID
        self.tone = tone
        self.position = position
        self.x = x
        self.y = y
        self.scale = scale
        self.rotation = rotation
    }

    private enum CodingKeys: String, CodingKey {
        case id, presetID, tone, position, x, y, scale, rotation
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        presetID = try container.decode(String.self, forKey: .presetID)
        tone = (try? container.decodeIfPresent(Tone.self, forKey: .tone)) ?? .white
        position = (try? container.decodeIfPresent(Position.self, forKey: .position)) ?? .bottomLeading
        x = try container.decodeIfPresent(Double.self, forKey: .x)
        y = try container.decodeIfPresent(Double.self, forKey: .y)
        let rawScale = try container.decodeIfPresent(Double.self, forKey: .scale) ?? 1
        scale = rawScale.isFinite ? min(max(rawScale, Self.scaleRange.lowerBound), Self.scaleRange.upperBound) : 1
        let rawRotation = try container.decodeIfPresent(Double.self, forKey: .rotation) ?? 0
        rotation = rawRotation.isFinite ? rawRotation : 0
    }

    /// 자유 위치(x · y)가 정해져 있는지
    var hasFreePosition: Bool { x != nil && y != nil }

    static let `default` = StampSelection(presetID: "en.done", tone: .white, position: .bottomLeading)

    /// 새 컷 편집을 시작할 때 미리 올려 두는 스탬프: 왼쪽 아래 작은 날짜(`date.only`) 1개 (부를 때마다 새 id).
    /// 일반 스탬프와 똑같이 옮기고 · 키우고 · 돌리고 · 다른 날짜 스티커로 바꾸고 · 지울 수 있다.
    /// 저장한 컷을 다시 편집할 때는 쓰지 않는다 (저장된 스탬프 목록 그대로).
    static var newCutDefaults: [StampSelection] {
        [StampSelection(presetID: "date.only", tone: .white, position: .bottomLeading)]
    }

    /// 편집기에서 스탬프를 새로 붙일 때의 선택 (새 id). 색 · 모서리는 지금 고른 스탬프를 따른다.
    /// 색: 종목 두들 스티커는 어두운 사진 위에서 바로 보이게 화이트 선으로 시작한다
    /// (다른 스탬프 · 없음에서 종목 스티커로 넘어올 때). 종목 스티커끼리 바꿀 때와 그 밖의 스탬프는 지금 색을 유지한다.
    static func selecting(_ preset: StampPreset, from current: StampSelection?) -> StampSelection {
        let wasSport = current.flatMap { StampPreset.preset(id: $0.presetID) }?.group == .sport
        let tone: Tone = preset.group == .sport && !wasSport ? .white : (current?.tone ?? StampSelection.default.tone)
        return StampSelection(presetID: preset.id, tone: tone, position: current?.position ?? StampSelection.default.position)
    }
}

/// 날짜 글자 모양 (영문 요일 · 숫자만 써서 어느 기기 언어에서도 같게 보인다).
enum StampFormat {
    private static let weekdays = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
    private static let months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

    private static func weekday(_ day: CutDay, calendar: Calendar) -> String {
        weekdays[(day.weekday(calendar: calendar) - 1 + 7) % 7]
    }

    private static func month(_ day: CutDay) -> String {
        months[min(max(day.month, 1), 12) - 1]
    }

    /// "DEC 17"
    static func englishShortDate(_ day: CutDay) -> String {
        "\(month(day)) \(day.day)"
    }

    /// "THU, DEC 17"
    static func englishLongDate(_ day: CutDay, calendar: Calendar = .daycut) -> String {
        "\(weekday(day, calendar: calendar)), \(month(day)) \(day.day)"
    }

    /// "2026.12.17" (글자 스탬프 아래 작은 날짜)
    static func dotDate(_ day: CutDay) -> String {
        String(format: "%04d.%02d.%02d", day.year, day.month, day.day)
    }

    /// "12월 17일"
    static func koreanDate(_ day: CutDay) -> String {
        "\(day.month)월 \(day.day)일"
    }

    /// "2026.12.17 THU"
    static func dateLine(_ day: CutDay, calendar: Calendar = .daycut) -> String {
        dotDate(day) + " " + weekday(day, calendar: calendar)
    }
}
