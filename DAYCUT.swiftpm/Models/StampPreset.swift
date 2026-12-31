import Foundation

/// 스탬프(스티커) 한 종류. 글자가 날짜 · 누적 횟수에 따라 바뀌는 것도 있다.
///
/// `id` 는 저장 파일(JSON)에 들어가므로 바꾸지 않는다. 편집기 목록에서 뺀 스탬프도
/// 예전 기록이 계속 그려지도록 `all` 에는 남겨 두고 `listed = false` 로만 숨긴다.
struct StampPreset: Identifiable, Hashable {
    /// 묶음 = 편집기 탭: 스티커(그래픽) · 종목 · 날짜 · 운동 기록 · 메모 · 한글 · ENGLISH
    ///
    /// rawValue 는 화면 식별자(stamp.group.<rawValue>)에 쓰이므로 바꾸지 않는다.
    enum Group: String, CaseIterable, Identifiable {
        /// 그래픽 스티커 (픽셀 · 네온 · 배지)
        case sticker
        /// 운동 종목 스티커
        case sport
        /// 날짜 (`date.only` · `date.sport` · 한글 · 영문 날짜 스티커)
        case dateSport
        /// 운동 기록 (Apple 건강에서 불러온 시간 · 칼로리 · 심박 · 종목, 1.3 `metrics.*`)
        case metrics
        /// 한 줄 메모 (컷에 적은 메모를 사진 위에, 1.3 `memo.*`)
        case memo
        /// 한글 문구
        case korean
        /// 영어 미니멀 문구
        case english
        /// 프레임 (화면 전체 템플릿). 탭이 아니라 편집기 맨 위 프레임 줄에 따로 보인다.
        case frame

        var id: String { rawValue }

        /// 편집기 탭 (프레임은 탭이 아니다)
        static var tabs: [Group] { allCases.filter { $0 != .frame } }

        var title: String {
            switch self {
            case .sticker: return L10n.s("스티커")
            case .sport: return L10n.s("종목")
            case .dateSport: return L10n.s("날짜")
            case .metrics: return L10n.s("운동 기록")
            case .memo: return L10n.s("메모")
            case .korean: return L10n.s("한글")
            case .english: return "ENGLISH"
            case .frame: return L10n.s("프레임")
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
        /// 두들 스티커 (기분 · 효과 · 데코 라이브러리)
        case doodle(DoodleSticker)
        /// 운동 종목 두들 스티커 (종목 대표 아이템 · 장비 · 소품)
        case sport(SportDoodle)
        /// 화면 전체 프레임 (에디토리얼 · 스포츠 데이터 · 레트로 필름)
        case frame(StampFrame)
        /// 운동 기록 (Apple 건강 값을 그릴 때 읽는다, 1.3)
        case metrics(MetricsStampStyle)
        /// 한 줄 메모 (컷 메모를 그릴 때 읽는다, 1.3)
        case memo(MemoStampStyle)
    }

    let id: String
    let group: Group
    let content: Content
    /// 편집기 목록에 보이는지 (false 여도 예전 기록은 그대로 그린다)
    var listed = true
    /// 글자 스탬프 글꼴 · 캡션 (스티커는 쓰지 않는다)
    var typeface: Typeface = .spaced
    var caption: Caption = .number
    /// Pro(인앱 결제) 전용인지. 지금은 화면 · 접근성에 표시하지 않고 누구나 미리보고 고를 수 있다 (나중 Pro 잠금 때 쓴다).
    /// 실제 잠금(StoreKit)은 다음 단계에서 `FeatureFlags.proStampLock` 과 함께 연결한다.
    var isPro = false

    /// 직접 쓴 문구로 본문을 바꿀 수 있는 스탬프인지 (한글 · ENGLISH 탭 글자 스탬프)
    var allowsCustomText: Bool { group == .korean || group == .english }

    /// 스탬프 본문 글자. 한글 · ENGLISH 스탬프에 직접 쓴 문구가 있으면 그 문구 (캔버스 · 내보내기 모두 같은 글자).
    func text(for context: StampContext, custom: String?) -> String {
        if allowsCustomText, let custom = StampSelection.cleanedCustomText(custom) { return custom }
        return text(for: context)
    }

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
        case .doodle(let sticker):
            return sticker.title
        case .sport(let doodle):
            return doodle.title
        case .frame(let frame):
            return frame.title
        case .metrics(let style):
            // 값이 있으면 찍히는 글자 그대로, 없으면 양식 이름 (캔버스 · 칩 접근성 이름)
            return MetricsStampFormat.summary(context) ?? style.title
        case .memo(let style):
            // 메모가 있으면 그 메모, 없으면 양식 이름 (캔버스 · 칩 접근성 이름)
            return WorkoutCut.cleanedMemo(context.memo) ?? style.title
        }
    }

