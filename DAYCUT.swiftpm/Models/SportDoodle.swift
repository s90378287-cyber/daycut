import Foundation

/// 종목 스티커: 운동 소품 · 장비 손그림 두들 (한 가지 색 펜선, 사람 · 인물 그림 없음). 프리셋 id 는 `sp.<rawValue>`.
///
/// 종목마다 대표 아이템(rawValue = `WorkoutCategory` rawValue, 예: `sp.tennis`)이 하나 있고,
/// 장비 · 소품 아이템(`sp.tennis.ball` …)이 그 뒤에 붙는다.
/// rawValue 는 저장된 컷의 스탬프 id 이므로 바꾸지 않는다. 새 아이템은 아무 곳에나 덧붙여도 된다 (순서 = 편집기 순서).
/// 그림은 `SportStickerShapes` (tools/sport-stickers 에서 자동 생성) — case 이름이 같아야 한다.
enum SportDoodle: String, CaseIterable, Identifiable {
    // 테니스 · 라켓 스포츠
    case tennis
    case tennisRacket = "tennis.racket"
    case tennisBall = "tennis.ball"
    case tennisCourt = "tennis.court"
    case badminton
    case badmintonShuttlecock = "badminton.shuttlecock"
    case tableTennis
    case tableTennisCrossed = "tableTennis.crossed"
    // 러닝 · 헬스
    case running
    case runningStopwatch = "running.stopwatch"
    case runningCap = "running.cap"
    case runningFinish = "running.finish"
    case gym
    case gymDumbbells = "gym.dumbbells"
    case gymHexDumbbell = "gym.hexDumbbell"
    case gymKettlebell = "gym.kettlebell"
    case gymProtein = "gym.protein"
    case gymShaker = "gym.shaker"
    case gymBag = "gym.bag"
    case gymStringBag = "gym.stringBag"
    case gymJumpRope = "gym.jumpRope"
    case gymGloves = "gym.gloves"
    // 필라테스 · 요가
    case pilates
    case pilatesMat = "pilates.mat"
    case pilatesBall = "pilates.ball"
    case pilatesBosu = "pilates.bosu"
    case yoga
    case yogaBreath = "yoga.breath"
    // 수영 · 아웃도어
    case swimming
    case swimmingSnorkel = "swimming.snorkel"
    case swimmingWaves = "swimming.waves"
    case hiking
    case cycling
    case cyclingHelmet = "cycling.helmet"
    case cyclingIndoor = "cycling.indoor"
    // 구기 · 기타
    case soccer
    case soccerWhistle = "soccer.whistle"
    case boxing
    case boxingBag = "boxing.bag"
    case basketball = "basketball.ball"
    case basketballHoop = "basketball.hoop"
    case basketballCourt = "basketball.court"
    case baseball = "baseball.batBall"
    case volleyball = "volleyball.ball"
    case golf = "golf.club"
    case golfFlag = "golf.flag"
    case golfTee = "golf.tee"
    // 공통 운동 소품
    case fitBottle = "fit.bottle"
    case fitHeartbeat = "fit.heartbeat"
    case fitTrophy = "fit.trophy"
    case fitMedal = "fit.medal"
    case fitRibbon = "fit.ribbon"
    case fitMegaphone = "fit.megaphone"
    case fitScoreboard = "fit.scoreboard"
    case fitTank = "fit.tank"
    case fitShorts = "fit.shorts"
    case fitWatch = "fit.watch"
    case fitHeadphones = "fit.headphones"
    case fitScale = "fit.scale"
    case fitTape = "fit.tape"
    case fitStep = "fit.step"
    case fitChecklist = "fit.checklist"
    case fitBanana = "fit.banana"
    case fitApple = "fit.apple"
    // 새 종목 대표 아이템 (발레 · 피클볼 · 걷기 · 홈트 · 클라이밍 · 크로스핏 · 하이록스).
    // 골프 · 농구는 위의 `golf.club` · `basketball.ball` 이 대표 아이템이다.
    case ballet
    case pickleball
    case walking
    case homeWorkout
    case climbing
    case climbingChalk = "climbing.chalk"
    case climbingHolds = "climbing.holds"
    case crossfit
    case hyrox
    case other

    var id: String { rawValue }

    /// 스탬프 프리셋 id
    var presetID: String { "sp.\(rawValue)" }

