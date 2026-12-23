import Foundation

/// 종목 두들 스티커 (한 가지 색 선화). 프리셋 id 는 `sp.<rawValue>`.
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
    case gymKettlebell = "gym.kettlebell"
    case gymShaker = "gym.shaker"
    case gymBag = "gym.bag"
    case gymJumpRope = "gym.jumpRope"
    // 필라테스 · 요가
    case pilates
    case pilatesMat = "pilates.mat"
    case pilatesBall = "pilates.ball"
    case yoga
    case yogaBreath = "yoga.breath"
    // 수영 · 아웃도어
    case swimming
    case swimmingSnorkel = "swimming.snorkel"
    case swimmingWaves = "swimming.waves"
    case hiking
    case cycling
    case cyclingHelmet = "cycling.helmet"
    // 구기 · 기타
    case soccer
    case soccerWhistle = "soccer.whistle"
    case boxing
    case boxingBag = "boxing.bag"
    case basketball = "basketball.ball"
    case basketballHoop = "basketball.hoop"
    case baseball = "baseball.batBall"
    case golf = "golf.club"
    case golfFlag = "golf.flag"
    // 공통 운동 소품
    case fitBottle = "fit.bottle"
    case fitHeartbeat = "fit.heartbeat"
    case fitTrophy = "fit.trophy"
    case fitMedal = "fit.medal"
    // 새 종목 대표 아이템 (발레 · 피클볼 · 걷기 · 홈트 · 클라이밍 · 크로스핏 · 하이록스).
    // 골프 · 농구는 위의 `golf.club` · `basketball.ball` 이 대표 아이템이다.
    case ballet
    case pickleball
    case walking
    case homeWorkout
    case climbing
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
        case .tennisRacket: return "테니스 라켓"
        case .tennisBall: return "테니스공"
        case .tennisCourt: return "테니스 네트"
        case .badmintonShuttlecock: return "셔틀콕"
        case .tableTennisCrossed: return "탁구 라켓"
        case .runningStopwatch: return "스톱워치"
        case .runningCap: return "러닝 캡"
        case .runningFinish: return "피니시"
        case .gymDumbbells: return "덤벨"
        case .gymKettlebell: return "케틀벨"
        case .gymShaker: return "셰이커"
        case .gymBag: return "운동 가방"
        case .gymJumpRope: return "줄넘기"
        case .pilatesMat: return "매트"
        case .pilatesBall: return "짐볼"
        case .yogaBreath: return "호흡"
        case .swimmingSnorkel: return "스노클"
        case .swimmingWaves: return "물결"
        case .cyclingHelmet: return "헬멧"
        case .soccerWhistle: return "호각"
        case .boxingBag: return "샌드백"
        case .basketball: return "농구공"
        case .basketballHoop: return "농구 골대"
        case .baseball: return "야구"
        case .golf: return "골프"
        case .golfFlag: return "골프 깃발"
        case .fitBottle: return "물통"
        case .fitHeartbeat: return "심박"
        case .fitTrophy: return "트로피"
        case .fitMedal: return "메달"
        default: return rawValue
        }
    }
}