    /// 운동 기록 스탬프면 그 양식
    var metricsStyle: MetricsStampStyle? {
        if case .metrics(let style) = content { return style }
        return nil
    }

    /// 메모 스탬프면 그 양식
    var memoStyle: MemoStampStyle? {
        if case .memo(let style) = content { return style }
        return nil
    }

    /// 프레임 스탬프면 그 종류
    var frame: StampFrame? {
        if case .frame(let frame) = content { return frame }
        return nil
    }

    /// 기존 그래픽 스티커 (다이컷 · 컬러 아이콘)
    var isGraphic: Bool {
        if case .graphic = content { return true }
        return false
    }

    /// 스티커 탭 묶음 (기분 · 효과 · 데코). 스티커 탭이 아니면 nil.
    var shelf: StickerShelf? {
        switch content {
        case .graphic(let sticker): return sticker.shelf
        case .doodle(let sticker): return sticker.shelf
        default: return nil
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
        case .graphic, .doodle, .sport, .dateKorean, .dateEnglishShort, .dateEnglishLong: return true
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
        case .battery: return L10n.s("방전 1%")
        case .pixelHeart: return L10n.s("픽셀 하트")
        case .pixelFire: return L10n.s("픽셀 불꽃")
        case .sparkle: return L10n.s("스파클")
        case .sparkleHeart: return L10n.s("반짝 하트")
        case .complete: return L10n.s("100% 완료")
        case .soundOn: return "SOUND ON"
        case .sweatBolt: return L10n.s("땀 · 번개")
        case .heartRate: return L10n.s("BPM 웨이브")
        case .shock: return L10n.s("충격")
        case .thumbsUp: return L10n.s("엄지척")
        case .love: return L10n.s("사랑")
        case .sad: return L10n.s("슬픔")
        case .laugh: return L10n.s("웃음")
        case .burning: return L10n.s("불타오름")
        case .proud: return L10n.s("뿌듯")
        }
    }
}

/// 스탬프 글자를 만들 때 필요한 그날의 정보.
struct StampContext: Hashable {
    var day: CutDay
    /// 이번 달 몇 번째 기록인지 (그날 기록 포함, 1부터)
    var countInMonth: Int
    var category: WorkoutCategory?
    /// 기록한 시각 (프레임 스탬프 메타 · 데이터). 모르면 nil → 그 칸은 빠진다
    var time: Date? = nil
    /// 운동 데이터 (프레임 스탬프 데이터 행). 컷에 Apple 건강 값을 불러왔을 때만 채워진다
    var metrics: WorkoutMetrics = .empty
    /// 운동 기록 스탬프(`metrics.*`)에 그릴 값이 없을 때 (1.3). 내보내기 · 상세 · 영상은 `.none`(아무것도 그리지 않는다).
    var metricsHint: MetricsStampHint = .none
    /// 한 줄 메모 (메모 스탬프 `memo.*`, 1.3). 컷 · 편집 중인 메모를 `WorkoutCut.cleanedMemo` 로 정리한 값, 없으면 nil
    var memo: String? = nil
    /// 메모 스탬프에 그릴 메모가 없을 때 (운동 기록과 같은 규칙: 내보내기 · 상세 · 영상은 `.none` → 아무것도 그리지 않는다)
    var memoHint: MetricsStampHint = .none
}