    /// 종목의 대표 아이템. 대부분 `sp.<종목>` 이고, 골프 · 농구는 먼저 있던 두들(`sp.golf.club` · `sp.basketball.ball`)을 쓴다.
    static func representative(of category: WorkoutCategory) -> SportDoodle {
        switch category {
        case .golf: return .golf
        case .basketball: return .basketball
        default: return SportDoodle(rawValue: category.rawValue) ?? .other
        }
    }

    /// 대표 아이템인지
    var isRepresentative: Bool { Self.representative(of: category) == self }

    /// 어느 종목 기록에서 앞에 보여 줄지 (rawValue 앞부분 = 종목 rawValue). 야구 · 공통 소품은 '기타'
    var category: WorkoutCategory {
        let head = rawValue.split(separator: ".").first.map(String.init) ?? rawValue
        return WorkoutCategory(rawValue: head) ?? .other
    }

    /// 편집기 타일 아래 이름 · 접근성 이름
    var title: String {
        if let category = WorkoutCategory(rawValue: rawValue) { return category.title }
        switch self {
        case .tennisRacket: return L10n.s("테니스 라켓")
        case .tennisBall: return L10n.s("테니스공")
        case .tennisCourt: return L10n.s("테니스 네트")
        case .badmintonShuttlecock: return L10n.s("셔틀콕")
        case .tableTennisCrossed: return L10n.s("탁구 라켓")
        case .runningStopwatch: return L10n.s("스톱워치")
        case .runningCap: return L10n.s("러닝 캡")
        case .runningFinish: return L10n.s("피니시")
        case .gymDumbbells: return L10n.s("덤벨")
        case .gymKettlebell: return L10n.s("케틀벨")
        case .gymShaker: return L10n.s("셰이커")
        case .gymBag: return L10n.s("운동 가방")
        case .gymJumpRope: return L10n.s("줄넘기")
        case .pilatesMat: return L10n.s("매트")
        case .pilatesBall: return L10n.s("짐볼")
        case .yogaBreath: return L10n.s("호흡")
        case .swimmingSnorkel: return L10n.s("스노클")
        case .swimmingWaves: return L10n.s("물결")
        case .cyclingHelmet: return L10n.s("헬멧")
        case .soccerWhistle: return L10n.s("호각")
        case .boxingBag: return L10n.s("샌드백")
        case .basketball: return L10n.s("농구공")
        case .basketballHoop: return L10n.s("농구 골대")
        case .baseball: return L10n.s("야구")
        case .golf: return L10n.s("골프")
        case .golfFlag: return L10n.s("골프 깃발")
        case .fitBottle: return L10n.s("물통")
        case .fitHeartbeat: return L10n.s("심박")
        case .fitTrophy: return L10n.s("트로피")
        case .fitMedal: return L10n.s("메달")
        case .gymHexDumbbell: return L10n.s("육각 덤벨")
        case .gymProtein: return L10n.s("프로틴")
        case .gymStringBag: return L10n.s("스트링백")
        case .gymGloves: return L10n.s("트레이닝 장갑")
        case .pilatesBosu: return L10n.s("보수볼")
        case .cyclingIndoor: return L10n.s("실내 사이클")
        case .basketballCourt: return L10n.s("농구 코트")
        case .volleyball: return L10n.s("배구공")
        case .golfTee: return L10n.s("골프 티")
        case .fitRibbon: return L10n.s("1등 리본")
        case .fitMegaphone: return L10n.s("확성기")
        case .fitScoreboard: return L10n.s("점수판")
        case .fitTank: return L10n.s("민소매")
        case .fitShorts: return L10n.s("쇼츠")
        case .fitWatch: return L10n.s("스마트워치")
        case .fitHeadphones: return L10n.s("헤드폰")
        case .fitScale: return L10n.s("체중계")
        case .fitTape: return L10n.s("줄자")
        case .fitStep: return L10n.s("스텝박스")
        case .fitChecklist: return L10n.s("체크리스트")
        case .fitBanana: return L10n.s("바나나")
        case .fitApple: return L10n.s("사과")
        case .climbingChalk: return L10n.s("초크백")
        case .climbingHolds: return L10n.s("암벽 홀드")
        default: return rawValue
        }
    }
}
