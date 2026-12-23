import Foundation

/// 종목 스티커 (한 가지 색 파인라인). 프리셋 id 는 `sp.<rawValue>`.
///
/// 종목마다 대표 아이템(rawValue = `WorkoutCategory` rawValue, 예: `sp.tennis`) = 그 종목 동작을 하는 인물이 하나 있고,
/// 장비 · 소품 아이템(`sp.tennis.ball` …)이 그 뒤에 붙는다.
/// rawValue 는 저장된 컷의 스탬프 id 이므로 바꾸지 않는다. 새 아이템은 아무 곳에나 덧붙여도 된다 (순서 = 편집기 순서).
/// 그림은 `SportStickerShapes` (tools/sport-stickers 에서 자동 생성) — case 이름이 같아야 한다.
enum SportDoodle: String, CaseIterable, Identifiable {
    // 종목마다: 대표 = 동작하는 파인라인 인물, 그 뒤 = 장비 · 소품.
    // "…(예전 대표)" 줄은 인물로 바뀌기 전 대표 그림(장비)을 새 id 로 남긴 것.
    // 테니스 · 라켓 스포츠
    case tennis
    case tennisRacket = "tennis.racket"
    case tennisBall = "tennis.ball"
    case tennisCourt = "tennis.court"
    case tennisGear = "tennis.gear"                    // 라켓 + 공 (예전 대표)
    case badminton
    case badmintonShuttlecock = "badminton.shuttlecock"
    case badmintonRacket = "badminton.racket"          // 예전 대표
    case tableTennis
    case tableTennisCrossed = "tableTennis.crossed"
    case tableTennisPaddle = "tableTennis.paddle"      // 예전 대표
    // 러닝 · 헬스
    case running
    case runningStopwatch = "running.stopwatch"
    case runningCap = "running.cap"
    case runningFinish = "running.finish"
    case runningShoe = "running.shoe"                  // 예전 대표
    case gym
    case gymDumbbells = "gym.dumbbells"
    case gymKettlebell = "gym.kettlebell"
    case gymShaker = "gym.shaker"
    case gymBag = "gym.bag"
    case gymJumpRope = "gym.jumpRope"
    case gymBarbell = "gym.barbell"                    // 예전 대표
    // 필라테스 · 요가
    case pilates
    case pilatesMat = "pilates.mat"
    case pilatesBall = "pilates.ball"
    case pilatesRing = "pilates.ring"                  // 예전 대표
    case yoga
    case yogaBreath = "yoga.breath"
    case yogaLotus = "yoga.lotus"                      // 예전 대표
    // 수영 · 아웃도어
    case swimming
    case swimmingSnorkel = "swimming.snorkel"
    case swimmingWaves = "swimming.waves"
    case swimmingGoggles = "swimming.goggles"          // 예전 대표
    case hiking
    case hikingMountain = "hiking.mountain"            // 예전 대표
    case cycling
    case cyclingHelmet = "cycling.helmet"
    case cyclingBike = "cycling.bike"                  // 예전 대표
    // 구기 · 기타
    case soccer
    case soccerWhistle = "soccer.whistle"
    case soccerBall = "soccer.ball"                    // 예전 대표
    case boxing
    case boxingBag = "boxing.bag"
    case boxingGloves = "boxing.gloves"                // 예전 대표
    case basketballPlayer = "basketball"               // 대표 인물
    case basketball = "basketball.ball"
    case basketballHoop = "basketball.hoop"
    case baseball = "baseball.batBall"
    case golfer = "golf"                               // 대표 인물
    case golf = "golf.club"
    case golfFlag = "golf.flag"
    // 공통 운동 소품
    case fitBottle = "fit.bottle"
    case fitHeartbeat = "fit.heartbeat"
    case fitTrophy = "fit.trophy"
    case fitMedal = "fit.medal"
    case fitBolt = "fit.bolt"                          // 번개 (예전 기타 대표)
    // 새 종목 (발레 · 피클볼 · 걷기 · 홈트 · 클라이밍 · 크로스핏 · 하이록스)
    case ballet
    case balletPointe = "ballet.pointe"                // 예전 대표
    case pickleball
    case pickleballPaddle = "pickleball.paddle"        // 예전 대표
    case walking
    case walkingSteps = "walking.steps"                // 예전 대표
    case homeWorkout
    case homeWorkoutHome = "homeWorkout.home"          // 예전 대표
    case climbing
    case climbingCarabiner = "climbing.carabiner"      // 예전 대표
    case crossfit
    case crossfitBox = "crossfit.box"                  // 예전 대표
    case hyrox
    case hyroxSled = "hyrox.sled"                      // 예전 대표
    case other

    var id: String { rawValue }

    /// 스탬프 프리셋 id
    var presetID: String { "sp.\(rawValue)" }

    /// 종목의 대표 아이템 = 그 종목 동작을 하는 인물 (`sp.<종목 rawValue>`, 골프 · 농구도 `sp.golf` · `sp.basketball`).
    static func representative(of category: WorkoutCategory) -> SportDoodle {
        SportDoodle(rawValue: category.rawValue) ?? .other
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
        case .golf: return "골프채"
        case .golfFlag: return "골프 깃발"
        case .fitBottle: return "물통"
        case .fitHeartbeat: return "심박"
        case .fitTrophy: return "트로피"
        case .fitMedal: return "메달"
        case .tennisGear: return "라켓 · 공"
        case .badmintonRacket: return "배드민턴 라켓"
        case .tableTennisPaddle: return "탁구 라켓 · 공"
        case .runningShoe: return "러닝화"
        case .gymBarbell: return "바벨"
        case .pilatesRing: return "필라테스 링"
        case .yogaLotus: return "연꽃"
        case .swimmingGoggles: return "수경"
        case .hikingMountain: return "산"
        case .cyclingBike: return "자전거"
        case .soccerBall: return "축구공"
        case .boxingGloves: return "글러브"
        case .fitBolt: return "번개"
        case .balletPointe: return "토슈즈"
        case .pickleballPaddle: return "패들 · 공"
        case .walkingSteps: return "발자국"
        case .homeWorkoutHome: return "집 · 덤벨"
        case .climbingCarabiner: return "카라비너"
        case .crossfitBox: return "점프 박스"
        case .hyroxSled: return "썰매"
        default: return rawValue
        }
    }
}