/// 한 줄 메모 스탬프 양식 (rawValue 는 프리셋 id `memo.<rawValue>` 에 들어가므로 바꾸지 않는다)
enum MemoStampStyle: String, CaseIterable, Hashable {
    /// 깔끔한 글자 (가운데 정렬, 길면 자동 줄바꿈)
    case plain
    /// 반투명 둥근 바탕 위 글자 (어떤 사진에서도 잘 읽힌다)
    case label
    /// 왼쪽 세로 바 + 글자 (감성 인용)
    case quote

    /// 편집기 칩 이름표 (화면 언어)
    var title: String {
        switch self {
        case .plain: return L10n.s("기본")
        case .label: return L10n.s("라벨")
        case .quote: return L10n.s("인용")
        }
    }
}

/// 운동 기록 스탬프 양식 (rawValue 는 프리셋 id `metrics.<rawValue>` 에 들어가므로 바꾸지 않는다)
enum MetricsStampStyle: String, CaseIterable, Hashable {
    /// 한 줄: `TENNIS  1H 45M · 668 KCAL · 137 BPM`
    case line
    /// 두 줄: 큰 `1H 45M` / 작은 `668 KCAL · 137 BPM`
    case stack
    /// 큰 숫자: `668` + `KCAL` / 작은 `TENNIS · 1H 45M`
    case kcal
    /// 종목 헤더 + 선 + 수치 한 줄
    case sport

    /// 편집기 칩 이름표 (화면 언어)
    var title: String {
        switch self {
        case .line: return L10n.s("한 줄")
        case .stack: return L10n.s("두 줄")
        case .kcal: return L10n.s("칼로리")
        case .sport: return L10n.s("종목")
        }
    }
}

/// 운동 기록 스탬프에 그릴 값이 없을 때 무엇을 보여 줄지 (값이 있으면 언제나 실제 값만 그린다)
enum MetricsStampHint: Hashable {
    /// 아무것도 그리지 않는다 (9:16 카드 · 영상 · 상세 미리보기)
    case none
    /// 편집기 칩: 같은 양식을 흐린 자리표시(`--`)로
    case sample
    /// 편집기 캔버스: 아주 흐린 안내 문구 한 줄 ("Apple 건강에서 운동을 불러오면 표시돼요")
    case guide
}

extension StampPreset {
    /// 스티커 탭: 기존 그래픽 스티커(`st.battery` …) + 두들 라이브러리(`st.smile` …). 편집기는 묶음(기분 · 효과 · 데코)별로 보여 준다.
    /// 숨긴 두들(`st.bangs` · `st.questions`)은 `listed = false` — 예전 컷은 그대로 그린다.
    static let stickers: [StampPreset] = GraphicSticker.allCases.map {
        StampPreset(id: "st.\($0.rawValue)", group: .sticker, content: .graphic($0))
    } + DoodleSticker.allCases.map {
        StampPreset(id: "st.\($0.rawValue)", group: .sticker, content: .doodle($0), listed: $0.isListed)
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

    /// 프레임 (화면 전체 템플릿, 한 컷에 하나). id = `frame.<종류>`
    static let frames: [StampPreset] = StampFrame.allCases.map {
        StampPreset(id: $0.presetID, group: .frame, content: .frame($0), isPro: $0.isPro)
    }

    /// 운동 기록 탭 (1.3): Apple 건강에서 불러온 값을 자유 스탬프로. id = `metrics.<양식>` (저장되므로 바꾸지 않는다)
    static let metrics: [StampPreset] = MetricsStampStyle.allCases.map {
        StampPreset(id: "metrics.\($0.rawValue)", group: .metrics, content: .metrics($0))
    }

    /// 메모 탭 (1.3): 컷의 한 줄 메모를 자유 스탬프로. id = `memo.<양식>` (저장되므로 바꾸지 않는다).
    /// 메모를 써도 저절로 붙지 않는다 — 사용자가 이 탭에서 골라 붙일 때만.
    static let memoStamps: [StampPreset] = MemoStampStyle.allCases.map {
        StampPreset(id: "memo.\($0.rawValue)", group: .memo, content: .memo($0))
    }

    static let all: [StampPreset] = stickers + sports + dateSport + metrics + memoStamps + korean + english + frames

    static func preset(id: String) -> StampPreset? {
        all.first { $0.id == id }
    }

    /// 편집기 탭에 보이는 스탬프. 숨긴 스탬프라도 지금 고른 것이면 보여 준다.
    /// 상단 고정(`pinned`, 고정한 순서)한 스탬프를 맨 앞에 두고,
    /// 종목 탭은 그다음 이 기록의 종목 스티커(대표 아이템 먼저, 그다음 장비 · 소품)를 둔다.
    static func listed(
        in group: StampPreset.Group, selectedID: String?, category: WorkoutCategory?, pinned: [String] = []
    ) -> [StampPreset] {
        var presets = all.filter { $0.group == group && ($0.listed || $0.id == selectedID) }
        if group == .sport, let category {
            func doodle(_ preset: StampPreset) -> SportDoodle? {
                if case .sport(let doodle) = preset.content { return doodle }
                return nil
            }
            let mine = presets.filter { doodle($0)?.category == category }
            let lead = mine.filter { doodle($0)?.isRepresentative == true } + mine.filter { doodle($0)?.isRepresentative != true }
            presets = lead + presets.filter { doodle($0)?.category != category }
        }
        let top = pinned.compactMap { id in presets.first { $0.id == id } }
        return top + presets.filter { !pinned.contains($0.id) }
    }
}

/// 컷에 붙인 스탬프 하나 (종류 · 색 · 위치 · 크기 · 회전 · 직접 쓴 문구). 한 컷에 여러 개를 붙일 수 있다.
///
/// 저장 파일(JSON)에 들어간다. 예전 파일에는 `presetID` · `tone` · `position` 만 있다 →
/// 나머지는 기본값으로 읽는다 (`x` · `y` 가 없으면 `position` 모서리에 그린다).
/// 색: `tone`(white · black) 은 그대로 두고, 그 밖의 색은 `color`("#RRGGBB")에 넣는다.
/// 이때 `tone` 은 그 색과 가까운 밝기(밝으면 white)로 맞춰 두어, `color` 를 모르는 예전 앱도 비슷하게 그린다.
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
    /// 화이트 · 블랙 밖의 색 ("#RRGGBB"). nil 이면 `tone` 색.
    var color: String?
    /// 한글 · ENGLISH 스탬프에 직접 쓴 문구. nil(또는 빈 글자)이면 스탬프 기본 문구.
    var customText: String?

    /// 직접 쓴 문구 최대 글자 수
    static let customTextLimit = 20

    init(
        id: UUID = UUID(),
        presetID: String,
        tone: Tone,
        position: Position,
        x: Double? = nil,
        y: Double? = nil,
        scale: Double = 1,
        rotation: Double = 0,
        color: String? = nil,
        customText: String? = nil
    ) {
        self.id = id
        self.presetID = presetID
        self.tone = tone
        self.position = position
        self.x = x
        self.y = y
        self.scale = scale
        self.rotation = rotation
        self.color = color.flatMap { StampInk(hex: $0)?.hex }
        self.customText = customText
    }

    private enum CodingKeys: String, CodingKey {
        case id, presetID, tone, position, x, y, scale, rotation, color, customText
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
        // 모르는 형식의 색 · 문구는 버리고 기본(tone 색 · 기본 문구)으로 읽는다
        color = (try? container.decodeIfPresent(String.self, forKey: .color)).flatMap { $0 }.flatMap { StampInk(hex: $0)?.hex }
        customText = (try? container.decodeIfPresent(String.self, forKey: .customText)).flatMap { $0 }
    }

    /// 스탬프 색. `color` 가 있으면 그 색, 없으면 `tone`(화이트 · 블랙).
    /// 화이트 · 블랙으로 바꾸면 `color` 를 비우고 `tone` 만 남긴다 (예전 파일과 같은 모양).
    var ink: StampInk {
        get { color.flatMap { StampInk(hex: $0) } ?? StampInk(tone) }
        set {
            if newValue == StampInk(.white) {
                tone = .white
                color = nil
            } else if newValue == StampInk(.black) {
                tone = .black
                color = nil
            } else {
                tone = newValue.nearestTone
                color = newValue.hex
            }
        }
    }

    /// 직접 쓴 문구를 한 줄 · 앞뒤 공백 없이 · 최대 글자 수까지로 다듬는다. 남는 글자가 없으면 nil.
    static func cleanedCustomText(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let oneLine = raw.components(separatedBy: .newlines).joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !oneLine.isEmpty else { return nil }
        return String(oneLine.prefix(customTextLimit))
    }

    /// 자유 위치(x · y)가 정해져 있는지
    var hasFreePosition: Bool { x != nil && y != nil }

    static let `default` = StampSelection(presetID: "en.done", tone: .white, position: .bottomLeading)

    /// 왼쪽 아래 작은 날짜(`date.only`) 1개 (부를 때마다 새 id). 1.1 까지 새 컷에 미리 올려 두던 스탬프로,
    /// 1.2 부터 새 컷은 스탬프 없이 시작한다 (`StampEditorSeed.newCut`). 자체 점검의 카드 · 영상 그림 확인에만 쓴다.
    static var newCutDefaults: [StampSelection] {
        [StampSelection(presetID: "date.only", tone: .white, position: .bottomLeading)]
    }

    /// 편집기에서 스탬프를 새로 붙일 때의 선택 (새 id). 색(직접 고른 색 포함) · 모서리는 지금 고른 스탬프를 따른다.
    /// 직접 쓴 문구는 따라가지 않는다 (새 스탬프는 기본 문구로 시작).
    /// 색: 종목 두들 스티커는 어두운 사진 위에서 바로 보이게 화이트 선으로 시작한다
    /// (다른 스탬프 · 없음에서 종목 스티커로 넘어올 때). 종목 스티커끼리 바꿀 때와 그 밖의 스탬프는 지금 색을 유지한다.
    static func selecting(_ preset: StampPreset, from current: StampSelection?) -> StampSelection {
        let wasSport = current.flatMap { StampPreset.preset(id: $0.presetID) }?.group == .sport
        var stamp = StampSelection(presetID: preset.id, tone: StampSelection.default.tone, position: current?.position ?? StampSelection.default.position)
        if preset.group == .sport && !wasSport {
            stamp.ink = StampInk(.white)
        } else if let current {
            stamp.ink = current.ink
        }
        return stamp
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

/// 스탬프 색 (8비트 RGB). 화이트 · 블랙은 예전 `Tone` 색과 같다.
struct StampInk: Hashable {
    var red: UInt8
    var green: UInt8
    var blue: UInt8

    init(red: UInt8, green: UInt8, blue: UInt8) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// 0~1 실수 RGB (색 고르기 화면에서 받은 색)
    init(unitRed red: Double, green: Double, blue: Double) {
        func byte(_ value: Double) -> UInt8 {
            guard value.isFinite else { return 0 }
            return UInt8((min(max(value, 0), 1) * 255).rounded())
        }
        self.init(red: byte(red), green: byte(green), blue: byte(blue))
    }

    init(_ tone: StampSelection.Tone) {
        switch tone {
        case .white: self.init(red: 255, green: 255, blue: 255)
        case .black: self.init(red: 10, green: 10, blue: 10)
        }
    }

    /// "#RRGGBB" · "RRGGBB" (대소문자 무관). 그 밖의 형식이면 nil.
    init?(hex: String) {
        var digits = hex.trimmingCharacters(in: .whitespaces)
        if digits.hasPrefix("#") { digits.removeFirst() }
        guard digits.count == 6, digits.allSatisfy(\.isHexDigit), let value = UInt32(digits, radix: 16) else { return nil }
        self.init(red: UInt8((value >> 16) & 0xFF), green: UInt8((value >> 8) & 0xFF), blue: UInt8(value & 0xFF))
    }

    /// "#RRGGBB" (대문자)
    var hex: String { String(format: "#%02X%02X%02X", red, green, blue) }

    /// 상대 휘도 (sRGB, 0~1)
    var luminance: Double {
        func linear(_ byte: UInt8) -> Double {
            let c = Double(byte) / 255
            return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// 밝은 색인지 (밝으면 둘레 그림자를 어둡게, 알약 · 달력 위 글자를 검게)
    var isLight: Bool { luminance >= 0.3 }

    /// 예전 앱이 읽는 `tone` (밝으면 white)
    var nearestTone: StampSelection.Tone { isLight ? .white : .black }
}

/// 스탬프 색 고르기 칩 (화이트 · 블랙 + 포인트 색 6개). rawValue 는 화면 식별자에 쓰인다.
/// 화이트 · 블랙 칩의 식별자는 예전 그대로 `stamp.tone.white` · `stamp.tone.black`.
enum StampColorPreset: String, CaseIterable, Identifiable {
    case white
    case black
    case lime
    case coral
    case sky
    case yellow
    case orange
    case lavender

    var id: String { rawValue }

    var title: String {
        switch self {
        case .white: return L10n.s("화이트")
        case .black: return L10n.s("블랙")
        case .lime: return L10n.s("네온 라임")
        case .coral: return L10n.s("코랄 핑크")
        case .sky: return L10n.s("스카이 블루")
        case .yellow: return L10n.s("웜 옐로")
        case .orange: return L10n.s("오렌지")
        case .lavender: return L10n.s("라벤더")
        }
    }

    var ink: StampInk {
        switch self {
        case .white: return StampInk(.white)
        case .black: return StampInk(.black)
        case .lime: return StampInk(red: 200, green: 255, blue: 61)
        case .coral: return StampInk(red: 255, green: 111, blue: 145)
        case .sky: return StampInk(red: 91, green: 200, blue: 255)
        case .yellow: return StampInk(red: 255, green: 210, blue: 63)
        case .orange: return StampInk(red: 255, green: 138, blue: 31)
        case .lavender: return StampInk(red: 183, green: 156, blue: 255)
        }
    }

    /// 화면 식별자
    var accessibilityID: String {
        switch self {
        case .white, .black: return "stamp.tone.\(rawValue)"
        default: return "stamp.color.\(rawValue)"
        }
    }

    /// 이 색과 같은 칩 (직접 고른 색이면 nil)
    static func matching(_ ink: StampInk) -> StampColorPreset? {
        allCases.first { $0.ink == ink }
    }
}

/// 편집기 탭 상단 고정(즐겨찾기) 스탬프 id 목록. 기기에 저장한다 (UserDefaults 문자열 하나, 컷 파일과 무관).
/// 저장 형식: 고정한 순서대로 id 를 줄바꿈으로 잇는다 (최근에 고정한 것이 앞).
enum StampPins {
    static let storageKey = "stamp.pinnedPresetIDs"

    static func ids(from raw: String) -> [String] {
        var seen = Set<String>()
        return raw.split(separator: "\n").map(String.init).filter { !$0.isEmpty && seen.insert($0).inserted }
    }

    static func raw(from ids: [String]) -> String {
        ids.joined(separator: "\n")
    }

    /// 고정 ↔ 해제. 새로 고정하면 맨 앞에 넣는다.
    static func toggling(_ id: String, in raw: String) -> String {
        var list = ids(from: raw)
        if let index = list.firstIndex(of: id) {
            list.remove(at: index)
        } else {
            list.insert(id, at: 0)
        }
        return self.raw(from: list)
    }
}
